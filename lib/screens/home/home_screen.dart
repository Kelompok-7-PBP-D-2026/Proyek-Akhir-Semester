import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import '../../config/api_config.dart';
import '../donasi/donation.dart';
import '../donasi/donation_service.dart';
import '../laporan/laporan_screen.dart';

const _green = Color(0xff19532b);
const _cream = Color(0xfffbf6e8);
const _yellow = Color(0xffffca26);
const _orange = Color(0xfff86015);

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

  @override
  void initState() {
    super.initState();
    _load();
    widget.session.addListener(_sessionChanged);
  }

  void _load() => donations = service.fetchDonations(
    mine: widget.session.user?['role'] == 'donor',
  );

  void _sessionChanged() {
    if (mounted) setState(_load);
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
                  await donations;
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
                            InkWell(
                              onTap: () => widget.onNavigate(4),
                              borderRadius: BorderRadius.circular(30),
                              child: CircleAvatar(
                                backgroundColor: _yellow,
                                foregroundColor: _green,
                                child: Text(
                                  displayName?.isNotEmpty == true
                                      ? displayName![0].toUpperCase()
                                      : '?',
                                ),
                              ),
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
                                  color: _green,
                                ),
                              ),
                            ),
                            if (donor || user?['role'] == 'penerima')
                              Chip(
                                label: Text(donor ? 'Donor' : 'Penerima'),
                                backgroundColor: _green,
                                labelStyle: const TextStyle(
                                  color: _yellow,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _Hero(
                          donor: donor,
                          loggedIn: user != null,
                          onTap: () => widget.onNavigate(user == null ? 4 : 1),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                donor ? 'DONASI AKTIF' : 'MAKANAN TERSEDIA',
                                style: const TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                  color: _green,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => widget.onNavigate(1),
                              child: const Text(
                                'Lihat semua',
                                style: TextStyle(color: _orange),
                              ),
                            ),
                          ],
                        ),
                        FutureBuilder<DonationPage>(
                          future: donations,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState !=
                                ConnectionState.done) {
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            if (snapshot.hasError) {
                              return TextButton(
                                onPressed: () => setState(_load),
                                child: const Text(
                                  'Donasi belum dapat dimuat. Coba lagi',
                                ),
                              );
                            }
                            final items = snapshot.data!.items
                                .where(
                                  (item) =>
                                      item.portionCount > 0 &&
                                      item.pickupEndsAt.isAfter(DateTime.now()),
                                )
                                .take(4)
                                .toList();
                            if (items.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Text('Belum ada donasi aktif.'),
                              );
                            }
                            return SizedBox(
                              height: 155,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) => _FoodCard(
                                  donation: items[i],
                                  onTap: () => widget.onNavigate(1),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                      ],
                    ),
                  ),
                  Container(
                    color: _green,
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                      horizontal: 20,
                    ),
                    child: const Text(
                      'MAKANAN BERLEBIH  •  BERBAGI BERSAMA',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontFamily: 'DonationPoppins',
                        color: _yellow,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _HowItWorks(donor: donor),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DAMPAK KITA BERSAMA',
                                style: TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: _green,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Setiap donasi membantu mengurangi makanan terbuang dan mendukung teman-teman di kampus.',
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const LaporanScreen(),
                                  ),
                                ),
                                child: const Text('Lihat laporan dampak'),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          'assets/home/heart.png',
                          width: 104,
                          height: 104,
                        ),
                      ],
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: 270),
    decoration: BoxDecoration(
      color: _green,
      borderRadius: BorderRadius.circular(28),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            bottom: -5,
            child: Image.asset(
              donor ? 'assets/home/donor.png' : 'assets/home/penerima.png',
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 108, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  donor ? 'UNTUK DONOR' : 'UNTUK PENERIMA',
                  style: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    color: _yellow,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  donor
                      ? 'BAGIKAN MAKANAN SURPLUS ACARAMU'
                      : 'CARI MAKANAN GRATIS DI SEKITARMU',
                  style: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    fontWeight: FontWeight.w900,
                    color: _yellow,
                    height: 1.05,
                    fontSize: 26,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  donor
                      ? 'Bagikan makanan surplus agar bisa dimanfaatkan penerima.'
                      : 'Temukan makanan yang tersedia di lingkungan kampus.',
                  style: const TextStyle(
                    color: _cream,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: const Color(0xff0f2e19),
                  ),
                  child: Text(
                    !loggedIn
                        ? 'Masuk atau daftar'
                        : donor
                        ? 'Lihat donasi'
                        : 'Cari makanan',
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

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.donation, required this.onTap});
  final Donation donation;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 230,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffe4d8b6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: _yellow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: donation.photoUrl == null
                      ? const Icon(Icons.restaurant, color: _green)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            Uri.parse(ApiConfig.activeUrl)
                                .resolve(donation.photoUrl!)
                                .toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.restaurant, color: _green),
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    donation.name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'DonationFredoka',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _green,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${donation.portionCount} porsi · ${donation.location}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lihat donasi →',
            style: TextStyle(
              color: _orange,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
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
            ('1. TITIPKAN MAKANAN', 'Isi data makanan dan lokasi pengambilan.'),
            ('2. TERIMA KLAIM', 'Penerima mengirimkan klaim makanan.'),
            ('3. PERIKSA KODE', 'Cocokkan kode saat pengambilan.'),
            ('4. SELESAI', 'Tandai klaim yang sudah diselesaikan.'),
          ]
        : [
            ('1. CARI MAKANAN', 'Lihat donasi yang tersedia.'),
            ('2. PESAN PORSI', 'Pilih porsi dan kirim klaim.'),
            ('3. DAPAT KODE', 'Lihat kode pengambilan setelah disetujui.'),
            ('4. AMBIL MAKANAN', 'Tunjukkan kode kepada donor.'),
          ];
    return Container(
      color: _green,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text(
            'CARA KERJA',
            style: TextStyle(
              color: _yellow,
              fontFamily: 'DonationPoppins',
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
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
                                  color: _green,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                steps[row * 2 + col].$2,
                                style: const TextStyle(fontSize: 11),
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
