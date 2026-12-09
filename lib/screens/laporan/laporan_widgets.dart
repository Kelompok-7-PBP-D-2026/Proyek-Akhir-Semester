import 'package:flutter/material.dart';

import 'laporan.dart';

const laporanHijau = Color(0xff19532b);
const laporanKrem = Color(0xfffffbef);

class LaporanFrame extends StatelessWidget {
  const LaporanFrame({
    super.key,
    required this.title,
    required this.child,
    required this.onRefresh,
  });
  final String title;
  final Widget child;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme
          .apply(fontFamily: 'DonationPoppins'),
    ),
    child: Scaffold(
      backgroundColor: laporanKrem,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: laporanKrem,
        foregroundColor: laporanHijau,
        actions: [
          IconButton(
            tooltip: 'Muat ulang laporan',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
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
