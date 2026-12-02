/// Shared validation helpers — currently just the WhatsApp number rule
/// used by registration and profile editing.
abstract class Validators {
  static final RegExp whatsappPattern = RegExp(r'^01\d{9}$');

  static String? whatsapp(String value) {
    if (value.isEmpty) return 'Enter your WhatsApp number';
    if (!whatsappPattern.hasMatch(value)) return 'Must start with 01 and be 11 digits';
    return null;
  }
}