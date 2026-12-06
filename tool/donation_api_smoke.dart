import 'dart:io';

import 'package:mbg_mobile/screens/donasi/donation_service.dart';

/// Pemeriksaan baca-saja ke backend lokal: dart run tool/donation_api_smoke.dart URL
Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Gunakan: dart run tool/donation_api_smoke.dart http://127.0.0.1:8000/donasi/api/donasi/',
    );
    exitCode = 64;
    return;
  }
  final endpoint = Uri.parse(args.single);
  if (endpoint.scheme != 'http' ||
      !{'127.0.0.1', 'localhost'}.contains(endpoint.host) ||
      !endpoint.path.endsWith('/donasi/api/donasi/')) {
    stderr.writeln('Gunakan endpoint backend lokal Donasi.');
    exitCode = 64;
    return;
  }
  final service = DonationService(endpoint: endpoint);
  final all = await service.fetchDonations();
  if (all.items.isEmpty) {
    stderr.writeln(
      'Daftar lokal kosong; siapkan data uji sebelum menjalankan pemeriksaan.',
    );
    exitCode = 1;
    return;
  }
  final first = all.items.first;
  final detail = await service.fetchDetail(first.id);
  final filtered = await service.fetchDonations(
    query: first.name,
    location: first.location,
  );
  if (detail.id != first.id ||
      !filtered.items.any((item) => item.id == first.id) ||
      filtered.items.any(
        (item) =>
            !item.name.toLowerCase().contains(first.name.toLowerCase()) ||
            item.location != first.location,
      )) {
    throw StateError('Respons detail atau filter tidak cocok dengan daftar.');
  }
  stdout.writeln(
    'Berhasil: ${all.totalCount} donasi; detail dan filter ${first.name} di ${first.location} cocok.',
  );
}
