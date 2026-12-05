import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.session});
  final AuthSession session;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final controllers = {
    for (final k in [
      'username',
      'email',
      'password1',
      'password2',
      'nama_unit',
      'kontak',
      'deskripsi',
      'nama_lengkap',
      'nim',
    ])
      k: TextEditingController(),
  };
  String role = 'donor';
  String jenis = 'panitia_acara';
  String fakultas = 'fasilkom';
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.csrf();
      final fields = [
        'username',
        'email',
        'password1',
        'password2',
        'kontak',
        if (role == 'donor') ...[
          'nama_unit',
          'deskripsi',
        ] else ...[
          'nama_lengkap',
          'nim',
        ],
      ];
      await widget.session.send(
        'POST',
        '/api/auth/register/',
        body: {
          'role': role,
          for (final field in fields) field: controllers[field]!.text,
          if (role == 'donor') 'jenis': jenis else 'fakultas': fakultas,
        },
      );
      await widget.session.csrf();
      await widget.session.refresh();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => error = e is AuthException ? e.body : e.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget input(String key, String label, {bool secret = false}) => TextField(
    key: Key('register_$key'),
    controller: controllers[key],
    obscureText: secret,
    decoration: InputDecoration(labelText: label),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Akun')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        DropdownButton<String>(
          value: role,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'donor', child: Text('Donor')),
            DropdownMenuItem(value: 'penerima', child: Text('Penerima')),
          ],
          onChanged: (v) => setState(() => role = v!),
        ),
        input('username', 'Username'),
        input('email', 'Email'),
        input('password1', 'Password', secret: true),
        input('password2', 'Konfirmasi password', secret: true),
        if (role == 'donor') ...[
          input('nama_unit', 'Nama unit'),
          DropdownButton<String>(
            value: jenis,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: 'panitia_acara',
                child: Text('Panitia Acara'),
              ),
              DropdownMenuItem(
                value: 'himpunan',
                child: Text('Himpunan / UKM'),
              ),
              DropdownMenuItem(value: 'kantin', child: Text('Kantin Kampus')),
              DropdownMenuItem(
                value: 'katering',
                child: Text('Mitra Katering'),
              ),
            ],
            onChanged: (v) => setState(() => jenis = v!),
          ),
          input('deskripsi', 'Deskripsi'),
        ] else ...[
          input('nama_lengkap', 'Nama lengkap'),
          input('nim', 'NIM'),
          DropdownButton<String>(
            value: fakultas,
            isExpanded: true,
            items: [
              for (final f in [
                'fasilkom',
                'ft',
                'fmipa',
                'feb',
                'fh',
                'fk',
                'fik',
                'fisip',
                'fpsi',
                'fib',
                'ff',
                'vokasi',
              ])
                DropdownMenuItem(value: f, child: Text(f.toUpperCase())),
            ],
            onChanged: (v) => setState(() => fakultas = v!),
          ),
        ],
        input('kontak', 'Kontak'),
        if (error != null) Text(error!),
        FilledButton(
          onPressed: busy ? null : submit,
          child: const Text('Buat Akun'),
        ),
      ],
    ),
  );
}
