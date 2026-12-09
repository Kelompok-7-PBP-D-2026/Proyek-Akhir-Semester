import 'package:flutter/material.dart';

import 'laporan.dart';

const laporanHijau = Color(0xff19532b);
const laporanKuning = Color(0xffffca26);
const laporanKrem = Color(0xfffffbef);
const laporanKremCard = Color(0xfff3e8cc);
const laporanKremStrip = Color(0xfffaf3e3);
const laporanBorder = Color(0xffe4d8b6);
const laporanOranye = Color(0xfff86015);
const laporanKiwi = Color(0xff9abc04);
const laporanMerah = Color(0xffd42518);
const laporanTeksMuted = Color(0xff4a5d4f);

class LaporanFrame extends StatelessWidget {
  const LaporanFrame({
    super.key,
    required this.child,
    this.floatingActionButton,
    this.bottomNavigationBar,
  });

  final Widget child;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;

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
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class LaporanCircleButton extends StatelessWidget {
  const LaporanCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: laporanBorder, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: laporanHijau, size: 20),
      ),
    ),
  );
}

class LaporanSubHeader extends StatelessWidget {
  const LaporanSubHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Row(
      children: [
        LaporanCircleButton(
          icon: Icons.chevron_left,
          tooltip: 'Kembali',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'DonationFredoka',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: laporanHijau,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class LaporanStatTilesRow extends StatelessWidget {
  const LaporanStatTilesRow({
    super.key,
    required this.totalPorsi,
    required this.jumlahDonor,
    required this.jumlahPenerima,
    this.donorLabel = 'donor',
    this.compact = false,
  });

  final int? totalPorsi;
  final int? jumlahDonor;
  final int? jumlahPenerima;
  final String donorLabel;
  final bool compact;

  String _fmt(int? value) => value == null ? '—' : angkaLaporan(value);

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _StatTile(
            value: _fmt(totalPorsi),
            label: 'porsi',
            background: laporanHijau,
            valueColor: laporanKuning,
            labelColor: laporanKremCard,
            compact: compact,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            value: _fmt(jumlahDonor),
            label: donorLabel,
            background: laporanKuning,
            valueColor: laporanHijau,
            labelColor: laporanHijau,
            compact: compact,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            value: _fmt(jumlahPenerima),
            label: 'penerima',
            background: Colors.white,
            valueColor: laporanHijau,
            labelColor: laporanTeksMuted,
            outlined: true,
            compact: compact,
          ),
        ),
      ],
    ),
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.background,
    required this.valueColor,
    required this.labelColor,
    this.outlined = false,
    this.compact = false,
  });

  final String value;
  final String label;
  final Color background;
  final Color valueColor;
  final Color labelColor;
  final bool outlined;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 12 : 14,
      vertical: compact ? 12 : 16,
    ),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
      border: outlined ? Border.all(color: laporanBorder, width: 1.5) : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'DonationFredokaOne',
              fontSize: compact ? 22 : 26,
              color: valueColor,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'DonationPoppins',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
      ],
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
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: laporanHijau),
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

Future<bool> konfirmasiHapusLaporanModal(
  BuildContext context,
  Laporan laporan,
) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 600),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: laporanBorder,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 16),
            Image.asset(
              'assets/donasi/delete_illustration.png',
              width: 120,
              height: 88,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 12),
            const Text(
              'Hapus laporan ini?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DonationFredokaOne',
                fontSize: 24,
                color: laporanHijau,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${laporan.judul} akan dihapus dari daftar dan tidak bisa dikembalikan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'DonationPoppins',
                fontSize: 14,
                height: 1.5,
                color: laporanTeksMuted,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'File PDF yang sudah diunduh tidak ikut terhapus.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DonationPoppins',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: laporanHijau,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: laporanHijau,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: laporanHijau, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: laporanMerah,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('Ya, hapus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
