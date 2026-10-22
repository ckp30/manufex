/// Replace these before a public offer. An empty WhatsApp number hides that link.
abstract final class SalesDesk {
  static const email = 'sales@manufex.app';
  static const whatsAppE164 = '';

  static Uri mailto(String planName) {
    return Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'Manufex Enterprise — $planName'},
    );
  }

  static Uri? whatsApp(String planName) {
    if (whatsAppE164.isEmpty) return null;
    return Uri.https('wa.me', '/$whatsAppE164', {
      'text': 'Halo, saya ingin membahas paket Manufex $planName.',
    });
  }
}
