/// Shared validation and normalization helpers for event registrations.
abstract final class RegistrationValidators {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phoneCharactersRegex = RegExp(r'^\+?[\d\s\-()]+$');

  /// Validates the required full name field.
  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required';
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters';
    }
    return null;
  }

  /// Validates the required email address field.
  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email address is required';
    }
    if (!_emailRegex.hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates the required phone number field (8 to 15 digits, optional `+` and formatting).
  static String? validatePhoneNumber(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) {
      return 'Phone number is required';
    }
    if (!_phoneCharactersRegex.hasMatch(phone)) {
      return 'Enter a valid phone number';
    }
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 8 || digitsOnly.length > 15) {
      return 'Phone number must be between 8 and 15 digits';
    }
    return null;
  }

  /// Validates the required major / department field.
  static String? validateMajor(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Major / Department is required';
    }
    if (trimmed.length < 2) {
      return 'Major / Department must be at least 2 characters';
    }
    return null;
  }
}
