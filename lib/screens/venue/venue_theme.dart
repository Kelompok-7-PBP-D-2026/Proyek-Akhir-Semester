/// Font modul Venue, disamakan dengan modul lain (Poppins untuk teks).
/// Nama family 'DonationPoppins' dari pubspec.yaml modul Donasi.
library;

import 'package:flutter/material.dart';

import 'venue_widgets.dart';

const String kVenueFont = 'DonationPoppins';

/// Bungkus halaman venue supaya semua teks bawaan (app bar, tombol,
/// kolom isian, chip) ikut memakai Poppins.
class VenueFontScope extends StatelessWidget {
  const VenueFontScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: kVenueFont),
        primaryTextTheme: base.primaryTextTheme.apply(fontFamily: kVenueFont),
      ),
      child: child,
    );
  }
}

/// Judul halaman: label kecil oranye + judul ekstra tebal (sesuai Figma).
class VenueTitle extends StatelessWidget {
  const VenueTitle({super.key, required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: const TextStyle(
            fontFamily: kVenueFont,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: VenueColors.carrot,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontFamily: kVenueFont,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            height: 1.1,
            color: VenueColors.forest,
          ),
        ),
      ],
    );
  }
}
