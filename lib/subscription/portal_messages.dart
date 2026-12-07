import 'package:manufex/core/error/error_sanitizer.dart';

const webFloorAppBlockedMessage =
    'Aplikasi operasional Manufex hanya tersedia di ponsel Android & iOS. Halaman web ini khusus untuk portal langganan.';

String portalErrorText(String error) {
  if (emailSendLimited(error)) {
    return 'Karyawan tersimpan. Email belum terkirim karena batas pengiriman sudah tercapai. Bagikan tautan buat kata sandi dan unduh aplikasi secara manual, atau coba lagi nanti.';
  }
  if (error == 'email_failed' || error == 'function_not_found') {
    return 'Karyawan tersimpan, tetapi email akses (kata sandi + unduh aplikasi) belum terkirim.';
  }
  if (error == 'mailer_not_configured') {
    return 'Karyawan tersimpan, tetapi pengirim email belum dikonfigurasi di server.';
  }
  if (error.toLowerCase().contains('redirect')) {
    return 'Karyawan tersimpan, tetapi alamat tujuan email belum diizinkan. Tambahkan alamat itu ke Redirect URLs di Supabase Auth.';
  }
  if (error.contains('field_key_missing')) {
    return 'Data sensitif belum bisa disimpan karena kunci pelindungan di server belum dipasang.';
  }
  if (error.contains('employee_limit')) {
    return 'Paket ini sudah mencapai batas karyawan.';
  }
  if (error.contains('subscription_required')) {
    return 'Pilih paket terlebih dahulu.';
  }
  if (error.contains('Code verifier') || error.contains('code verifier')) {
    return 'Tautan ini tidak bisa dipakai di browser ini. Kirim tautan baru, lalu buka email tersebut.';
  }
  final safe = redactSensitive(error);
  if (safe != error) return 'Terjadi kesalahan. Coba lagi.';
  return safe;
}

String signInErrorText(String error) {
  final text = error.toLowerCase();
  if (text.contains('redirect')) {
    return 'Alamat portal ini belum diizinkan. Tambahkan alamat itu ke Redirect URLs di Supabase Auth.';
  }
  if (text.contains('not enabled') || text.contains('unsupported provider')) {
    return 'Masuk dengan Google belum diaktifkan pada proyek Supabase.';
  }
  final safe = redactSensitive(error);
  if (safe != error) return 'Terjadi kesalahan. Coba lagi.';
  return safe;
}

String verificationErrorText(String error) {
  if (emailSendLimited(error)) {
    return 'Kode belum terkirim karena batas pengiriman email sudah tercapai. Coba lagi sekitar satu jam lagi.';
  }
  return signInErrorText(error);
}

bool emailSendLimited(String error) {
  final text = error.toLowerCase().replaceAll('_', ' ');
  return text.contains('rate limit') || text.contains('email send');
}
