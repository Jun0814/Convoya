class Validators {
  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your $label.';
    }
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter your email.';
    }
    if (!text.contains('@') || !text.contains('.')) {
      return 'Enter a valid email.';
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Enter a password.';
    }
    if (text.length < 6) {
      return 'Use at least 6 characters.';
    }
    return null;
  }

  static String? username(String? value) {
    final text = (value ?? '').trim().toLowerCase().replaceFirst(
      RegExp(r'^@'),
      '',
    );
    if (text.isEmpty) {
      return 'Enter a username.';
    }
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(text)) {
      return 'Use 3–20 letters, numbers, or underscores.';
    }
    return null;
  }

  // Instagram-style handle: letters, numbers, underscore. The @ is optional.
  static String? handle(String? value) {
    final text = (value ?? '').trim().toLowerCase().replaceFirst(
      RegExp(r'^@'),
      '',
    );
    if (text.isEmpty) {
      return 'Enter a handle.';
    }
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(text)) {
      return 'Use 3–20 letters, numbers, or underscores.';
    }
    return null;
  }

  static String? wholeNumber(
    String? value,
    String label, {
    int? min,
    int? max,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter $label.';
    }
    final number = int.tryParse(text);
    if (number == null) {
      return 'Enter $label as a whole number.';
    }
    if (min != null && number < min) {
      return '$label must be at least $min.';
    }
    if (max != null && number > max) {
      return '$label must be at most $max.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }
}
