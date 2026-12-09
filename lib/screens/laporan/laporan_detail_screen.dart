import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'laporan.dart';
import 'laporan_form_screen.dart';
import 'laporan_widgets.dart';

class LaporanDetailScreen extends StatefulWidget {
  const LaporanDetailScreen({
    super.key,
    required this.id,
    required this.service,
    this.onChanged,
  });

  final int id;
  final LaporanService service;
  final VoidCallback? onChanged;

  @override
  State<LaporanDetailScreen> createState() => _LaporanDetailScreenState();
}

class _LaporanDetailScreenState extends State<LaporanDetailScreen> {
  late Future<Laporan> future = widget.service.detail(widget.id);
  bool _busy = false;

  Future<void> refresh() async {
    final request = widget.service.detail(widget.id);
    setState(() {
      future = request;
    });
    try {
      await request;
    } catch (_) {}
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _hitungUlang(Laporan laporan) async {
    setState(() => _busy = true);
    try {
      final updated = await widget.service.hitungUlang(laporan.id);
      if (!mounted) return;
      setState(() {
        future = Future.value(updated);
      });
      widget.onChanged?.call();
      _showSnack('Laporan berhasil dihitung ulang.');
    } catch (error) {
      _showSnack(pesanLaporan(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Laporan laporan) async {
    final updated = await Navigator.of(context).push<Laporan>(
      MaterialPageRoute(
        builder: (_) => LaporanFormScreen(
          service: widget.service,
          laporan: laporan,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      future = Future.value(updated);
    });
    widget.onChanged?.call();
    _showSnack('Perubahan laporan disimpan.');
  }

  Future<void> _hapus(Laporan laporan) async {
    final confirmed = await konfirmasiHapusLaporanModal(context, laporan);
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.service.hapus(laporan.id);
      if (!mounted) return;
      widget.onChanged?.call();
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _busy = false);
      _showSnack(pesanLaporan(error));
    }
  }

  Future<void> _unduhWeb(int id, String format) async {
    final url = widget.service.exportUrl(id, format);
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok) {
      _showSnack('Tidak dapat membuka tautan ekspor ${format.toUpperCase()}.');
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Laporan>(
    future: future,
    builder: (context, snapshot) {
      final laporan = snapshot.hasData ? snapshot.requireData : null;
      return LaporanFrame(
        bottomNavigationBar: laporan == null
            ? null
            : Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: laporanBorder, width: 1.5),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _busy ? null : () => _edit(laporan),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: laporanHijau,
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            side: const BorderSide(color: laporanHijau, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'DonationPoppins',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _unduhWeb(laporan.id, 'pdf'),
                            style: FilledButton.styleFrom(
                              backgroundColor: laporanOranye,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'DonationPoppins',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            icon: const Icon(Icons.download_outlined, size: 18),
                            label: const Text('Unduh PDF'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        child: Column(
          children: [
            LaporanSubHeader(
              title: 'Detail laporan',
              trailing: laporan == null
                  ? null
                  : PopupMenuButton<String>(
                      enabled: !_busy,
                      onSelected: (action) {
                        if (action == 'recalc') _hitungUlang(laporan);
                        if (action == 'csv') _unduhWeb(laporan.id, 'csv');
                        if (action == 'delete') _hapus(laporan);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'recalc',
                          child: Text('Hitung ulang data'),
                        ),
                        PopupMenuItem(
                          value: 'csv',
                          child: Text('Unduh CSV (Web)'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Hapus laporan',
                            style: TextStyle(color: laporanMerah),
                          ),
                        ),
                      ],
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: laporanBorder, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.more_horiz,
                          color: laporanHijau,
                          size: 20,
                        ),
                      ),
                    ),
            ),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return LaporanError(error: snapshot.error, onRetry: refresh);
                  }
                  final item = snapshot.requireData;
                  final donors = item.rincianDonor;
                  final maxPorsi = (donors ?? const <RincianDonor>[])
                      .fold<int>(0, (m, d) => math.max(m, d.totalPorsi));
                  return RefreshIndicator(
                    onRefresh: refresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Text(
                          item.periode.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'DonationPoppins',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.4,
                            color: laporanOranye,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.judul.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'DonationFredokaOne',
                            fontSize: 28,
                            color: laporanHijau,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LaporanStatTilesRow(
                          totalPorsi: item.totalPorsi,
                          jumlahDonor: item.jumlahDonor,
                          jumlahPenerima: item.jumlahPenerima,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${item.statusLabel} \u00b7 ${angkaLaporan(item.jumlahKlaim)} klaim diambil'
                          '${item.dibuatOleh == null ? '' : ' \u00b7 oleh ${item.dibuatOleh}'}',
                          style: const TextStyle(
                            fontFamily: 'DonationPoppins',
                            fontSize: 12.5,
                            color: laporanTeksMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: laporanHijau,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _SdgPill('SDG 2', laporanKuning),
                                  _SdgPill('SDG 12', laporanKiwi),
                                ],
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Mendukung SDG 2 Zero Hunger dan SDG 12 Responsible Consumption and Production.',
                                style: TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.catatan.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: laporanBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Catatan',
                                  style: TextStyle(
                                    fontFamily: 'DonationFredoka',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: laporanHijau,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.catatan,
                                  style: const TextStyle(
                                    fontFamily: 'DonationPoppins',
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: laporanTeksMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: laporanBorder,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Rincian per donor',
                                style: TextStyle(
                                  fontFamily: 'DonationFredoka',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: laporanHijau,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (donors == null)
                                const Text(
                                  'Rincian donor belum tersedia untuk laporan ini.',
                                  style: TextStyle(color: laporanTeksMuted),
                                )
                              else if (donors.isEmpty)
                                const Text(
                                  'Belum ada donor pada periode ini.',
                                  style: TextStyle(color: laporanTeksMuted),
                                )
                              else
                                for (var i = 0; i < donors.length; i++) ...[
                                  _DonorBreakdownRow(
                                    donor: donors[i],
                                    maxPorsi: maxPorsi,
                                    isTop: i == 0,
                                  ),
                                  if (i < donors.length - 1)
                                    const SizedBox(height: 14),
                                ],
                              if (donors != null && donors.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                const Text(
                                  'Porsi tersalurkan per donor',
                                  style: TextStyle(
                                    fontFamily: 'DonationPoppins',
                                    fontSize: 12,
                                    color: laporanTeksMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _SdgPill extends StatelessWidget {
  const _SdgPill(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontFamily: 'DonationPoppins',
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: laporanHijau,
      ),
    ),
  );
}

class _DonorBreakdownRow extends StatelessWidget {
  const _DonorBreakdownRow({
    required this.donor,
    required this.maxPorsi,
    required this.isTop,
  });

  final RincianDonor donor;
  final int maxPorsi;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final ratio = maxPorsi <= 0 ? 0.0 : (donor.totalPorsi / maxPorsi).clamp(0.05, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donor.nama,
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: laporanHijau,
                    ),
                  ),
                  Text(
                    '${donor.jenis} \u00b7 ${angkaLaporan(donor.jumlahPenerima)} penerima',
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 12,
                      color: laporanTeksMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              angkaLaporan(donor.totalPorsi),
              style: const TextStyle(
                fontFamily: 'DonationFredoka',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: laporanHijau,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: laporanKremCard,
            color: isTop ? laporanOranye : laporanKiwi,
          ),
        ),
      ],
    );
  }
}
