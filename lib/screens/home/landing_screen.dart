import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import '../profil/profil_screen.dart';
import '../profil/register_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key, required this.session});
  final AuthSession session;

  void _openAuth(BuildContext context, {required bool register}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AuthFlow(session: session, register: register),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff19532b),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Stack(
                    children: [
                      Positioned(
                        left: -200,
                        bottom: -105,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/landing/sun.png',
                            width: 450,
                            height: 450,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -175,
                        bottom: -110,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/landing/donor.png',
                            width: 500,
                            height: 500,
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
                                    style: TextStyle(color: Color(0xffffca26)),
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
            ),
          ),
        ),
      ),
    ),
  );
}

class _AuthFlow extends StatefulWidget {
  const _AuthFlow({required this.session, required this.register});
  final AuthSession session;
  final bool register;
  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (widget.session.user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.register
      ? RegisterScreen(session: widget.session)
      : ProfilScreen(session: widget.session);
}
