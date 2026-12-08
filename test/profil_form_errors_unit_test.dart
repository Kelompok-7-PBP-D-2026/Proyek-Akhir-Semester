import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/form_errors.dart';

void main() {
  test('non-JSON and network failures never expose internal details', () {
    for (final error in [
      AuthException(500, '<html>secret</html>'),
      Exception('socket secret'),
    ]) {
      final result = ProfileFormErrors.fromException(error, {'email'});
      expect(result.fields, isEmpty);
      expect(
        result.general,
        'Terjadi kesalahan. Periksa koneksi dan coba lagi.',
      );
    }
  });
  test('unknown and non-field errors have safe general message', () {
    final result = ProfileFormErrors.fromException(
      AuthException(
        400,
        '{"errors":{"__all__":[{"message":"secret","code":"internal"}]}}',
      ),
      {'email'},
    );
    expect(result.fields, isEmpty);
    expect(result.general, 'Periksa kembali data yang dimasukkan.');
  });
  test('unknown field code never exposes backend content', () {
    final result = ProfileFormErrors.fromException(
      AuthException(
        400,
        '{"errors":{"email":[{"message":"secret","code":"internal"}]}}',
      ),
      {'email'},
    );
    expect(result.fields['email'], 'Isian ini tidak valid. Periksa kembali.');
  });
}
