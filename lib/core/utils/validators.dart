class Validators {
  const Validators._();

  static String? required(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final reg = RegExp(r'^[\w\-.]+@([\w\-]+\.)+[\w\-]{2,4}$');
    if (!reg.hasMatch(value.trim())) return 'Invalid email';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final reg = RegExp(r'^[+\d][\d\s\-]{6,18}$');
    if (!reg.hasMatch(value.trim())) return 'Invalid phone number';
    return null;
  }

  static String? number(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (double.tryParse(value) == null) return 'Invalid number';
    return null;
  }
}
