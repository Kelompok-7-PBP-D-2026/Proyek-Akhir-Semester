// LANDING DAN PENGHUBUNG LOGIN/DAFTAR
// File bersama untuk pengunjung yang belum login. Desain landing berada di sini;
// form autentikasi tetap memakai RegisterScreen/ProfilScreen milik modul teman.
// _AuthFlow mendengarkan sesi dan kembali ke halaman akar setelah login berhasil.

import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import '../profil/profil_screen.dart';
import '../profil/register_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key, required this.session});
  final AuthSession session;

  // Landing hanya membuka alur autentikasi yang dikelola modul Profil.
  void _openAuth(BuildContext context, {required bool register}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AuthFlow(session: session, register: register),
      ),
    );
  }

  @override
  // Batas lebar menjaga tampilan ponsel di layar besar. Scroll mengakomodasi
  // layar pendek; Stack menumpuk dekorasi di belakang tombol dan teks.
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff19532b),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Kedua ilustrasi mengecil bersama di layar sempit agar gambar
              // donor tidak menutupi wajah karakter kiri setelah digeser.
              final illustrationScale = (constraints.maxWidth / 390).clamp(
                0.0,
                1.0,
              );
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Stack(
                      children: [
                        Positioned(
                          // PNG memiliki ruang transparan di kiri sekitar 83 px
                          // pada ukuran ini. Offset ini menjaga karakter di dalam
                          // layar tanpa memotong wajah atau tangan kirinya.
                          left: -80 * illustrationScale,
                          bottom: -80 * illustrationScale,
                          // Dekorasi tidak menerima sentuhan supaya gambar tidak menutupi area tombol.
                          child: IgnorePointer(
                            child: Image.asset(
                              'assets/landing/sun.png',
                              width: 390 * illustrationScale,
                              height: 390 * illustrationScale,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -175 * illustrationScale,
                          bottom: -110 * illustrationScale,
                          child: IgnorePointer(
                            child: Image.asset(
                              'assets/landing/donor.png',
                              width: 500 * illustrationScale,
                              height: 500 * illustrationScale,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                      color: Color(0xfff3e8cc),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              const Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: 'SELAMATKAN '),
                                    TextSpan(
                                      text: 'MAKANAN',
                                      style: TextStyle(
                                        color: Color(0xffffca26),
                                      ),
                                    ),
                                    TextSpan(text: ' DARI SISA ACARA'),
                                  ],
                                ),
                                style: TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontSize: 34,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xfff3e8cc),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Masuk untuk berbagi atau mencari makanan berlebih di sekitar kampus.',
                                style: TextStyle(
                                  fontFamily: 'DonationPoppins',
                                  fontSize: 15,
                                  height: 1.5,
                                  color: Color(0xfff3e8cc),
                                ),
                              ),
                              const SizedBox(height: 28),
                              // Kedua tombol hanya berbeda flag register: true membuka daftar, false login.
                              // Sesi diteruskan ke modul teman supaya hasil login terdeteksi navigasi utama.
                              FilledButton(
                                onPressed: () =>
                                    _openAuth(context, register: true),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xfff86015),
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Daftar',
                                  style: TextStyle(
                                    fontFamily: 'DonationPoppins',
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: () =>
                                    _openAuth(context, register: false),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xfffbf6e8),
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Masuk',
                                  style: TextStyle(
                                    fontFamily: 'DonationPoppins',
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xff0f2e19),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 290),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

// Pembungkus navigasi login/daftar; menghubungkan hasil sesi ke navbar bersama.
class _AuthFlow extends StatefulWidget {
  const _AuthFlow({required this.session, required this.register});
  final AuthSession session;
  final bool register;
  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  @override
  // Mulai mendengarkan hasil autentikasi saat alur login/daftar dibuka.
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
  }

  // Sesudah user tersedia, jadwalkan popUntil setelah frame selesai agar tidak
  // mengubah Navigator saat widget masih sedang dibangun. MainNavigation membaca
  // sesi yang sama dan menampilkan beranda role tersebut.
  void _sessionChanged() {
    if (widget.session.user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  // Lepaskan listener saat alur autentikasi ditutup, termasuk ketika user Batal.
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  // Pilih halaman autentikasi teman; file ini tidak memvalidasi password sendiri.
  Widget build(BuildContext context) => widget.register
      ? RegisterScreen(session: widget.session)
      : ProfilScreen(session: widget.session);
}
