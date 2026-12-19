import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import 'api_client.dart';

/// Exception thrown by profile picture selection or upload operations.
class ProfilePictureException implements Exception {
  const ProfilePictureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Cross-platform representation of a user-selected profile image.
class PickedProfileImage {
  const PickedProfileImage({
    required this.file,
    required this.bytes,
    required this.fileName,
  });

  final XFile file;
  final Uint8List bytes;
  final String fileName;
}

/// Contract for picking, uploading, and removing user profile pictures.
abstract interface class ProfilePictureService {
  Future<PickedProfileImage?> pickImage();

  Future<UserModel> uploadProfilePicture({
    required int userId,
    required PickedProfileImage image,
  });

  Future<UserModel> removeProfilePicture(int userId);
}

/// REST API implementation of [ProfilePictureService] backed by Laravel
/// (`/api/users/{id}/profile-picture`).
///
/// Uses [XFile.readAsBytes] and multipart byte uploads so picking, previewing,
/// and uploading work uniformly on Flutter Web, Android, and iOS without `dart:io`.
class ApiProfilePictureService implements ProfilePictureService {
  ApiProfilePictureService({
    ApiClient? apiClient,
    Future<XFile?> Function()? imagePicker,
  }) : _apiClient = apiClient ?? ApiClient(),
       _imagePicker = imagePicker ?? _defaultPickImage;

  static const int maxFileSizeBytes = 5 * 1024 * 1024;
  static const Set<String> _supportedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  final ApiClient _apiClient;
  final Future<XFile?> Function() _imagePicker;

  static Future<XFile?> _defaultPickImage() async {
    final picker = ImagePicker();
    return picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
  }

  @override
  Future<PickedProfileImage?> pickImage() async {
    try {
      final pickedFile = await _imagePicker();
      if (pickedFile == null) {
        return null;
      }

      final bytes = await pickedFile.readAsBytes();
      if (bytes.isEmpty) {
        throw const ProfilePictureException(
          'The selected image could not be read. Please choose another photo.',
        );
      }
      if (bytes.lengthInBytes > maxFileSizeBytes) {
        throw const ProfilePictureException(
          'Profile picture must be 5 MB or smaller.',
        );
      }

      final fileName = _resolveFileName(pickedFile, bytes);
      return PickedProfileImage(
        file: pickedFile,
        bytes: bytes,
        fileName: fileName,
      );
    } on PlatformException catch (error) {
      throw ProfilePictureException(
        error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Unable to open the photo library. Please check permissions and try again.',
      );
    } on ProfilePictureException {
      rethrow;
    } catch (_) {
      throw const ProfilePictureException(
        'Unable to choose an image right now. Please try again.',
      );
    }
  }

  @override
  Future<UserModel> uploadProfilePicture({
    required int userId,
    required PickedProfileImage image,
  }) async {
    if (image.bytes.isEmpty) {
      throw const ProfilePictureException(
        'Selected image data is empty. Please choose another photo.',
      );
    }
    if (image.bytes.lengthInBytes > maxFileSizeBytes) {
      throw const ProfilePictureException(
        'Profile picture must be 5 MB or smaller.',
      );
    }

    try {
      final response = await _apiClient.postMultipart(
        '/users/$userId/profile-picture',
        fields: const <String, String>{},
        fileField: 'profile_picture',
        fileBytes: image.bytes,
        fileName: image.fileName,
      );
      return _parseUser(response);
    } on ApiException catch (error) {
      throw ProfilePictureException(error.message);
    }
  }

  @override
  Future<UserModel> removeProfilePicture(int userId) async {
    try {
      final response = await _apiClient.delete(
        '/users/$userId/profile-picture',
      );
      return _parseUser(response);
    } on ApiException catch (error) {
      throw ProfilePictureException(error.message);
    }
  }

  UserModel _parseUser(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ProfilePictureException(
        'Invalid user response received from server.',
      );
    }
    return UserModel.fromJson(data);
  }

  static String _resolveFileName(XFile file, Uint8List bytes) {
    final rawName = file.name.trim();
    if (rawName.isNotEmpty) {
      final dotIndex = rawName.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < rawName.length - 1) {
        final ext = rawName.substring(dotIndex).toLowerCase();
        if (_supportedExtensions.contains(ext)) {
          return rawName;
        }
      }
    }

    final ext = _inferExtension(bytes, file.mimeType);
    final baseName = rawName.isNotEmpty
        ? rawName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        : 'profile_picture';
    return '$baseName$ext';
  }

  static String _inferExtension(Uint8List bytes, String? mimeType) {
    final normalizedMime = mimeType?.toLowerCase().trim() ?? '';
    if (normalizedMime == 'image/png') return '.png';
    if (normalizedMime == 'image/webp') return '.webp';
    if (normalizedMime == 'image/jpeg' || normalizedMime == 'image/jpg') {
      return '.jpg';
    }

    // PNG magic bytes: 89 50 4E 47
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return '.png';
    }

    // WebP magic bytes: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return '.webp';
    }

    return '.jpg';
  }
}
