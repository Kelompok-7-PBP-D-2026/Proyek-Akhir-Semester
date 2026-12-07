/// Siapa yang boleh mengelola venue di aplikasi.
///
/// Aturan server (venue/permissions.py): admin (staff) dan donor boleh menambah,
/// mengubah, dan menghapus venue; penerima hanya membaca. Aplikasi hanya
/// menyembunyikan tombol kelola dari yang pasti tidak berhak. Server tetap
/// menjadi penentu akhir dan membalas 403 bila peran tidak sesuai.
library;

/// [user] adalah isi `/api/auth/me/` ({username, role, profile}); null = belum login.
bool canManageVenues(Map<String, dynamic>? user) {
  if (user == null) return false;
  if (user['is_staff'] == true) return true;
  // Akun admin tidak punya profil sehingga role-nya null; tetap ditampilkan
  // tombol kelola dan server yang memutuskan.
  return user['role'] != 'penerima';
}

const String venueLoginHint =
    'Masuk sebagai admin atau donor lewat tab Profil untuk mengelola venue.';
