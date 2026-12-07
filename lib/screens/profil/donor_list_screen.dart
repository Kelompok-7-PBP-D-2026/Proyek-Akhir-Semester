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

  static const forest = Color(0xff19532b);
  static const page = Color(0xfffbf6e8);
  static const line = Color(0xffe4d8b6);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: page,
    appBar: AppBar(
      backgroundColor: page,
      surfaceTintColor: Colors.transparent,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Kembali',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: line),
          ),
          icon: const Icon(Icons.chevron_left, color: forest),
        ),
      ),
      title: const Text(
        'Mitra donor',
        style: TextStyle(
          fontFamily: 'DonationFredoka',
          color: forest,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MITRA KAMPUS',
                style: TextStyle(
                  fontFamily: 'DonationPoppins',
                  color: Color(0xfff86015),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'DAFTAR DONOR',
                style: TextStyle(
                  fontFamily: 'DonationPoppins',
                  color: forest,
                  fontWeight: FontWeight.w900,
                  fontSize: 23,
                ),
              ),
              const Text(
                'Mitra yang rutin membagikan makanan surplus di kampus.',
                style: TextStyle(
                  fontFamily: 'DonationPoppins',
                  color: Color(0xff4d6254),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Cari donor',
                style: TextStyle(
                  fontFamily: 'DonationPoppins',
                  color: forest,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                style: const TextStyle(
                  fontFamily: 'DonationPoppins',
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari nama donor...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: line, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: forest),
                  ),
                ),
                onChanged: (value) =>
                    setState(() => search = value.toLowerCase()),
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
              final all = snapshot.data!.whereType<Map>().toList();
              final items = all
                  .where(
                    (d) =>
                        (selected.isEmpty || d['jenis'] == selected) &&
                        (d['nama_unit']?.toString().toLowerCase().contains(
                              search,
                            ) ??
                            false),
                  )
                  .toList();
              return Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                    child: Row(
                      children: [
                        for (final entry in types.entries)
                          if (entry.key.isEmpty ||
                              all.any((d) => d['jenis'] == entry.key))
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${entry.key.isEmpty ? 'Semua' : entry.value} (${entry.key.isEmpty ? all.length : all.where((d) => d['jenis'] == entry.key).length})',
                                ),
                                selected: selected == entry.key,
                                onSelected: (_) =>
                                    setState(() => selected = entry.key),
                                selectedColor: forest,
                                backgroundColor: Colors.white,
                                labelStyle: TextStyle(
                                  color: selected == entry.key
                                      ? Colors.white
                                      : const Color(0xff4d6254),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                side: BorderSide(
                                  color: selected == entry.key ? forest : line,
                                ),
                                showCheckmark: false,
                                shape: const StadiumBorder(),
                              ),
                            ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? const Center(child: Text('Tidak ada donor'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final donor = items[index];
                              final name =
                                  donor['nama_unit']?.toString() ?? '-';
                              final words = name
                                  .trim()
                                  .split(RegExp(r'\s+'))
                                  .where((s) => s.isNotEmpty)
                                  .take(2);
                              final initials = words
                                  .map((s) => s.characters.first.toUpperCase())
                                  .join();
                              final kind =
                                  types[donor['jenis']] ??
                                  donor['jenis']?.toString() ??
                                  '';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(color: line),
                                  borderRadius: BorderRadius.circular(19),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xfff5e9c9),
                                    foregroundColor: forest,
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    name,
                                    style: const TextStyle(
                                      color: forest,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if ((donor['alamat']?.toString() ?? '')
                                          .isNotEmpty)
                                        Text(
                                          donor['alamat'].toString(),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xff4d6254),
                                          ),
                                        ),
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xfff5e9c9),
                                          border: Border.all(color: forest),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          kind,
                                          style: const TextStyle(
                                            color: forest,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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
