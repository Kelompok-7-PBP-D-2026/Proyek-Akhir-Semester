import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'laporan.dart';
import 'laporan_detail_screen.dart';
import 'laporan_form_screen.dart';
import 'laporan_widgets.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key, this.session});
  final AuthSession? session;

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  late final service = LaporanService(widget.session ?? sharedSession);
  final _searchController = TextEditingController();
  String _query = '';
  String _status = '';
  int page = 1;
  late Future<HalamanLaporan> future = service.daftar(page);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> load(int target) async {
    final request = service.daftar(target, query: _query, status: _status);
    setState(() {
      page = target;
      future = request;
    });
    // FutureBuilder displays errors, including during pull-to-refresh.
    try {
      await request;
    } catch (_) {}
  }

  void _applySearch(String value) {
    _query = value.trim();
    load(1);
  }

  void _setStatus(String value) {
    if (_status == value) return;
    _status = value;
    load(1);
  }

  Future<void> _buatLaporan() async {
    final created = await Navigator.of(context).push<Laporan>(
      MaterialPageRoute(builder: (_) => LaporanFormScreen(service: service)),
    );
    if (created == null || !mounted) return;
    await load(1);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Laporan berhasil dibuat.')),
    );
  }

  Future<void> _bukaDetail(int id, int itemCountOnPage) async {
    var changed = false;
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LaporanDetailScreen(
          id: id,
          service: service,
          onChanged: () => changed = true,
        ),
      ),
    );
    if (!mounted) return;
    if (deleted == true || changed) {
      final targetPage = (deleted == true && itemCountOnPage <= 1 && page > 1)
          ? page - 1
          : page;
      await load(targetPage);
      if (deleted == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil dihapus.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => LaporanFrame(
    title: 'Laporan Dampak',
    onRefresh: () => load(1),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: laporanHijau,
      foregroundColor: Colors.white,
      onPressed: _buatLaporan,
      icon: const Icon(Icons.add),
      label: const Text('Buat laporan'),
    ),
    child: FutureBuilder<HalamanLaporan>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return LaporanError(error: snapshot.error, onRetry: () => load(page));
        }
        final data = snapshot.requireData;
        return RefreshIndicator(
          onRefresh: () => load(1),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _searchController,
                builder: (_, value, _) => TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _applySearch,
                  decoration: InputDecoration(
                    hintText: 'Cari judul laporan...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: value.text.isEmpty && _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _applySearch('');
                            },
                          ),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in const [
                    ('', 'Semua'),
                    ('siap', 'Siap'),
                    ('draf', 'Draf'),
                  ])
                    ChoiceChip(
                      label: Text(option.$2),
                      selected: _status == option.$1,
                      onSelected: (_) => _setStatus(option.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${data.jumlah} laporan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              if (data.laporan.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 64),
                  child: Text(
                    _query.isEmpty && _status.isEmpty
                        ? 'Belum ada laporan.'
                        : 'Tidak ada laporan yang cocok.',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final laporan in data.laporan)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: Colors.white,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _bukaDetail(laporan.id, data.laporan.length),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            laporan.statusLabel,
                            style: const TextStyle(color: laporanHijau),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            laporan.judul,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(laporan.periode),
                          const SizedBox(height: 16),
                          Text(
                            laporan.totalPorsi == null
                                ? 'Porsi tersalurkan belum dihitung'
                                : '${angkaLaporan(laporan.totalPorsi)} porsi tersalurkan',
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Lihat detail',
                                  style: TextStyle(color: laporanHijau),
                                ),
                              ),
                              Icon(Icons.arrow_forward, color: laporanHijau),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (data.sebelumnya || data.berikutnya)
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: data.sebelumnya ? () => load(page - 1) : null,
                      child: const Text('Sebelumnya'),
                    ),
                    Text('Halaman $page'),
                    TextButton(
                      onPressed: data.berikutnya ? () => load(page + 1) : null,
                      child: const Text('Berikutnya'),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    ),
  );
}
