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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: Text('Laporan "${laporan.judul}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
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
  Widget build(BuildContext context) => LaporanFrame(
    title: 'Detail Laporan',
    onRefresh: _busy ? null : refresh,
    child: FutureBuilder<Laporan>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return LaporanError(error: snapshot.error, onRetry: refresh);
        }
        final laporan = snapshot.requireData;
        final donors = laporan.rincianDonor;
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text(
                laporan.statusLabel,
                style: const TextStyle(color: laporanHijau),
              ),
              const SizedBox(height: 8),
              Text(
                laporan.judul,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(laporan.periode),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _hitungUlang(laporan),
                    style: FilledButton.styleFrom(
                      backgroundColor: laporanHijau,
                    ),
                    icon: const Icon(Icons.calculate_outlined, size: 18),
                    label: const Text('Hitung ulang'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _edit(laporan),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _hapus(laporan),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                  ),
                  PopupMenuButton<String>(
                    enabled: !_busy,
                    onSelected: (format) => _unduhWeb(laporan.id, format),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'pdf', child: Text('Unduh PDF (Web)')),
                      PopupMenuItem(value: 'csv', child: Text('Unduh CSV (Web)')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.download_outlined, size: 18),
                          SizedBox(width: 6),
                          Text('Unduh'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LaporanMetricsCard(
                totalPorsi: laporan.totalPorsi,
                jumlahDonor: laporan.jumlahDonor,
                jumlahPenerima: laporan.jumlahPenerima,
                jumlahKlaim: laporan.jumlahKlaim,
              ),
              if (laporan.dibuatOleh != null) ...[
                const SizedBox(height: 16),
                Text('Dibuat oleh ${laporan.dibuatOleh}'),
              ],
              if (laporan.catatan.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('Catatan', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(laporan.catatan),
              ],
              const SizedBox(height: 24),
              Text(
                'Rincian donor',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (donors == null)
                const Text('Rincian donor belum tersedia untuk laporan ini.')
              else if (donors.isEmpty)
                const Text('Belum ada donor pada periode ini.')
              else
                for (final donor in donors)
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            donor.nama,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(donor.jenis),
                          const SizedBox(height: 8),
                          Text(
                            '${angkaLaporan(donor.totalPorsi)} porsi \u00b7 '
                            '${angkaLaporan(donor.jumlahPenerima)} penerima',
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    ),
  );
}
