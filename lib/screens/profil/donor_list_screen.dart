import 'dart:convert';

import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';

class DonorListScreen extends StatefulWidget {
  const DonorListScreen({super.key, required this.session});
  final AuthSession session;
  @override
  State<DonorListScreen> createState() => _DonorListScreenState();
}

class _DonorListScreenState extends State<DonorListScreen> {
  static const types = {
    '': 'Semua jenis',
    'panitia_acara': 'Panitia Acara',
    'himpunan': 'Himpunan / UKM',
    'kantin': 'Kantin Kampus',
    'katering': 'Mitra Katering',
  };
  String selected = '';
  String search = '';
  late Future<List<dynamic>> donors = load();
  Future<List<dynamic>> load() async {
    final response = await widget.session.send('GET', '/api/profil-donor/');
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is List) return data;
    if (data is Map && data['results'] is List && data['next'] == null) {
      return data['results'] as List;
    }
    throw const FormatException('Format daftar donor tidak didukung');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Donor')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Cari nama donor'),
                onChanged: (value) =>
                    setState(() => search = value.toLowerCase()),
              ),
              DropdownButton<String>(
                value: selected,
                isExpanded: true,
                items: [
                  for (final entry in types.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) => setState(() => selected = value ?? ''),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: donors,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Gagal memuat donor'),
                      TextButton(
                        onPressed: () => setState(() => donors = load()),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!
                  .whereType<Map>()
                  .where(
                    (d) =>
                        (selected.isEmpty || d['jenis'] == selected) &&
                        (d['nama_unit']?.toString().toLowerCase().contains(
                              search,
                            ) ??
                            false),
                  )
                  .toList();
              if (items.isEmpty) {
                return const Center(child: Text('Tidak ada donor'));
              }
              return ListView(
                children: [
                  for (final donor in items)
                    ListTile(
                      title: Text(donor['nama_unit']?.toString() ?? '-'),
                      subtitle: Text(
                        '${types[donor['jenis']] ?? donor['jenis']}\n${donor['alamat'] ?? ''}',
                      ),
                      isThreeLine: true,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
