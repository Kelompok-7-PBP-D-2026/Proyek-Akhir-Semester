/// Warna, tipografi, komponen, dan helper bersama untuk halaman Klaim.
///
/// Mengikuti MBG Design System: palet kelompok, Fredoka untuk judul,
/// Poppins untuk isi, radius 12 (kontrol) / 20 (kartu) / 28 (tile warna).
library;

import 'package:flutter/material.dart';

// Path aset: samakan dengan yang terdaftar di pubspec.yaml (bagian assets:).
const kKlaimLogoAsset = 'assets/donasi/logo.png';
const kKlaimMascotAsset =
    'assets/donasi/delete_illustration.png'; // maskot di sheet konfirmasi
const kKlaimEmptyAsset = 'assets/donasi/empty.png'; // maskot "Belum ada klaim"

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

/// Skala tipografi design system. Memakai font yang sudah dibundel modul Donasi:
/// DonationFredoka (judul, font variabel) dan DonationPoppins (isi, bobot 400/700).
class KlaimText {
  KlaimText._();

  static const _fredoka = 'DonationFredoka';
  static const _poppins = 'DonationPoppins';

  /// Display M · Fredoka SemiBold 30/32
  static TextStyle get displayM => const TextStyle(
    fontFamily: _fredoka,
    fontSize: 30,
    height: 32 / 30,
    fontVariations: [FontVariation('wght', 600)],
    color: KlaimColors.green,
  );

  /// Judul halaman (KLAIM SAYA, KLAIM MASUK, KLAIM MAKANAN) · Poppins Bold 30/32.
  static TextStyle get pageTitle => const TextStyle(
    fontFamily: _poppins,
    fontSize: 24,
    height: 1.05,
    fontWeight: FontWeight.w900,
    letterSpacing: 0,
    color: KlaimColors.green,
  );

  /// Display S · Fredoka Medium 20/22
  static TextStyle get displayS => const TextStyle(
    fontFamily: _fredoka,
    fontSize: 20,
    height: 22 / 20,
    fontVariations: [FontVariation('wght', 500)],
    color: KlaimColors.green,
  );

  /// Body M · Poppins Regular 15/23
  static TextStyle get bodyM => const TextStyle(
    fontFamily: _poppins,
    fontSize: 15,
    height: 23 / 15,
    fontWeight: FontWeight.w400,
    color: KlaimColors.green,
  );

  /// Body Strong · Poppins Bold 15/23
  static TextStyle get bodyStrong =>
      bodyM.copyWith(fontWeight: FontWeight.w700);

  /// Caption · Poppins Bold 13/18
  static TextStyle get caption => const TextStyle(
    fontFamily: _poppins,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w700,
    color: KlaimColors.green,
  );

  /// Eyebrow · Poppins Bold 12, +12% letter spacing, huruf kapital
  static TextStyle get eyebrow => const TextStyle(
    fontFamily: _poppins,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 12 * 0.12,
    color: KlaimColors.green,
  );

  /// Eyebrow di header halaman (RIWAYAT, DONOR, CARI MAKANAN › KLAIM):
  /// di Figma berwarna oranye, bukan hijau.
  static TextStyle get eyebrowAccent =>
      eyebrow.copyWith(color: KlaimColors.orange);

  /// Button · Poppins Bold 15
  static TextStyle get button => const TextStyle(
    fontFamily: _poppins,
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

// ---- header merek (logo, lonceng, avatar) --------------------------------

/// Baris atas halaman tab: logo MBG, lonceng, dan avatar, seperti di Figma.
/// Bila modul lain sudah punya header yang sama, pakai itu dan hapus ini.
class KlaimBrandBar extends StatelessWidget {
  const KlaimBrandBar({
    super.key,
    this.showBack = false,
    this.initials = '',
    this.onBell,
    this.onAvatar,
  });

  /// Tampilkan tombol kembali (dipakai saat halaman dibuka sebagai rute baru).
  final bool showBack;
  final String initials;
  final VoidCallback? onBell;
  final VoidCallback? onAvatar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          if (showBack) ...[
            _circle(
              onTap: () => Navigator.of(context).maybePop(),
              child: const Icon(
                Icons.chevron_left,
                color: KlaimColors.green,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Image.asset(
            kKlaimLogoAsset,
            height: 36,
            errorBuilder: (_, _, _) => const Icon(
              Icons.restaurant_menu,
              color: KlaimColors.green,
              size: 32,
            ),
          ),
          const SizedBox(width: 10),
          Text('MBG', style: KlaimText.displayS),
          const Spacer(),
          _circle(
            onTap: onBell,
            child: const Icon(
              Icons.notifications_none,
              color: KlaimColors.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          _circle(
            onTap: onAvatar,
            fill: KlaimColors.yellow,
            border: KlaimColors.green,
            child: initials.isEmpty
                ? const Icon(
                    Icons.person_outline,
                    color: KlaimColors.green,
                    size: 22,
                  )
                : Text(initials, style: KlaimText.caption),
          ),
        ],
      ),
    );
  }

  Widget _circle({
    required Widget child,
    VoidCallback? onTap,
    Color fill = Colors.white,
    Color border = KlaimColors.border,
  }) {
    return Material(
      color: fill,
      shape: CircleBorder(side: BorderSide(color: border, width: 2)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Center(child: child)),
      ),
    );
  }
}

// ---- chip filter dan sheet konfirmasi ----------------------------------

class KlaimFilterChip extends StatelessWidget {
  const KlaimFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? KlaimColors.green : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? KlaimColors.green : KlaimColors.border,
          width: 2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            style: KlaimText.button.copyWith(
              color: selected ? Colors.white : KlaimColors.green,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sheet konfirmasi dengan maskot, judul, pesan, dan (opsional) peringatan merah.
/// Mengembalikan true bila pengguna menekan tombol konfirmasi.
Future<bool> showKlaimConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  String? warning,
  required String confirmLabel,
  IconData icon = Icons.sentiment_dissatisfied_outlined,
  String? mascotAsset = kKlaimMascotAsset,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: KlaimColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(KlaimRadius.tile),
      ),
    ),
    builder: (_) => _KlaimConfirmSheet(
      title: title,
      message: message,
      warning: warning,
      confirmLabel: confirmLabel,
      icon: icon,
      mascotAsset: mascotAsset,
    ),
  );
  return result == true;
}

class _KlaimConfirmSheet extends StatelessWidget {
  const _KlaimConfirmSheet({
    required this.title,
    required this.message,
    this.warning,
    required this.confirmLabel,
    required this.icon,
    this.mascotAsset,
  });

  final String title;
  final String message;
  final String? warning;
  final String confirmLabel;
  final IconData icon;
  final String? mascotAsset;

  Widget _iconBadge() {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: KlaimColors.orange.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 52, color: KlaimColors.orange),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: KlaimColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 20),
            // Maskot dari Figma; bila aset belum ada, jatuh ke ikon bulat.
            if (mascotAsset != null)
              Image.asset(
                mascotAsset!,
                height: 112,
                errorBuilder: (_, _, _) => _iconBadge(),
              )
            else
              _iconBadge(),
            const SizedBox(height: 14),
            Text(
              title,
              style: KlaimText.displayM.copyWith(fontSize: 24, height: 1.2),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
            ),
            if (warning != null && warning!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                warning!,
                textAlign: TextAlign.center,
                style: KlaimText.caption.copyWith(color: KlaimColors.red),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KlaimColors.green,
                        side: const BorderSide(
                          color: KlaimColors.green,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            KlaimRadius.control,
                          ),
                        ),
                        textStyle: KlaimText.button,
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: KlaimColors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            KlaimRadius.control,
                          ),
                        ),
                        textStyle: KlaimText.button,
                      ),
                      child: Text(confirmLabel),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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
