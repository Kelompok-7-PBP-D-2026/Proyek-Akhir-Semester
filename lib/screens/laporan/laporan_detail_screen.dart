import 'package:flutter/material.dart';

import 'laporan.dart';
import 'laporan_widgets.dart';

class LaporanDetailScreen extends StatefulWidget {
  const LaporanDetailScreen({
    super.key,
    required this.id,
    required this.service,
  });
  final int id;
  final LaporanService service;

  @override
  State<LaporanDetailScreen> createState() => _LaporanDetailScreenState();
}

class _LaporanDetailScreenState extends State<LaporanDetailScreen> {
  late Future<Laporan> future = widget.service.detail(widget.id);

  Future<void> refresh() async {
    final request = widget.service.detail(widget.id);
    setState(() => future = request);
    try {
      await request;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => LaporanFrame(
    title: 'Detail Laporan',
    onRefresh: refresh,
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
        final metrics = {
          'Porsi tersalurkan': laporan.totalPorsi,
          'Donor terlibat': laporan.jumlahDonor,
          'Penerima terlibat': laporan.jumlahPenerima,
          'Klaim diambil': laporan.jumlahKlaim,
        };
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
              const SizedBox(height: 24),
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final metric in metrics.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 16,
                            runSpacing: 4,
                            children: [
                              Text(metric.key),
                              Text(
                                angkaLaporan(metric.value),
                                style: const TextStyle(
                                  color: laporanHijau,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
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
                            '${angkaLaporan(donor.totalPorsi)} porsi · '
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
