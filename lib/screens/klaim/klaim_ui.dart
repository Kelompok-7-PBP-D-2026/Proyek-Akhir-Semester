/// Komponen dan helper bersama untuk halaman Klaim (3A, 3B, 3C).
library;

import 'package:flutter/material.dart';

class KlaimColors {
  KlaimColors._();

  static const background = Color(0xFFFDF4E2);
  static const card = Color(0xFFFFFCF5);
  static const border = Color(0xFFE9DCB9);
  static const green = Color(0xFF1B4D2B);
  static const orange = Color(0xFFF96316);
  static const yellow = Color(0xFFFFC928);
  static const red = Color(0xFFD62718);
  static const stepperBg = Color(0xFFF1E6CC);
  static const muted = Color(0xFF4A5A4E);
  static const lime = Color(0xFF9DBE1C);
}

/// AppBar dengan tombol kembali bulat dan judul, seperti di desain.
PreferredSizeWidget klaimAppBar(BuildContext context, String title) {
  return AppBar(
    backgroundColor: KlaimColors.background,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    automaticallyImplyLeading: false,
    titleSpacing: 20,
    title: Row(
      children: [
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(
            side: BorderSide(color: KlaimColors.border, width: 2),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.chevron_left,
                color: KlaimColors.green,
                size: 28,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            color: KlaimColors.green,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// Kartu krem berborder, dasar semua bagian.
class KlaimCard extends StatelessWidget {
  const KlaimCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: KlaimColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: KlaimColors.border, width: 2),
      ),
      child: child,
    );
  }
}

/// Baris "label : nilai" untuk Rincian dan Lokasi.
class KlaimInfoRow extends StatelessWidget {
  const KlaimInfoRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: KlaimColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(color: KlaimColors.green, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pil status: kuning (menunggu), hijau berborder (sudah diambil), merah (lainnya).
class KlaimStatusPill extends StatelessWidget {
  const KlaimStatusPill({super.key, required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color? border) = switch (status) {
      'pending' => (KlaimColors.yellow, KlaimColors.green, null),
      'picked_up' => (
        KlaimColors.stepperBg,
        KlaimColors.green,
        KlaimColors.green,
      ),
      _ => (KlaimColors.red, Colors.white, null),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: border == null ? null : Border.all(color: border, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- format tanggal ------------------------------------------------------

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// "14.30"
String formatClock(DateTime value) {
  final l = value.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}.${l.minute.toString().padLeft(2, '0')}';
}

/// "16 Okt, 14.30"
String formatDateShort(DateTime value) {
  final l = value.toLocal();
  return '${l.day} ${_months[l.month - 1]}, ${formatClock(l)}';
}

/// "16 Okt 2026, 14.00"
String formatDateLong(DateTime value) {
  final l = value.toLocal();
  return '${l.day} ${_months[l.month - 1]} ${l.year}, ${formatClock(l)}';
}
