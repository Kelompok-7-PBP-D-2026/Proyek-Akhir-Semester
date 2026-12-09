import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
  late Future<PratinjauLaporan?> ringkasanFuture = _loadRingkasan();

  Future<PratinjauLaporan?> _loadRingkasan() async {
    try {
      return await service.ringkasan();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> load(int target) async {
    final request = service.daftar(target, query: _query, status: _status);
    final ringkasanRequest = _loadRingkasan();
    setState(() {
      page = target;
      future = request;
      ringkasanFuture = ringkasanRequest;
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

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _buatLaporan() async {
    final created = await Navigator.of(context).push<Laporan>(
      MaterialPageRoute(builder: (_) => LaporanFormScreen(service: service)),
    );
    if (created == null || !mounted) return;
    await load(1);
    _showSnack('Laporan berhasil dibuat.');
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
      if (deleted == true) {
        _showSnack('Laporan berhasil dihapus.');
      }
    }
  }

  Future<void> _hapusDariKartu(Laporan laporan, int itemCountOnPage) async {
    final confirmed = await konfirmasiHapusLaporanModal(context, laporan);
    if (!confirmed || !mounted) return;
    try {
      await service.hapus(laporan.id);
      if (!mounted) return;
      final targetPage = itemCountOnPage <= 1 && page > 1 ? page - 1 : page;
      await load(targetPage);
      _showSnack('Laporan berhasil dihapus.');
    } catch (error) {
      _showSnack(pesanLaporan(error));
    }
  }

  Future<void> _unduhPdf(int id) async {
    final ok = await launchUrl(
      service.exportUrl(id, 'pdf'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) {
      _showSnack('Tidak dapat membuka tautan ekspor PDF.');
    }
  }

  String _initials(String? name) {
    final words = (name ?? '').trim().split(RegExp(r'\s+'));
    final letters = words
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    return letters.isEmpty ? 'AD' : letters;
  }

  @override
  Widget build(BuildContext context) {
    final username = (widget.session ?? sharedSession).user?['username']?.toString();
    return LaporanFrame(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: laporanOranye,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        onPressed: _buatLaporan,
        icon: const Icon(Icons.add),
        label: const Text(
          'Buat laporan',
          style: TextStyle(
            fontFamily: 'DonationPoppins',
            fontWeight: FontWeight.bold,
          ),
        ),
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/donasi/logo.png',
                      width: 40,
                      height: 40,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'MBG',
                      style: TextStyle(
                        fontFamily: 'DonationFredoka',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: laporanHijau,
                      ),
                    ),
                    const Spacer(),
                    LaporanCircleButton(
                      icon: Icons.refresh,
                      tooltip: 'Muat ulang laporan',
                      onTap: () => load(1),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: laporanKremCard,
                        border: Border.all(color: laporanKuning, width: 2),
                      ),
                      child: Text(
                        _initials(username),
                        style: const TextStyle(
                          fontFamily: 'DonationFredoka',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: laporanHijau,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'ADMIN',
                  style: TextStyle(
                    fontFamily: 'DonationPoppins',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
                    color: laporanOranye,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'LAPORAN DAMPAK',
                  style: TextStyle(
                    fontFamily: 'DonationFredokaOne',
                    fontSize: 28,
                    color: laporanHijau,
                  ),
                ),
                const SizedBox(height: 14),
                FutureBuilder<PratinjauLaporan?>(
                  future: ringkasanFuture,
                  builder: (_, ringkasanSnapshot) {
                    final summary = ringkasanSnapshot.data;
                    return LaporanStatTilesRow(
                      totalPorsi: summary?.totalPorsi,
                      jumlahDonor: summary?.jumlahDonor,
                      jumlahPenerima: summary?.jumlahPenerima,
                      donorLabel: 'donor aktif',
                    );
                  },
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (_, value, _) => TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _applySearch,
                    decoration: InputDecoration(
                      hintText: 'Cari judul laporan...',
                      prefixIcon: const Icon(Icons.search, color: laporanHijau),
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
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: laporanBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: laporanBorder,
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: laporanHijau,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final option in const [
                      ('', 'Semua'),
                      ('siap', 'Siap'),
                      ('draf', 'Draf'),
                    ])
                      ChoiceChip(
                        label: Text(option.$2),
                        selected: _status == option.$1,
                        selectedColor: laporanHijau,
                        backgroundColor: laporanKremCard,
                        labelStyle: TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: _status == option.$1
                              ? Colors.white
                              : laporanHijau,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        side: BorderSide.none,
                        onSelected: (_) => _setStatus(option.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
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
                  _LaporanCard(
                    laporan: laporan,
                    onTap: () => _bukaDetail(laporan.id, data.laporan.length),
                    onExportPdf: () => _unduhPdf(laporan.id),
                    onDelete: () =>
                        _hapusDariKartu(laporan, data.laporan.length),
                  ),
                if (data.sebelumnya || data.berikutnya)
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      TextButton(
                        onPressed: data.sebelumnya
                            ? () => load(page - 1)
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      Text('Halaman $page'),
                      TextButton(
                        onPressed: data.berikutnya
                            ? () => load(page + 1)
                            : null,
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
}

class _LaporanCard extends StatelessWidget {
  const _LaporanCard({
    required this.laporan,
    required this.onTap,
    required this.onExportPdf,
    required this.onDelete,
  });

  final Laporan laporan;
  final VoidCallback onTap;
  final VoidCallback onExportPdf;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: laporanBorder, width: 1.5),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: laporanKremCard,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.bar_chart,
                    color: laporanHijau,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        laporan.judul,
                        style: const TextStyle(
                          fontFamily: 'DonationFredoka',
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: laporanHijau,
                        ),
                      ),
                      Text(
                        '${laporan.periode} \u00b7 ${laporan.statusLabel}',
                        style: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 12,
                          color: laporanTeksMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: laporanTeksMuted),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: laporanKremStrip,
                borderRadius: BorderRadius.circular(14),
              ),
              child: laporan.totalPorsi == null
                  ? const Text(
                      'Porsi tersalurkan belum dihitung',
                      style: TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 12.5,
                        color: laporanTeksMuted,
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _CardStat(
                            value: angkaLaporan(laporan.totalPorsi),
                            label: 'porsi',
                          ),
                        ),
                        Expanded(
                          child: _CardStat(
                            value: angkaLaporan(laporan.jumlahDonor),
                            label: 'donor',
                          ),
                        ),
                        Expanded(
                          child: _CardStat(
                            value: angkaLaporan(laporan.jumlahPenerima),
                            label: 'penerima',
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: laporanKuning,
                      foregroundColor: laporanHijau,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Lihat'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton.icon(
                    onPressed: onExportPdf,
                    style: TextButton.styleFrom(
                      backgroundColor: laporanKremCard,
                      foregroundColor: laporanHijau,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 17),
                    label: const Text('Unduh PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Hapus laporan',
                  child: OutlinedButton(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: laporanHijau,
                      minimumSize: const Size(44, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      side: const BorderSide(color: laporanHijau, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(Icons.delete_outline, size: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _CardStat extends StatelessWidget {
  const _CardStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          fontFamily: 'DonationFredoka',
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: laporanHijau,
        ),
      ),
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'DonationPoppins',
          fontSize: 11.5,
          color: laporanTeksMuted,
        ),
      ),
    ],
  );
}
