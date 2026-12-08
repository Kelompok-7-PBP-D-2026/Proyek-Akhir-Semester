// CACHE BACA DAFTAR DONASI
// Menyimpan daftar publik terakhir di perangkat memakai SharedPreferences.
// Controller yang memutuskan kapan cache aman dibaca; file ini hanya baca/tulis.
// Cache bukan antrean membuat/edit/hapus saat offline dan bukan database server.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'donation.dart';
import 'donation_service.dart';

// Kontrak read/write memungkinkan controller diuji dengan cache pengganti
// tanpa harus memakai penyimpanan perangkat sungguhan.
abstract interface class DonationCache {
  // Baca string JSON, pastikan berbentuk list, lalu bentuk ulang model Donation.
  // null berarti belum ada cache yang dapat dipakai; error decoding ditangani controller.
  Future<DonationPage?> read();
  // Ubah setiap Donation menjadi JSON, lalu simpan satu string. Controller hanya
  // memanggil ini untuk hasil publik tanpa filter, bukan daftar Donasi saya.
  Future<void> write(DonationPage page);
}

/// Cache daftar publik tanpa data akun, tidak dipakai untuk hasil berfilter.
class PreferencesDonationCache implements DonationCache {
  // Kunci versi penyimpanan untuk daftar publik; tidak menyimpan sesi/password.
  static const _key = 'donasi.public_list.v1';

  @override
  Future<DonationPage?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);
    if (data == null) return null;
    final decoded = jsonDecode(data);
    if (decoded is! List) return null;
    final items = decoded
        .cast<Map<String, dynamic>>()
        .map(Donation.fromJson)
        .toList();
    return DonationPage(items: items, totalCount: items.length);
  }

  @override
  Future<void> write(DonationPage page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(page.items.map((item) => item.toJson()).toList()),
    );
  }
}
