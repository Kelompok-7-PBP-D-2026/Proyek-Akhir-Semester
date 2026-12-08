import 'dart:convert';

import '../../auth/auth_session.dart';

class ProfileFormErrors {
  ProfileFormErrors(this.fields, this.general);
  final Map<String, String> fields;
  final String? general;

  factory ProfileFormErrors.fromException(
    Object exception,
    Set<String> allowed,
  ) {
    const fallback = 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    if (exception is! AuthException) return ProfileFormErrors({}, fallback);
    if (exception.status == 401) {
      return ProfileFormErrors({}, 'Sesi berakhir. Silakan masuk kembali.');
    }
    try {
      final data = jsonDecode(exception.body);
      if (data is! Map || data['errors'] is! Map) {
        return ProfileFormErrors({}, fallback);
      }
      final fields = <String, String>{};
      var unknown = false;
      (data['errors'] as Map).forEach((key, value) {
        if (key is! String ||
            !allowed.contains(key) ||
            value is! List ||
            value.isEmpty ||
            value.first is! Map) {
          unknown = true;
          return;
        }
        final item = value.first as Map;
        final code = item['code'];
        final message = item['message'];
        fields[key] = switch (code) {
          'password_mismatch' => 'Konfirmasi password tidak cocok.',
          'required' => 'Kolom ini wajib diisi.',
          'unique' =>
            key == 'nim'
                ? 'NIM ini sudah terdaftar.'
                : 'Data ini sudah terdaftar.',
          'invalid' =>
            key == 'email'
                ? 'Masukkan alamat email yang valid.'
                : 'Masukkan nilai yang valid.',
          'invalid_choice' => 'Pilih salah satu pilihan yang tersedia.',
          'max_length' => 'Isian terlalu panjang.',
          'min_length' || 'password_too_short' => 'Isian terlalu pendek.',
          'password_too_common' =>
            'Password terlalu umum. Pilih password lain.',
          'password_entirely_numeric' =>
            'Password tidak boleh hanya berisi angka.',
          'password_too_similar' => 'Password terlalu mirip dengan data akun.',
          'max_value' || 'min_value' => 'Nilai di luar batas yang diizinkan.',
          _ =>
            message == 'NIM ini sudah terdaftar.'
                ? 'NIM ini sudah terdaftar.'
                : 'Isian ini tidak valid. Periksa kembali.',
        };
      });
      return ProfileFormErrors(
        fields,
        unknown || fields.isEmpty
            ? 'Periksa kembali data yang dimasukkan.'
            : null,
      );
    } catch (_) {
      return ProfileFormErrors({}, fallback);
    }
  }
}
