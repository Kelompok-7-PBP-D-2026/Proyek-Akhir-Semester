import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'profil_edit_screen.dart';
import 'donor_list_screen.dart';
import 'register_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, this.session});
  final AuthSession? session;
  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late final AuthSession session = widget.session ?? sharedSession;
  final username = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool obscure = true;
  static const green = Color(0xff19532b);
  static const cream = Color(0xfffbf6e8);
  static const yellow = Color(0xffffca26);
  static const orange = Color(0xfff86015);
  static const border = Color(0xffe5d3a9);
  String? error;
  @override
  void initState() {
    super.initState();
    if (session.user == null) run(session.restore);
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, {bool login = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      error = login && e is AuthException && e.status == 401
          ? 'Username atau password salah.'
          : 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    }
    if (mounted) setState(() => busy = false);
  }

  TextStyle style({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = green,
    String font = 'DonationPoppins',
  }) => TextStyle(
    fontFamily: font,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  Widget input(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool secret = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: style(size: 12, weight: FontWeight.w700)),
      const SizedBox(height: 6),
      TextField(
        key: Key(secret ? 'password' : 'username'),
        controller: controller,
        onChanged: (_) {
          if (error != null) setState(() => error = null);
        },
        obscureText: secret && obscure,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(icon, size: 19),
          suffixIcon: secret
              ? IconButton(
                  tooltip: obscure
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border, width: 1.5),
          ),
        ),
      ),
    ],
  );

  Widget status() => Column(
    children: [
      if (busy) const CircularProgressIndicator(),
      if (error != null) Text(error!, style: style(color: Colors.red)),
    ],
  );

  Widget login() => Container(
    color: green,
    child: ListView(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            MediaQuery.sizeOf(context).height < 700 ? 16 : 36,
            24,
            MediaQuery.sizeOf(context).height < 700 ? 16 : 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset('assets/donasi/logo.png', width: 38, height: 38),
                  const SizedBox(width: 12),
                  Text(
                    'MBG',
                    style: style(
                      size: 21,
                      weight: FontWeight.w600,
                      color: cream,
                      font: 'DonationFredoka',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              RichText(
                text: TextSpan(
                  style: style(
                    size: 32,
                    weight: FontWeight.w900,
                    color: cream,
                  ).copyWith(height: 1.08),
                  children: const [
                    TextSpan(text: 'SELAMATKAN\n'),
                    TextSpan(
                      text: 'MAKANAN',
                      style: TextStyle(color: yellow),
                    ),
                    TextSpan(text: ' DARI\nSISA ACARA'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk untuk berbagi atau mencari makanan berlebih di sekitar kampus.',
                style: style(color: cream),
              ),
            ],
          ),
        ),
        Container(
          constraints: BoxConstraints(
            minHeight: MediaQuery.sizeOf(context).height * .62,
          ),
          decoration: const BoxDecoration(
            color: cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masuk ke akunmu',
                style: style(
                  size: 21,
                  weight: FontWeight.w600,
                  font: 'DonationFredoka',
                ),
              ),
              const SizedBox(height: 18),
              input('Username', username, Icons.person_outline),
              const SizedBox(height: 18),
              input('Password', password, Icons.lock_outline, secret: true),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await session.login(username.text, password.text);
                          if (mounted) password.clear();
                        }, login: true),
                  child: Text(
                    'Masuk',
                    style: style(color: Colors.white, weight: FontWeight.w700),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Belum punya akun?',
                    style: style(color: const Color(0xff4d6254)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegisterScreen(session: session),
                      ),
                    ),
                    child: Text(
                      'Daftar Akun',
                      style: style(color: orange, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              status(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget profile(Map user) {
    final p = user['profile'] is Map
        ? Map.from(user['profile'] as Map)
        : <dynamic, dynamic>{};
    final name = (p['nama_lengkap'] ?? p['nama_unit'] ?? user['username'] ?? '')
        .toString();
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();
    const labels = {
      'jenis': 'Jenis donor',
      'email': 'Email',
      'kontak': 'Kontak',
      'lokasi': 'Lokasi utama',
      'bio': 'Bio',
      'nama_unit': 'Nama unit',
      'nama_lengkap': 'Nama lengkap',
      'nim': 'NIM',
      'fakultas': 'Fakultas',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Profil',
              style: style(
                size: 21,
                weight: FontWeight.w600,
                font: 'DonationFredoka',
              ),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: busy ? null : () => run(session.logout),
              icon: const Icon(Icons.logout, color: Colors.red),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (p['is_verified'] == true ||
            p['is_verified_by_admin'] == true ||
            p['terverifikasi'] == true) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xff98c300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              user['role'] == 'donor'
                  ? 'Akunmu sudah diverifikasi admin. Kamu bisa memposting donasi.'
                  : 'Akunmu sudah diverifikasi admin.',
              style: style(size: 12, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 41,
                backgroundColor: green,
                child: CircleAvatar(
                  radius: 39,
                  backgroundColor: yellow,
                  child: Text(
                    initials,
                    style: style(
                      size: 30,
                      weight: FontWeight.w700,
                      font: 'DonationFredoka',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                textAlign: TextAlign.center,
                style: style(
                  size: 21,
                  weight: FontWeight.w600,
                  font: 'DonationFredoka',
                ),
              ),
              const SizedBox(height: 8),
              Chip(
                backgroundColor: green,
                label: Text(
                  (user['role'] ?? '-').toString(),
                  style: style(
                    size: 12,
                    color: yellow,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              if (p['nama_unit'] != null && p['nama_lengkap'] != null)
                Text(p['nama_unit'].toString(), style: style()),
              if (user['profile'] is Map)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: green,
                      side: const BorderSide(color: green, width: 1.5),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfilEditScreen(session: session),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(
                      'Edit Profil',
                      style: style(weight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Informasi kontak',
                style: style(
                  size: 16,
                  weight: FontWeight.w600,
                  font: 'DonationFredoka',
                ),
              ),
              const SizedBox(height: 12),
              if (user['email'] != null && user['email'].toString().isNotEmpty)
                info('Email', user['email'].toString()),
              for (final entry in p.entries)
                if (entry.value != null &&
                    entry.value.toString().isNotEmpty &&
                    entry.value is! bool)
                  info(
                    labels[entry.key] ??
                        entry.key.toString().replaceAll('_', ' '),
                    entry.value.toString(),
                  ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DonorListScreen(session: session),
            ),
          ),
          child: const Text('Daftar Donor'),
        ),
        status(),
      ],
    );
  }

  Widget info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: style(
              size: 11,
              weight: FontWeight.w700,
              color: const Color(0xff4d6254),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: style(size: 13, color: const Color(0xff102f1c)),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(splashFactory: InkRipple.splashFactory),
    child: Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: session,
          builder: (context, _) =>
              session.user == null ? login() : profile(session.user!),
        ),
      ),
    ),
  );
}
