import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'donation.dart';
import 'donation_service.dart';

abstract interface class DonationCache {
  Future<DonationPage?> read();
  Future<void> write(DonationPage page);
}

/// Cache daftar publik tanpa data akun, tidak dipakai untuk hasil berfilter.
class PreferencesDonationCache implements DonationCache {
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
