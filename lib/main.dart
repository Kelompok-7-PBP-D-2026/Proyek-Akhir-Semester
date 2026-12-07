import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'auth/auth_session.dart';
import 'screens/donasi/donasi_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/landing_screen.dart';
import 'screens/klaim/klaim_screen.dart';
import 'screens/laporan/laporan_screen.dart';
import 'screens/profil/donor_list_screen.dart';
import 'screens/profil/profil_screen.dart';
import 'screens/venue/venue_screen.dart';

void main() => runApp(const MbgMobileApp());

class MbgMobileApp extends StatelessWidget {
  const MbgMobileApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MBG Mobile',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      useMaterial3: true,
    ),
    home: const MainNavigation(),
  );
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key, this.session});
  final AuthSession? session;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late final AuthSession session = widget.session ?? sharedSession;
  int index = 0;
  bool restoring = false;

  @override
  void initState() {
    super.initState();
    if (session.user == null) {
      restoring = true;
      session.restore().catchError((Object _) {}).whenComplete(() {
        if (mounted) setState(() => restoring = false);
      });
    }
  }

  void openTab(int value) => setState(() => index = value);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) {
      if (restoring) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (session.user == null) {
        index = 0;
        return LandingScreen(session: session);
      }
      final role = session.user?['role'];
      if (role != 'donor' && role != 'penerima' && role != 'admin') {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Peran akun belum tersedia. Hubungi tim aplikasi.',
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProfilScreen(session: session),
                      ),
                    ),
                    child: const Text('Buka profil atau keluar'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      final donor = session.user?['role'] == 'donor';
      final admin = role == 'admin';
      final pages = admin
          ? <Widget>[
              AdminHomeScreen(session: session, onNavigate: openTab),
              const VenueScreen(),
              const LaporanScreen(),
              DonorListScreen(session: session),
              ProfilScreen(session: session),
            ]
          : <Widget>[
              HomeScreen(session: session, onNavigate: openTab),
              DonasiScreen(session: session),
              const KlaimScreen(),
              const VenueScreen(),
              ProfilScreen(session: session),
            ];
      final labels = admin
          ? ['Beranda', 'Venue', 'Laporan', 'Donor', 'Profil']
          : [
              'Beranda',
              donor ? 'Donasi' : 'Makanan',
              donor ? 'Klaim masuk' : 'Klaim',
              'Venue',
              'Profil',
            ];
      final icons = admin
          ? ['home', 'pin', 'chart', 'users', 'user']
          : ['home', 'food', donor ? 'inbox' : 'ticket', 'pin', 'user'];
      return Scaffold(
        body: pages[index],
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(
              top: BorderSide(color: Color(0xffe4d8b6), width: 1.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Row(
                children: List.generate(
                  labels.length,
                  (i) => Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == i,
                      label: labels[i],
                      child: InkWell(
                        onTap: () => openTab(i),
                        borderRadius: BorderRadius.circular(18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 54,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == i
                                    ? const Color(0xff19532b)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: SvgPicture.asset(
                                'assets/home/${icons[i]}.svg',
                                width: 22,
                                height: 22,
                                colorFilter: ColorFilter.mode(
                                  index == i
                                      ? const Color(0xffffca26)
                                      : const Color(0xff4a5d4f),
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                labels[i],
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: index == i
                                      ? const Color(0xff19532b)
                                      : const Color(0xff4a5d4f),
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
            ),
          ),
        ),
      );
    },
  );
}
