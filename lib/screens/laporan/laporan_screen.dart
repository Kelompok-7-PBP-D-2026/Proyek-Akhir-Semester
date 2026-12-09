import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'laporan.dart';
import 'laporan_detail_screen.dart';
import 'laporan_widgets.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key, this.session});
  final AuthSession? session;

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  late final service = LaporanService(widget.session ?? sharedSession);
  late Future<HalamanLaporan> future = service.daftar(page);
  int page = 1;

  Future<void> load(int target) async {
    final request = service.daftar(target);
    setState(() {
      page = target;
      future = request;
    });
    // FutureBuilder displays errors, including during pull-to-refresh.
    try {
      await request;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => LaporanFrame(
    title: 'Laporan Dampak',
    onRefresh: () => load(1),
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
            padding: const EdgeInsets.all(20),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text(
                '${data.jumlah} laporan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              if (data.laporan.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Text(
                    'Belum ada laporan.',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final laporan in data.laporan)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: Colors.white,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LaporanDetailScreen(
                          id: laporan.id,
                          service: service,
                        ),
                      ),
                    ),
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
