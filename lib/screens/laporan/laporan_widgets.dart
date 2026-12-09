import 'package:flutter/material.dart';

import 'laporan.dart';

const laporanHijau = Color(0xff19532b);
const laporanKrem = Color(0xfffffbef);

class LaporanFrame extends StatelessWidget {
  const LaporanFrame({
    super.key,
    required this.title,
    required this.child,
    this.onRefresh,
    this.actions,
    this.floatingActionButton,
  });
  final String title;
  final Widget child;
  final VoidCallback? onRefresh;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(
        context,
      ).textTheme.apply(fontFamily: 'DonationPoppins'),
      colorScheme: Theme.of(
        context,
      ).colorScheme.copyWith(primary: laporanHijau),
    ),
    child: Scaffold(
      backgroundColor: laporanKrem,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: laporanKrem,
        foregroundColor: laporanHijau,
        actions: [
          ...?actions,
          if (onRefresh != null)
            IconButton(
              tooltip: 'Muat ulang laporan',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class LaporanMetricsCard extends StatelessWidget {
  const LaporanMetricsCard({
    super.key,
    required this.totalPorsi,
    required this.jumlahDonor,
    required this.jumlahPenerima,
    required this.jumlahKlaim,
  });

  final int? totalPorsi;
  final int? jumlahDonor;
  final int? jumlahPenerima;
  final int? jumlahKlaim;

  @override
  Widget build(BuildContext context) {
    final metrics = {
      'Porsi tersalurkan': totalPorsi,
      'Donor terlibat': jumlahDonor,
      'Penerima terlibat': jumlahPenerima,
      'Klaim diambil': jumlahKlaim,
    };
    return Card(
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
    );
  }
}

class LaporanError extends StatelessWidget {
  const LaporanError({super.key, required this.error, required this.onRetry});
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.info_outline, color: laporanHijau, size: 40),
          const SizedBox(height: 16),
          Text(pesanLaporan(error), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}
