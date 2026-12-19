import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/models/user_model.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/profile_picture_provider.dart';
import 'package:uems_flutter_3/screens/edit_profile_screen.dart';
import 'package:uems_flutter_3/screens/profile_screen.dart';
import 'package:uems_flutter_3/services/api_auth_service.dart';
import 'package:uems_flutter_3/services/api_client.dart';
import 'package:uems_flutter_3/services/api_config.dart';
import 'package:uems_flutter_3/services/profile_picture_service.dart';

/// Valid 1x1 transparent PNG bytes so Image.memory and Image.network decode cleanly.
final Uint8List _validPngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _FakeBackendState {
  String name = 'Sokha Chan';
  String email = 'sokha.chan@num.edu.kh';
  String? profilePictureUrl;
  int uploadCounter = 0;
  bool failNextUpload = false;
}

MockClient _createMockBackendClient(_FakeBackendState backend) {
  return MockClient((request) async {
    final path = request.url.path;

    if (path == '/api/login' && request.method == 'POST') {
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Login successful',
          'data': {
            'id': 1,
            'name': backend.name,
            'email': backend.email,
            'profile_picture': backend.profilePictureUrl,
          },
        }),
        200,
      );
    }

    if (path == '/api/users/1' && request.method == 'GET') {
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'User retrieved successfully',
          'data': {
            'id': 1,
            'name': backend.name,
            'email': backend.email,
            'profile_picture': backend.profilePictureUrl,
          },
        }),
        200,
      );
    }

    if (path == '/api/users/1' && request.method == 'PUT') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      backend.name = body['name'] as String;
      backend.email = body['email'] as String;
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'User updated successfully',
          'data': {
            'id': 1,
            'name': backend.name,
            'email': backend.email,
            'profile_picture': backend.profilePictureUrl,
          },
        }),
        200,
      );
    }

    if (path == '/api/users/1/profile-picture' && request.method == 'POST') {
      if (backend.failNextUpload) {
        backend.failNextUpload = false;
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'The profile picture failed to upload.',
            'errors': {
              'profile_picture': ['The profile picture must be an image.'],
            },
          }),
          422,
        );
      }

      backend.uploadCounter++;
      backend.profilePictureUrl =
          'http://127.0.0.1:8000/api/media/profile_pictures/avatar_${backend.uploadCounter}.png';
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Profile picture updated successfully',
          'data': {
            'id': 1,
            'name': backend.name,
            'email': backend.email,
            'profile_picture': backend.profilePictureUrl,
          },
        }),
        200,
      );
    }

    if (path == '/api/users/1/profile-picture' && request.method == 'DELETE') {
      backend.profilePictureUrl = null;
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Profile picture removed successfully',
          'data': {
            'id': 1,
            'name': backend.name,
            'email': backend.email,
            'profile_picture': null,
          },
        }),
        200,
      );
    }

    return http.Response(
      jsonEncode({'success': false, 'message': 'Not found'}),
      404,
    );
  });
}

Future<ProviderContainer> _createAuthenticatedContainer({
  required _FakeBackendState backend,
  Future<XFile?> Function()? imagePicker,
  bool performLogin = true,
}) async {
  final apiClient = ApiClient(
    baseUrl: 'http://127.0.0.1:8000/api',
    httpClient: _createMockBackendClient(backend),
  );
  final authService = ApiAuthService(apiClient: apiClient);
  if (performLogin) {
    await authService.login(
      email: backend.email,
      password: 'password123',
    );
  }

  final profilePictureService = ApiProfilePictureService(
    apiClient: apiClient,
    imagePicker: imagePicker,
  );

  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(authService),
      profilePictureServiceProvider.overrideWithValue(profilePictureService),
    ],
  );
  await container.read(authProvider.future);
  await container.read(profilePictureProvider.future);
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  group('ApiProfilePictureService (cross-platform XFile + bytes)', () {
    test(
      'picks XFile via bytes, handles cancellation, uploads multipart/form-data, replaces, and removes',
      () async {
        final backend = _FakeBackendState();
        String? lastUploadedField;
        String? lastUploadedFilename;

        final mockClient = MockClient.streaming((request, bodyStream) async {
          if (request.url.path == '/api/users/1/profile-picture' &&
              request.method == 'POST') {
            final multipart = request as http.MultipartRequest;
            lastUploadedField = multipart.files.first.field;
            lastUploadedFilename = multipart.files.first.filename;
            final bodyBytes = await bodyStream.toBytes();
            expect(bodyBytes.isNotEmpty, isTrue);

            backend.uploadCounter++;
            backend.profilePictureUrl =
                'http://127.0.0.1:8000/api/media/profile_pictures/pic_${backend.uploadCounter}.png';
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'success': true,
                    'message': 'Profile picture updated successfully',
                    'data': {
                      'id': 1,
                      'name': backend.name,
                      'email': backend.email,
                      'profile_picture': backend.profilePictureUrl,
                    },
                  }),
                ),
              ),
              200,
            );
          }

          if (request.url.path == '/api/users/1/profile-picture' &&
              request.method == 'DELETE') {
            backend.profilePictureUrl = null;
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'success': true,
                    'message': 'Profile picture removed successfully',
                    'data': {
                      'id': 1,
                      'name': backend.name,
                      'email': backend.email,
                      'profile_picture': null,
                    },
                  }),
                ),
              ),
              200,
            );
          }

          return http.StreamedResponse(
            Stream.value(utf8.encode('Not found')),
            404,
          );
        });

        var cancelPick = false;
        var pickCount = 0;
        final service = ApiProfilePictureService(
          apiClient: ApiClient(
            baseUrl: 'http://127.0.0.1:8000/api',
            httpClient: mockClient,
          ),
          imagePicker: () async {
            if (cancelPick) return null;
            pickCount++;
            return XFile.fromData(
              _validPngBytes,
              name: 'gallery_$pickCount.png',
              mimeType: 'image/png',
            );
          },
        );

        // Handles user cancellation gracefully.
        cancelPick = true;
        expect(await service.pickImage(), isNull);
        cancelPick = false;

        // Pick & upload first image from gallery.
        final pickedGallery = await service.pickImage();
        expect(pickedGallery, isNotNull);
        expect(pickedGallery!.bytes, _validPngBytes);
        expect(pickedGallery.fileName, endsWith('.png'));

        final uploadedUser = await service.uploadProfilePicture(
          userId: 1,
          image: pickedGallery,
        );
        expect(lastUploadedField, 'profile_picture');
        expect(lastUploadedFilename, endsWith('.png'));
        expect(
          uploadedUser.profilePicture,
          endsWith('/api/media/profile_pictures/pic_1.png'),
        );

        // Replace with another gallery image.
        final replacedGallery = await service.pickImage();
        expect(replacedGallery, isNotNull);
        final replacedUser = await service.uploadProfilePicture(
          userId: 1,
          image: replacedGallery!,
        );
        expect(lastUploadedFilename, endsWith('.png'));
        expect(
          replacedUser.profilePicture,
          endsWith('/api/media/profile_pictures/pic_2.png'),
        );

        // Remove profile picture.
        final removedUser = await service.removeProfilePicture(1);
        expect(removedUser.profilePicture, isNull);
      },
    );

    test('rejects empty or oversized images cleanly', () async {
      final emptyService = ApiProfilePictureService(
        imagePicker: () async => XFile.fromData(
          Uint8List(0),
          name: 'empty.png',
          mimeType: 'image/png',
        ),
      );
      await expectLater(
        emptyService.pickImage(),
        throwsA(isA<ProfilePictureException>()),
      );

      final oversizedBytes = Uint8List(
        ApiProfilePictureService.maxFileSizeBytes + 1,
      );
      final oversizedService = ApiProfilePictureService(
        imagePicker: () async => XFile.fromData(
          oversizedBytes,
          name: 'huge.png',
          mimeType: 'image/png',
        ),
      );
      await expectLater(
        oversizedService.pickImage(),
        throwsA(isA<ProfilePictureException>()),
      );
    });
  });

  group('ProfileScreen & EditProfileScreen avatar integration', () {
    testWidgets(
      'displays default avatar, previews with Image.memory, uploads to Laravel, persists across restart, replaces, and removes',
      (tester) async {
        final backend = _FakeBackendState();
        final previousOverrides = HttpOverrides.current;
        HttpOverrides.global = _MockImageHttpOverrides();
        addTearDown(() => HttpOverrides.global = previousOverrides);

        final container = await _createAuthenticatedContainer(
          backend: backend,
          imagePicker: () async => XFile.fromData(
            _validPngBytes,
            name: 'gallery.png',
            mimeType: 'image/png',
          ),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
          ),
        );
        await tester.pumpAndSettle();

        // Default avatar shows initials and non-camera edit icon.
        expect(find.text('SC'), findsOneWidget);
        expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_rounded), findsNothing);

        // Open bottom sheet: only Gallery is shown when no photo exists (no camera, no remove).
        await tester.tap(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.text('Take a Photo'), findsNothing);
        expect(find.text('Remove Profile Picture'), findsNothing);
        expect(find.byIcon(Icons.camera_alt_outlined), findsNothing);
        await tester.tap(find.text('Choose from Gallery'));
        await tester.pumpAndSettle();
        expect(find.text('Preview profile photo'), findsOneWidget);
        // Local preview renders Image.memory.
        final previewImage = tester.widget<Image>(find.byType(Image));
        expect(previewImage.image, isA<MemoryImage>());

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('SC'), findsOneWidget);
        expect(container.read(profilePictureProvider).value, isNull);

        // Choose from Gallery -> Preview dialog -> Apply photo.
        await tester.tap(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from Gallery'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply photo'));
        await tester.pumpAndSettle();

        final firstUrl = container.read(profilePictureProvider).value;
        expect(firstUrl, isNotNull);
        expect(container.read(authProvider).value?.profilePicture, firstUrl);
        final networkAvatar = tester.widget<Image>(find.byType(Image));
        expect(networkAvatar.image, isA<NetworkImage>());

        // Verify EditProfileScreen displays the same uploaded profile picture.
        await tester.ensureVisible(find.text('Edit profile'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit profile'));
        await tester.pumpAndSettle();
        expect(find.byType(EditProfileScreen), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);

        // Replace photo via Gallery from EditProfileScreen.
        await tester.tap(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.text('Remove Profile Picture'), findsOneWidget);
        expect(find.text('Take a Photo'), findsNothing);
        await tester.tap(find.text('Choose from Gallery'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply photo'));
        await tester.pumpAndSettle();

        final replacedUrl = container.read(profilePictureProvider).value;
        expect(replacedUrl, isNotNull);
        expect(replacedUrl, isNot(firstUrl));

        // Update name & email and verify profile picture stays intact.
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Sokha Updated');
        await tester.ensureVisible(find.text('Save changes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();

        expect(container.read(authProvider).value?.name, 'Sokha Updated');
        expect(
          container.read(authProvider).value?.profilePicture,
          replacedUrl,
        );
        expect(find.byType(Image), findsOneWidget);

        // Simulate app restart with a new ProviderContainer restoring user from API.
        final restartedContainer = await _createAuthenticatedContainer(
          backend: backend,
          performLogin: false,
        );
        addTearDown(restartedContainer.dispose);
        expect(
          restartedContainer.read(profilePictureProvider).value,
          replacedUrl,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            key: const ValueKey('restarted_app'),
            container: restartedContainer,
            child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsOneWidget);
        expect(find.text('SU'), findsNothing);

        // Remove Profile Picture restores default initials avatar.
        await tester.ensureVisible(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove Profile Picture'));
        await tester.pumpAndSettle();

        expect(restartedContainer.read(profilePictureProvider).value, isNull);
        expect(
          restartedContainer.read(authProvider).value?.profilePicture,
          isNull,
        );
        expect(find.text('SU'), findsOneWidget);
        expect(find.byType(Image), findsNothing);
      },
    );

    testWidgets(
      'handles upload errors gracefully, falls back to initials when network image fails, and lays out cleanly at 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final backend = _FakeBackendState()
          ..profilePictureUrl =
              'http://127.0.0.1:8000/api/media/profile_pictures/missing.png'
          ..failNextUpload = true;

        final previousOverrides = HttpOverrides.current;
        HttpOverrides.global = _MockImageHttpOverrides(failAllRequests: true);
        addTearDown(() => HttpOverrides.global = previousOverrides);

        final container = await _createAuthenticatedContainer(
          backend: backend,
          imagePicker: () async => XFile.fromData(
            _validPngBytes,
            name: 'small_screen.png',
            mimeType: 'image/png',
          ),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
          ),
        );
        await tester.pumpAndSettle();

        // Network image failure falls back gracefully to initials avatar without deleting server URL.
        expect(tester.takeException(), isNull);
        expect(find.text('SC'), findsOneWidget);
        expect(
          container.read(profilePictureProvider).value,
          ApiConfig.resolveMediaUrl(backend.profilePictureUrl),
        );

        // Upload failure shows validation error message and preserves existing state.
        await tester.tap(find.byTooltip('Edit profile photo'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Choose from Gallery'));
        await tester.pumpAndSettle();
        expect(find.text('Preview profile photo'), findsOneWidget);

        await tester.tap(find.text('Apply photo'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text('The profile picture must be an image.'),
          findsOneWidget,
        );
        expect(
          container.read(profilePictureProvider).value,
          ApiConfig.resolveMediaUrl(backend.profilePictureUrl),
        );
      },
    );
  });

  group('UserModel profile_picture serialization', () {
    test('parses and resolves profile_picture URLs', () {
      final user = UserModel.fromJson({
        'id': 10,
        'name': 'Dara',
        'email': 'dara@num.edu.kh',
        'profile_picture': 'http://127.0.0.1:8000/api/media/profile_pictures/a.png',
      });

      expect(user.profilePicture, isNotNull);
      expect(
        user.profilePicture,
        endsWith('/api/media/profile_pictures/a.png'),
      );
      expect(user.copyWith(clearProfilePicture: true).profilePicture, isNull);
    });
  });
}

class _MockImageHttpOverrides extends HttpOverrides {
  _MockImageHttpOverrides({this.failAllRequests = false});

  final bool failAllRequests;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeImageHttpClient(failAllRequests: failAllRequests);
  }
}

class _FakeImageHttpClient implements HttpClient {
  _FakeImageHttpClient({required this.failAllRequests});

  final bool failAllRequests;

  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeImageHttpClientRequest(failAllRequests: failAllRequests);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeImageHttpClientRequest(failAllRequests: failAllRequests);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeImageHttpClientRequest implements HttpClientRequest {
  _FakeImageHttpClientRequest({required this.failAllRequests});

  final bool failAllRequests;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async =>
      _FakeImageHttpClientResponse(failAllRequests: failAllRequests);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeImageHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeImageHttpClientResponse({required this.failAllRequests});

  final bool failAllRequests;

  @override
  int get statusCode => failAllRequests ? HttpStatus.notFound : HttpStatus.ok;

  @override
  int get contentLength => failAllRequests ? 0 : _validPngBytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final stream = failAllRequests
        ? const Stream<List<int>>.empty()
        : Stream<List<int>>.value(_validPngBytes);
    return stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
