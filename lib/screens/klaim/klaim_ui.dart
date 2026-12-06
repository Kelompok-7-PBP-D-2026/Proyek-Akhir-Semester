/// Warna, tipografi, komponen, dan helper bersama untuk halaman Klaim.
///
/// Mengikuti MBG Design System: palet kelompok, Fredoka untuk judul,
/// Poppins untuk isi, radius 12 (kontrol) / 20 (kartu) / 28 (tile warna).
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KlaimColors {
  KlaimColors._();

  // Palet design system.
  static const green = Color(0xFF19532B); // Forest Green
  static const yellow = Color(0xFFFFCA26); // Sunshine
  static const cream = Color(0xFFF3E8CC); // Cream
  static const orange = Color(
    0xFFF86015,
  ); // Crisp Carrot (tombol utama, bukan teks)
  static const kiwi = Color(0xFF9ABC04); // Kiwi
  static const red = Color(0xFFD42518); // Tomato Burst

  // Turunan untuk latar dan teks pendukung.
  static const background = Color(0xFFFCF5E5);
  static const card = Color(0xFFFFFCF5);
  static const border = Color(0xFFE9DCB9);
  static const muted = Color(0xFF4A5A4E);
}

class KlaimRadius {
  KlaimRadius._();

  static const double control = 12; // input, tombol
  static const double card = 20; // kartu
  static const double tile = 28; // tile warna
}

/// Skala tipografi design system. Judul Fredoka, isi Poppins.
class KlaimText {
  KlaimText._();

  /// Display M · Fredoka SemiBold 30/32
  static TextStyle get displayM => GoogleFonts.fredoka(
    fontSize: 30,
    height: 32 / 30,
    fontWeight: FontWeight.w600,
    color: KlaimColors.green,
  );

  /// Display S · Fredoka Medium 20/22
  static TextStyle get displayS => GoogleFonts.fredoka(
    fontSize: 20,
    height: 22 / 20,
    fontWeight: FontWeight.w500,
    color: KlaimColors.green,
  );

  /// Body M · Poppins Regular 15/23
  static TextStyle get bodyM => GoogleFonts.poppins(
    fontSize: 15,
    height: 23 / 15,
    fontWeight: FontWeight.w400,
    color: KlaimColors.green,
  );

  /// Body Strong · Poppins Bold 15/23
  static TextStyle get bodyStrong =>
      bodyM.copyWith(fontWeight: FontWeight.w700);

  /// Caption · Poppins Bold 13/18
  static TextStyle get caption => GoogleFonts.poppins(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w700,
    color: KlaimColors.green,
  );

  /// Eyebrow · Poppins Bold 12, +12% letter spacing, huruf kapital
  static TextStyle get eyebrow => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 12 * 0.12,
    color: KlaimColors.green,
  );

  /// Button · Poppins Bold 15
  static TextStyle get button => GoogleFonts.poppins(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: KlaimColors.green,
  );
}

SnackBar klaimSnackBar(String message, {bool error = false}) {
  return SnackBar(
    content: Text(
      message,
      style: KlaimText.bodyM.copyWith(color: Colors.white),
    ),
    backgroundColor: error ? KlaimColors.red : KlaimColors.green,
  );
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
        Text(title, style: KlaimText.displayS),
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
        borderRadius: BorderRadius.circular(KlaimRadius.card),
        border: Border.all(color: KlaimColors.border, width: 2),
      ),
      child: child,
    );
  }
}

/// Baris "label : nilai" untuk Rincian, Ringkasan, dan Lokasi.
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
              style: KlaimText.caption.copyWith(color: KlaimColors.muted),
            ),
          ),
          Expanded(
            child: Text(value.isEmpty ? '-' : value, style: KlaimText.bodyM),
          ),
        ],
      ),
    );
  }
}

/// Pil status: Sunshine (menunggu), Kiwi (sukses), Tomato Burst (batal/kedaluwarsa).
class KlaimStatusPill extends StatelessWidget {
  const KlaimStatusPill({super.key, required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (status) {
      'pending' => (KlaimColors.yellow, KlaimColors.green),
      'picked_up' => (KlaimColors.kiwi, KlaimColors.green),
      _ => (KlaimColors.red, Colors.white),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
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
          Text(label, style: KlaimText.caption.copyWith(color: fg)),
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
