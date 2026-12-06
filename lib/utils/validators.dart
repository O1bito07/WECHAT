/// Input validation helpers for authentication, username, and profile forms.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static final RegExp _usernameRegex = RegExp(r'^[A-Za-z0-9_]{4,20}$');

  /// Strips an optional leading `@` and trims surrounding whitespace.
  static String normalizeUsername(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('@')) {
      return trimmed.substring(1).trim();
    }
    return trimmed;
  }

  static String? validateUsername(String? value) {
    final cleaned = normalizeUsername(value ?? '');
    if (cleaned.isEmpty) {
      return 'Username is required.';
    }
    if (cleaned.length < 4 || cleaned.length > 20) {
      return 'Username must be 4 to 20 characters (excluding @).';
    }
    if (!_usernameRegex.hasMatch(cleaned)) {
      return 'Use only letters, numbers, and underscores.';
    }
    return null;
  }

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (trimmed.length > 100) {
      return 'Name must be 100 characters or fewer.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password is required.';
    }
    if (raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Please confirm your password.';
    }
    if (raw != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? validateOptionalPhotoUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'Enter a valid http:// or https:// image URL, or leave blank.';
    }
    return null;
  }
}
