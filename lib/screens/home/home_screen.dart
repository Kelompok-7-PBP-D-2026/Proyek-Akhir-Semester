// BERANDA BERSAMA SESUAI ROLE
// HomeScreen menampilkan ringkasan donor/penerima; AdminHomeScreen memakai menu admin.
// Data Donasi berasal dari DonationService; ringkasan Klaim memanggil service teman
// dengan sesi yang sama. onNavigate berpindah tab melalui main.dart.
// Semua role membaca dampak tahunan melalui LaporanService milik Joshua.
// Widget kecil di bawah memisahkan hero, kartu, statistik, dan teks bergerak.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../auth/auth_session.dart';
import '../../config/api_config.dart';
import '../donasi/donation.dart';
import '../donasi/donation_form_screen.dart';
import '../donasi/donation_detail_screen.dart';
import '../donasi/donation_service.dart';
import '../klaim/claim_service.dart';
import '../klaim/klaim.dart';
import '../klaim/klaim_form_screen.dart';
import '../laporan/laporan.dart';
import '../venue/venue_form_screen.dart';
import '../venue/venue_service.dart';

// Endpoint Joshua ini hanya memberi angka agregat untuk pengguna login.
// Error tetap diteruskan ke FutureBuilder agar 404/503 tidak dianggap angka 0.
Future<PratinjauLaporan?> _fetchImpactSummary(AuthSession session) {
  final Future<PratinjauLaporan?> request = session.user == null
      ? Future.value(null)
      : LaporanService(session).ringkasan();
  // ListView baru membangun bagian Dampak saat mendekati layar. Pasang listener
  // error sejak request dimulai; FutureBuilder tetap menerima error yang sama
  // ketika bagian itu dibangun, sehingga pesan dan tombol retry tetap muncul.
  request.ignore();
  return request;
}

const _green = Color(0xff19532b);
const _cream = Color(0xfffbf6e8);
const _yellow = Color(0xffffca26);
const _orange = Color(0xfff86015);

// Header bersama untuk semua role, mengikuti avatar dan badge pada Figma.
class _HomeAvatar extends StatelessWidget {
  const _HomeAvatar({required this.name, required this.onTap});
  final String? name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = (name ?? '').trim().split(RegExp(r'\s+'));
    final initials = words
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return Semantics(
      button: true,
      label: 'Buka profil',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _yellow,
            border: Border.all(color: _green, width: 2),
          ),
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: const TextStyle(
              fontFamily: 'DonationFredoka',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _green,
            ),
          ),
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: _green,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: _yellow,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'DonationPoppins',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: _yellow,
          ),
        ),
      ],
    ),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.onNavigate,
    this.service,
  });
  final AuthSession session;
  final ValueChanged<int> onNavigate;
  final DonationService? service;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final DonationService service =
      widget.service ?? DonationService(client: widget.session.moduleClient);
  late Future<DonationPage> donations;
  late final ClaimService claims = ClaimService(
    client: widget.session.moduleClient,
  );
  late Future<_ClaimSummary?> claimSummary;
  late Future<ClaimStats?> donorStats;
  late Future<int?> deliveredPortions;
  late Future<PratinjauLaporan?> impactSummary;

  @override
  void initState() {
    super.initState();
    _load();
    widget.session.addListener(_sessionChanged);
  }

  // Data beranda dipilih menurut role, dengan sesi yang sama untuk tiap service.
  void _load() {
    final isDonor = widget.session.user?['role'] == 'donor';
    donations = service.fetchDonations(mine: isDonor);
    donorStats = isDonor ? _loadDonorStats() : Future.value(null);
    deliveredPortions = isDonor ? _loadDeliveredPortions() : Future.value(null);
    claimSummary = _loadClaimSummary();
    impactSummary = _fetchImpactSummary(widget.session);
  }

  // Baca statistik Klaim donor. null berarti data belum dapat dipastikan, bukan 0.
  Future<ClaimStats?> _loadDonorStats() async {
    try {
      return await claims.fetchStats();
    } catch (_) {
      return null;
    }
  }

  // Porsi tersalurkan dihitung dari semua halaman klaim picked_up. Jika salah satu
  // halaman gagal, jangan menampilkan total sebagian sebagai angka final.
  Future<int?> _loadDeliveredPortions() async {
    try {
      var total = 0;
      // Jumlahkan semua halaman klaim selesai, bukan hanya halaman pertama.
      for (var page = 1; page <= 100; page++) {
        final result = await claims.fetchIncoming(
          status: 'picked_up',
          page: page,
        );
        total += result.items.fold<int>(0, (sum, item) => sum + item.portions);
        if (!result.hasNext) return total;
      }
    } catch (_) {
      // Hindari menampilkan jumlah sebagian ketika request gagal.
    }
    return null;
  }

  // Donor melihat jumlah menunggu; penerima melihat klaim aktif dan kode ambil.
  // File ini membaca ringkasan, bukan mengimplementasikan transaksi modul Klaim.
  Future<_ClaimSummary?> _loadClaimSummary() async {
    try {
      final role = widget.session.user?['role'];
      if (role == 'donor') {
        final stats = await donorStats;
        if (stats == null) return null;
        return _ClaimSummary('${stats.waiting} klaim menunggu');
      }
      if (role == 'penerima') {
        final page = await claims.fetchClaims(status: 'pending', pageSize: 1);
        if (page.items.isEmpty) {
          return const _ClaimSummary('Belum ada klaim aktif');
        }
        final item = page.items.first;
        return _ClaimSummary(
          'Klaim aktif: ${item.foodName}',
          code: item.pickupCode,
        );
      }
    } catch (_) {
      // Klaim tetap dapat dibuka di tabnya untuk melihat detail error.
    }
    return null;
  }

  // Perubahan sesi memuat ulang Future sesuai akun baru, lalu setState memperbarui UI.
  void _sessionChanged() {
    if (mounted) setState(_load);
  }

  // Pintasan beranda membuka form Donasi yang sama. Setelah POST sukses dan
  // form mengembalikan true, data/statistik beranda dimuat ulang.
  Future<void> _createDonation() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationFormScreen(
          onSubmit: (input) async {
            await service.create(input);
          },
        ),
      ),
    );
    if (!mounted || saved != true) return;
    setState(_load);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Donasi berhasil dibuat.')));
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final donor = user?['role'] == 'donor';
    final profile = user?['profile'];
    final name = profile is Map
        ? (donor ? profile['nama_unit'] : profile['nama_lengkap'])
        : null;
    final displayName = name?.toString().trim().isNotEmpty == true
        ? name.toString()
        : user?['username']?.toString();
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: RefreshIndicator(
              onRefresh: () async {
                setState(_load);
                try {
                  await Future.wait<Object?>([donations, impactSummary]);
                } catch (_) {}
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/donasi/logo.png',
                              width: 44,
                              height: 44,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'MBG',
                              style: TextStyle(
                                fontFamily: 'DonationFredoka',
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: _green,
                              ),
                            ),
                            const Spacer(),
                            _HomeAvatar(
                              name: displayName,
                              onTap: () => widget.onNavigate(4),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayName == null
                                    ? 'Selamat datang!'
                                    : 'Halo, $displayName!',
                                style: const TextStyle(
                                  fontFamily: 'DonationFredoka',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: _green,
                                ),
                              ),
                            ),
                            if (donor || user?['role'] == 'penerima')
                              _RolePill(donor ? 'Donor' : 'Penerima'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _Hero(
                          donor: donor,
                          loggedIn: user != null,
                          onTap: () {
                            if (donor) {
                              _createDonation();
                            } else {
                              widget.onNavigate(user == null ? 4 : 1);
                            }
                          },
                        ),
                        FutureBuilder<_ClaimSummary?>(
                          future: claimSummary,
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _ClaimSummaryCard(
                                donor: donor,
                                summary: snapshot.data!.text,
                                pickupCode: snapshot.data!.code,
                                onTap: () => widget.onNavigate(2),
                              ),
                            );
                          },
                        ),
                        if (donor) ...[
                          const SizedBox(height: 14),
                          _DonationPreview(
                            donor: true,
                            donations: donations,
                            service: service,
                            session: widget.session,
                            onNavigate: () => widget.onNavigate(1),
                            onReload: () => setState(_load),
                          ),
                          const SizedBox(height: 20),
                        ] else
                          const SizedBox(height: 20),
                      ],
                    ),
                  ),
                  const _MarqueeStrip(),
                  if (donor)
                    _ContributionSection(
                      donations: donations,
                      donorStats: donorStats,
                      deliveredPortions: deliveredPortions,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 22,
                      ),
                      child: _DonationPreview(
                        donor: false,
                        donations: donations,
                        service: service,
                        session: widget.session,
                        onNavigate: () => widget.onNavigate(1),
                        onReload: () => setState(_load),
                      ),
                    ),
                  _HowItWorks(donor: donor),
                  if (!donor) const _MarqueeStrip(),
                  FutureBuilder<PratinjauLaporan?>(
                    future: impactSummary,
                    builder: (_, impact) => _ImpactSection(
                      summary: impact,
                      periodLabel: 'tahun berjalan',
                      onRetry: () => setState(_load),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.donor,
    required this.loggedIn,
    required this.onTap,
  });
  final bool donor, loggedIn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _RoleHero(
    eyebrow: donor ? 'UNTUK DONOR' : 'UNTUK PENERIMA',
    titleStart: donor ? 'BAGIKAN ' : 'CARI ',
    titleHighlight: donor ? 'MAKANAN SURPLUS' : 'MAKANAN GRATIS',
    titleEnd: donor ? ' ACARAMU' : ' DI SEKITARMU',
    description: donor
        ? 'Unggah porsi lengkap dengan lokasi dan batas waktu. Penerima langsung bisa melihatnya.'
        : 'Temukan makanan yang tersedia di lingkungan kampus.',
    button: !loggedIn
        ? 'Masuk atau daftar'
        : donor
        ? 'Mulai donasi'
        : 'Mulai cari makanan',
    icon: donor ? 'plus' : 'search',
    illustration: donor ? 'donor' : 'penerima',
    onTap: onTap,
  );
}

class _RoleHero extends StatelessWidget {
  const _RoleHero({
    required this.eyebrow,
    required this.titleStart,
    required this.titleHighlight,
    required this.titleEnd,
    required this.description,
    required this.button,
    required this.icon,
    required this.illustration,
    required this.onTap,
  });
  final String eyebrow,
      titleStart,
      titleHighlight,
      titleEnd,
      description,
      button,
      icon,
      illustration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: _green,
      borderRadius: BorderRadius.circular(28),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Image.asset(
              'assets/home/$illustration.png',
              width: illustration == 'penerima' ? 190 : 180,
              height: illustration == 'penerima' ? 190 : 180,
              fit: BoxFit.contain,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    color: _yellow,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 210),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: titleStart),
                        TextSpan(
                          text: titleHighlight,
                          style: const TextStyle(color: _yellow),
                        ),
                        TextSpan(text: titleEnd),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontWeight: FontWeight.w900,
                      color: Color(0xfff3e8cc),
                      height: 1,
                      fontSize: 27,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 210),
                  child: Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      color: Color(0xfff3e8cc),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: onTap,
                  icon: SvgPicture.asset(
                    'assets/home/$icon.svg',
                    width: 20,
                    height: 20,
                  ),
                  label: Text(button),
                  style: FilledButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: const Color(0xff0f2e19),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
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

class _DonationPreview extends StatelessWidget {
  const _DonationPreview({
    required this.donor,
    required this.donations,
    required this.service,
    required this.session,
    required this.onNavigate,
    required this.onReload,
  });
  final bool donor;
  final Future<DonationPage> donations;
  final DonationService service;
  final AuthSession session;
  final VoidCallback onNavigate, onReload;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: donor ? 'DONASI ' : 'MAKANAN '),
                    TextSpan(
                      text: donor ? 'AKTIF' : 'TERSEDIA',
                      style: const TextStyle(color: _orange),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontFamily: 'DonationPoppins',
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: _green,
                ),
              ),
            ),
            TextButton(
              onPressed: onNavigate,
              child: const Text(
                'Lihat semua ›',
                style: TextStyle(
                  fontFamily: 'DonationPoppins',
                  color: _orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FutureBuilder<DonationPage>(
          future: donations,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return TextButton(
                onPressed: onReload,
                child: const Text('Donasi belum dapat dimuat. Coba lagi'),
              );
            }
            // Preview hanya menampilkan donasi yang masih bersisa dan belum lewat batas.
            // Batasi jumlah kartu agar ringkasan tidak berubah menjadi seluruh daftar.
            final items = snapshot.data!.items
                .where(
                  (d) =>
                      d.portionCount > 0 &&
                      d.pickupEndsAt.isAfter(DateTime.now()),
                )
                .take(donor ? 2 : 4)
                .toList();
            if (items.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  donor
                      ? 'Belum ada donasi aktif.'
                      : 'Belum ada makanan tersedia.',
                ),
              );
            }
            // Donor membuka detail dengan service/sesi yang sama; hasil edit/hapus
            // mengabari beranda untuk mengambil ulang data.
            void openDetail(Donation item) async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => DonationDetailScreen(
                    id: item.id,
                    service: service,
                    session: session,
                  ),
                ),
              );
              if (changed == true && context.mounted) onReload();
            }

            // Kartu penerima menuju form Klaim; hasil sukses memuat ulang beranda.
            void openClaim(Donation item) async {
              final claim = await Navigator.of(context).push<Claim>(
                MaterialPageRoute(
                  builder: (_) => KlaimFormScreen(
                    donationId: item.id,
                    service: ClaimService(client: session.moduleClient),
                  ),
                ),
              );
              if (claim != null && context.mounted) onReload();
            }

            if (donor) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in items)
                    _ActiveDonationRow(
                      donation: item,
                      onTap: () => openDetail(item),
                    ),
                  if (items.any(
                    (item) =>
                        item.totalPortions != null &&
                        item.claimedPortions != null &&
                        item.totalPortions! > 0,
                  ))
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Bar oranye = porsi yang sudah diklaim.',
                        style: TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 11,
                          color: Color(0xff4a5d4f),
                        ),
                      ),
                    ),
                ],
              );
            }
            return SizedBox(
              height: 250,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _FoodCard(
                  donation: items[i],
                  onTap: () => openClaim(items[i]),
                ),
              ),
            );
          },
        ),
      ],
    );
    return donor
        ? Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xffe4d8b6), width: 1.5),
            ),
            child: content,
          )
        : content;
  }
}

// Porsi diklaim mencakup klaim menunggu dan yang sudah diambil, sesuai API.
class _ActiveDonationRow extends StatelessWidget {
  const _ActiveDonationRow({required this.donation, required this.onTap});
  final Donation donation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = donation.totalPortions;
    final claimed = donation.claimedPortions;
    // Bar hanya digambar jika total dan porsi diklaim benar-benar tersedia.
    // Porsi pending ikut diklaim; berbeda dengan picked_up yang sudah diambil.
    final hasProgress = total != null && total > 0 && claimed != null;
    final remaining = hasProgress
        ? '${donation.portionCount} dari $total porsi tersisa'
        : '${donation.portionCount} porsi tersisa';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation.name,
                        style: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff0f2e19),
                        ),
                      ),
                      Text(
                        '$remaining · ${_deadline(donation.pickupEndsAt)}',
                        style: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xff4a5d4f),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(label: donation.statusLabel),
              ],
            ),
            if (hasProgress) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  // Rasio 0..1 menunjukkan bagian yang sudah diklaim, bukan bagian tersisa.
                  // clamp menjaga nilai progress tetap valid saat data berubah.
                  value: (claimed / total).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: const Color(0xfff3e8cc),
                  valueColor: const AlwaysStoppedAnimation<Color>(_orange),
                  semanticsLabel: 'Porsi diklaim: $claimed dari $total porsi',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _deadline(DateTime value) {
  final wib = value.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return 'Sebelum ${two(wib.hour)}.${two(wib.minute)}';
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xff9abc04),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      '● $label',
      style: const TextStyle(
        fontFamily: 'DonationPoppins',
        color: Color(0xff0f2e19),
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.donation, required this.onTap});
  final Donation donation;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 250,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xffe4d8b6), width: 1.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 103,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: _yellow,
                      child: donation.photoUrl == null
                          ? Center(
                              child: SvgPicture.asset(
                                'assets/home/food_illustration.svg',
                              ),
                            )
                          : Image.network(
                              Uri.parse(ApiConfig.activeUrl)
                                  .resolve(donation.photoUrl!)
                                  .toString(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: SvgPicture.asset(
                                  'assets/home/food_illustration.svg',
                                ),
                              ),
                            ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: _StatusChip(label: donation.statusLabel),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'DonationFredoka',
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: _green,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${donation.portionCount} porsi · ${donation.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 11,
                          color: Color(0xff4a5d4f),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xffd42518),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _deadline(donation.pickupEndsAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'DonationPoppins',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xfff3e8cc),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          FilledButton(
                            onPressed: onTap,
                            style: FilledButton.styleFrom(
                              backgroundColor: _yellow,
                              foregroundColor: const Color(0xff0f2e19),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Pesan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ContributionSection extends StatelessWidget {
  const _ContributionSection({
    required this.donations,
    required this.donorStats,
    required this.deliveredPortions,
  });
  final Future<DonationPage> donations;
  final Future<ClaimStats?> donorStats;
  final Future<int?> deliveredPortions;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(first: 'KONTRIBUSI ', highlight: 'KAMU'),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: FutureBuilder<DonationPage>(
                  future: donations,
                  builder: (_, snapshot) => _StatCard(
                    value: snapshot.hasData
                        ? '${snapshot.data!.totalCount}'
                        : '—',
                    label: 'donasi dibagikan',
                    color: _green,
                    valueColor: _yellow,
                    labelColor: const Color(0xfff3e8cc),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FutureBuilder<int?>(
                  future: deliveredPortions,
                  builder: (_, snapshot) => _StatCard(
                    value: snapshot.data?.toString() ?? '—',
                    label: 'porsi tersalurkan',
                    color: _yellow,
                    valueColor: _green,
                    labelColor: _green,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FutureBuilder<ClaimStats?>(
                  future: donorStats,
                  builder: (_, snapshot) => _StatCard(
                    value: snapshot.data?.pickedUp.toString() ?? '—',
                    label: 'klaim selesai',
                    color: Colors.white,
                    valueColor: _green,
                    labelColor: const Color(0xff4a5d4f),
                    outlined: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.first,
    required this.highlight,
    this.size = 22,
  });
  final String first, highlight;
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: first),
        TextSpan(
          text: highlight,
          style: const TextStyle(color: _orange),
        ),
      ],
    ),
    style: TextStyle(
      fontFamily: 'DonationPoppins',
      fontWeight: FontWeight.w900,
      fontSize: size,
      color: _green,
      height: 1.1,
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.color,
    required this.valueColor,
    required this.labelColor,
    this.outlined = false,
    this.centered = false,
  });
  final String value, label;
  final Color color, valueColor, labelColor;
  final bool outlined, centered;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: outlined
          ? Border.all(color: const Color(0xffe4d8b6), width: 1.5)
          : null,
    ),
    child: Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'DonationFredoka',
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontFamily: 'DonationPoppins',
            fontSize: 11,
            height: 1.4,
            color: labelColor,
          ),
        ),
      ],
    ),
  );
}

class _ImpactSection extends StatelessWidget {
  const _ImpactSection({
    this.inset = 20,
    this.summary,
    this.onRetry,
    this.periodLabel,
  });
  final double inset;
  final AsyncSnapshot<PratinjauLaporan?>? summary;
  final VoidCallback? onRetry;
  final String? periodLabel;

  // Angka global berasal dari ringkasan periode, bukan menjumlahkan snapshot
  // laporan yang periodenya dapat tumpang tindih. null tetap ditampilkan sebagai
  // belum tersedia; angka 0 hanya muncul jika server benar-benar mengirim 0.
  PratinjauLaporan? get data =>
      summary?.connectionState == ConnectionState.done &&
          summary?.hasError == false
      ? summary?.data
      : null;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(inset, 26, inset, 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(
                    first: 'DAMPAK KITA ',
                    highlight: 'BERSAMA',
                    size: 28,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Setiap donasi mencegah makanan terbuang sia-sia sekaligus membantu teman-teman di kampus.',
                    style: TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0xff4a5d4f),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Image.asset('assets/home/heart.png', width: 104, height: 104),
          ],
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  value: data == null ? '—' : angkaLaporan(data!.totalPorsi),
                  label: 'porsi tersalurkan tahun ini',
                  color: _green,
                  valueColor: _yellow,
                  labelColor: Color(0xfff3e8cc),
                  centered: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  value: data == null ? '—' : angkaLaporan(data!.jumlahDonor),
                  label: 'pihak acara ikut berdonasi',
                  color: _yellow,
                  valueColor: _green,
                  labelColor: _green,
                  centered: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          summary == null
              ? 'Data dampak belum tersedia.'
              : summary!.connectionState != ConnectionState.done
              ? 'Memuat data dampak…'
              : summary!.hasError
              ? 'Data dampak belum dapat dimuat.'
              : 'Klaim yang sudah diambil pada $periodLabel.',
          style: const TextStyle(fontSize: 11, color: Color(0xff4a5d4f)),
        ),
        if (summary?.hasError == true && onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks({required this.donor});
  final bool donor;
  @override
  Widget build(BuildContext context) {
    final steps = donor
        ? [
            (
              '1. TITIPKAN MAKANAN',
              'Isi nama makanan, jumlah porsi, lokasi, dan jam kedaluwarsa.',
            ),
            (
              '2. TERIMA KLAIM',
              'Penerima memesan porsi dan memilih waktu ambil.',
            ),
            (
              '3. SETUJUI DENGAN KODE',
              'Cocokkan kode ambil penerima saat makanan diambil.',
            ),
            (
              '4. DAMPAK TERCATAT',
              'Porsi yang tersalurkan tercatat untuk laporan dampak.',
            ),
          ]
        : [
            ('1. CARI MAKANAN', 'Lihat donasi yang tersedia.'),
            (
              '2. PESAN PORSI',
              'Pilih jumlah porsi dan waktu ambil, lalu kirim klaim.',
            ),
            ('3. DAPAT KODE', 'Lihat kode pengambilan pada detail klaim.'),
            (
              '4. AMBIL DAN NIKMATI',
              'Tunjukkan kode di lokasi, donor menandai klaim selesai.',
            ),
          ];
    return Container(
      color: _green,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      child: Column(
        children: [
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'CARA '),
                TextSpan(
                  text: 'KERJA',
                  style: TextStyle(color: _yellow),
                ),
              ],
            ),
            style: TextStyle(
              color: Color(0xfff3e8cc),
              fontFamily: 'DonationPoppins',
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: EdgeInsets.only(bottom: row == 0 ? 14 : 0),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    for (var col = 0; col < 2; col++)
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.only(
                            left: col == 1 ? 5 : 0,
                            right: col == 0 ? 5 : 0,
                          ),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                steps[row * 2 + col].$1,
                                style: const TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  color: _green,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                steps[row * 2 + col].$2,
                                style: const TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                  height: 1.45,
                                  color: Color(0xff4a5d4f),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Beranda admin memakai alur navigasi yang sama ketika API sesi menyediakan role admin.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({
    super.key,
    required this.session,
    required this.onNavigate,
  });
  final AuthSession session;
  final ValueChanged<int> onNavigate;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<PratinjauLaporan?> _impact;
  AuthSession get session => widget.session;
  void onNavigate(int index) => widget.onNavigate(index);

  @override
  void initState() {
    super.initState();
    _loadImpact();
    session.addListener(_reloadImpact);
  }

  // Gunakan service Joshua dan cookie sesi yang sama. Backend menentukan periode
  // tahun berjalan menurut WIB. Tidak perlu membuat/menyimpan laporan baru;
  // endpoint CRUD dan detail Laporan tetap khusus admin.
  void _loadImpact() {
    _impact = _fetchImpactSummary(session);
  }

  void _reloadImpact() {
    if (mounted) setState(_loadImpact);
  }

  @override
  void didUpdateWidget(covariant AdminHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != session) {
      oldWidget.session.removeListener(_reloadImpact);
      session.addListener(_reloadImpact);
      _loadImpact();
    }
  }

  @override
  void dispose() {
    session.removeListener(_reloadImpact);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cream,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: RefreshIndicator(
            onRefresh: () async {
              _reloadImpact();
              try {
                await _impact;
              } catch (_) {
                // FutureBuilder menampilkan error dan tombol mencoba kembali.
              }
            },
            child: FutureBuilder<PratinjauLaporan?>(
              future: _impact,
              builder: (context, impact) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/donasi/logo.png',
                        width: 44,
                        height: 44,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'MBG',
                        style: TextStyle(
                          fontFamily: 'DonationFredoka',
                          fontSize: 22,
                          color: _green,
                        ),
                      ),
                      const Spacer(),
                      _HomeAvatar(
                        name: session.user?['username']?.toString() ?? 'Admin',
                        onTap: () => onNavigate(4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Halo, ${session.user?['username'] ?? 'Admin'}!',
                          style: const TextStyle(
                            fontFamily: 'DonationFredoka',
                            color: _green,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const _RolePill('Admin'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _RoleHero(
                    eyebrow: 'UNTUK ADMIN',
                    titleStart: 'PANTAU ',
                    titleHighlight: 'DAMPAK MBG',
                    titleEnd: ' DI KAMPUS',
                    description: 'Lihat laporan dan kelola informasi bersama.',
                    button: 'Lihat laporan',
                    icon: 'plus',
                    illustration: 'admin',
                    onTap: () => onNavigate(2),
                  ),
                  const SizedBox(height: 14),
                  _AdminStats(
                    session: session,
                    impact: impact,
                    request: _impact,
                  ),
                  const SizedBox(height: 20),
                  const _FullBleedMarquee(),
                  const SizedBox(height: 24),
                  const _SectionTitle(first: 'AKSES ', highlight: 'CEPAT'),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) => Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _AdminShortcut(
                          width: (constraints.maxWidth - 10) / 2,
                          label: 'Kelola venue',
                          subtitle: 'Lihat lokasi pengambilan',
                          icon: Icons.place_outlined,
                          color: _yellow,
                          onTap: () => onNavigate(1),
                        ),
                        _AdminShortcut(
                          width: (constraints.maxWidth - 10) / 2,
                          label: 'Laporan dampak',
                          subtitle: 'Lihat laporan',
                          icon: Icons.bar_chart,
                          color: const Color(0xff9abc04),
                          onTap: () => onNavigate(2),
                        ),
                        _AdminShortcut(
                          width: (constraints.maxWidth - 10) / 2,
                          label: 'Daftar donor',
                          subtitle: 'Lihat daftar donor',
                          icon: Icons.people_outline,
                          color: const Color(0xfff3e8cc),
                          onTap: () => onNavigate(3),
                        ),
                        _AdminShortcut(
                          width: (constraints.maxWidth - 10) / 2,
                          label: 'Tambah venue',
                          subtitle: 'Cari lewat peta',
                          icon: Icons.add,
                          color: Colors.white,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => VenueFormScreen(
                                service: VenueService(
                                  client: session.moduleClient,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _ImpactSection(
                    inset: 0,
                    summary: impact,
                    onRetry: _reloadImpact,
                    periodLabel: 'tahun berjalan',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AdminShortcut extends StatelessWidget {
  const _AdminShortcut({
    required this.label,
    required this.subtitle,
    required this.width,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label, subtitle;
  final double width;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _green,
                child: Icon(icon, color: _yellow, size: 18),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'DonationFredoka',
                  fontWeight: FontWeight.bold,
                  color: _green,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'DonationPoppins',
                  fontSize: 11,
                  color: _green,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _FullBleedMarquee extends StatelessWidget {
  const _FullBleedMarquee();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 45,
    child: LayoutBuilder(
      builder: (context, constraints) => OverflowBox(
        minWidth: constraints.maxWidth + 40,
        maxWidth: constraints.maxWidth + 40,
        child: const _MarqueeStrip(),
      ),
    ),
  );
}

/// Pesan pendek bergerak perlahan dan dapat digeser ke kedua arah.
class _MarqueeStrip extends StatefulWidget {
  const _MarqueeStrip();
  @override
  State<_MarqueeStrip> createState() => _MarqueeStripState();
}

class _MarqueeStripState extends State<_MarqueeStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  bool _reduceMotion = false;
  static const _message = 'MAKANAN BERLEBIH GRATIS';

  @override
  // Hormati pengaturan kurangi animasi. Jika animasi diizinkan, controller
  // mengulang pergerakan teks; saat widget dilepas controller harus di-dispose.
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      fontFamily: 'DonationPoppins',
      color: Color(0xfff3e8cc),
      fontSize: 14,
      fontWeight: FontWeight.w900,
    );
    // Ukur lebar pesan memakai font dan skala teks saat ini, lalu tambahkan
    // ruang untuk titik/jarak agar pengulangan tidak terpotong di tengah kata.
    final painter = TextPainter(
      text: const TextSpan(text: _message, style: textStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final segmentWidth = painter.width + 64;
    return Semantics(
      label: _message,
      child: ClipRect(
        child: GestureDetector(
          key: const ValueKey('home_marquee'),
          behavior: HitTestBehavior.opaque,
          // Hentikan animasi saat diseret. Geser delta piksel menjadi bagian dari satu
          // segmen; modulo 1 membuat teks berulang mulus. Lanjutkan setelah drag selesai.
          onHorizontalDragStart: (_) => _animation.stop(),
          onHorizontalDragUpdate: (details) => _animation.value =
              (_animation.value - details.delta.dx / segmentWidth) % 1,
          onHorizontalDragEnd: (_) {
            if (!_reduceMotion) _animation.repeat();
          },
          onHorizontalDragCancel: () {
            if (!_reduceMotion) _animation.repeat();
          },
          child: Container(
            color: _green,
            height: 45,
            child: LayoutBuilder(
              builder: (context, constraints) => AnimatedBuilder(
                animation: _animation,
                builder: (context, _) => Stack(
                  children: [
                    Positioned(
                      left: -_animation.value * segmentWidth,
                      top: 0,
                      bottom: 0,
                      child: ExcludeSemantics(
                        child: Row(
                          children: List.generate(
                            (constraints.maxWidth / segmentWidth).ceil() + 2,
                            (_) => SizedBox(
                              width: segmentWidth,
                              child: Row(
                                children: [
                                  Text(_message, style: textStyle, maxLines: 1),
                                  const SizedBox(width: 14),
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: _yellow,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClaimSummary {
  const _ClaimSummary(this.text, {this.code});
  final String text;
  final String? code;
}

class _ClaimSummaryCard extends StatelessWidget {
  const _ClaimSummaryCard({
    required this.donor,
    required this.summary,
    this.pickupCode,
    required this.onTap,
  });
  final bool donor;
  final String summary;
  final String? pickupCode;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: donor ? _yellow : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: donor ? _yellow : const Color(0xffe4d8b6),
        width: 1.5,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: donor ? _green : _yellow,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: donor
                  ? SvgPicture.asset('assets/home/key.svg')
                  : SvgPicture.asset(
                      'assets/home/ticket.svg',
                      width: 20,
                      height: 20,
                      colorFilter: const ColorFilter.mode(
                        _green,
                        BlendMode.srcIn,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donor ? summary : 'Klaim aktifmu',
                    style: const TextStyle(
                      fontFamily: 'DonationFredoka',
                      fontSize: 16,
                      color: _green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    donor
                        ? 'Setujui dengan kode ambil dari penerima.'
                        : summary,
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 11,
                      height: 1.4,
                      color: Color(0xff4a5d4f),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (donor)
              FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: const Color(0xfff3e8cc),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                child: const Text('Tinjau'),
              )
            else if (pickupCode?.isNotEmpty == true)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  pickupCode!,
                  style: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    color: _yellow,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              )
            else
              const Icon(Icons.chevron_right, color: _green),
          ],
        ),
      ),
    ),
  );
}

class _AdminStats extends StatefulWidget {
  const _AdminStats({
    required this.session,
    required this.impact,
    required this.request,
  });
  final AuthSession session;
  final AsyncSnapshot<PratinjauLaporan?> impact;
  final Future<PratinjauLaporan?> request;
  @override
  State<_AdminStats> createState() => _AdminStatsState();
}

class _AdminStatsState extends State<_AdminStats> {
  late Future<int?> venueCount = _loadVenueCount();

  // Pull-to-refresh dan pergantian sesi juga memperbarui jumlah venue.
  @override
  void didUpdateWidget(covariant _AdminStats oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.request != widget.request) venueCount = _loadVenueCount();
  }

  // Ringkasan dampak dan jumlah Venue tetap memakai endpoint masing-masing.
  Future<int?> _loadVenueCount() async {
    try {
      final response = await widget.session.send('GET', ApiConfig.venue.path);
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is List) return data.length;
      if (data is Map && data['count'] is int) return data['count'] as int;
    } catch (_) {
      // Tampilkan placeholder jika jumlah venue tidak dapat dipastikan.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final data =
        widget.impact.connectionState == ConnectionState.done &&
            !widget.impact.hasError
        ? widget.impact.data
        : null;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              value: data == null ? '—' : angkaLaporan(data.totalPorsi),
              label: 'porsi',
              color: _green,
              valueColor: _yellow,
              labelColor: Color(0xfff3e8cc),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatCard(
              value: data == null ? '—' : angkaLaporan(data.jumlahDonor),
              label: 'donor berdonasi',
              color: _yellow,
              valueColor: _green,
              labelColor: _green,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FutureBuilder<int?>(
              future: venueCount,
              builder: (_, snapshot) => _StatCard(
                value: snapshot.data?.toString() ?? '—',
                label: 'venue',
                color: Colors.white,
                valueColor: _green,
                labelColor: const Color(0xff4a5d4f),
                outlined: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
