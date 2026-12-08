import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'form_errors.dart';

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
  Map<String, String> fieldErrors = {};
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
      fieldErrors.clear();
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
        final result = ProfileFormErrors.fromException(e, {
          ...controllers.keys,
          'jenis',
          'fakultas',
        });
        setState(() {
          error = result.general;
          fieldErrors = result.fields;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static const green = Color(0xff19562f);
  static const border = Color(0xffe6d3ab);

  Widget input(
    String key,
    String label, {
    bool secret = false,
    IconData? icon,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          key: Key('register_$key'),
          controller: controllers[key],
          onChanged: (_) => setState(() => fieldErrors.remove(key)),
          obscureText: secret,
          maxLines: lines,
          style: const TextStyle(fontSize: 12, color: Color(0xff183c29)),
          decoration: InputDecoration(
            errorText: fieldErrors[key],
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 17, color: const Color(0xff50685a)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 13,
            ),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: border, width: 1.4),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: green),
            ),
          ),
        ),
      ],
    ),
  );

  Widget dropdown(
    String label,
    String value,
    List<DropdownMenuItem<String>> items,
    ValueChanged<String?> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: 1.4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: items,
              onChanged: change,
              style: const TextStyle(
                fontFamily: 'DonationPoppins',
                fontSize: 12,
                color: Color(0xff183c29),
              ),
            ),
          ),
        ),
        if (fieldErrors[label == 'Jenis donor' ? 'jenis' : 'fakultas'] != null)
          Text(
            fieldErrors[label == 'Jenis donor' ? 'jenis' : 'fakultas']!,
            style: const TextStyle(color: Colors.red),
          ),
      ],
    ),
  );

  Widget roleCard(String value, String title, String description) {
    final selected = role == value;
    return Expanded(
      child: InkWell(
        splashFactory: InkRipple.splashFactory,
        onTap: () => setState(() {
          role = value;
          fieldErrors.clear();
          error = null;
        }),
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? green : border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selected) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '● Dipilih',
                    style: TextStyle(
                      color: Color(0xffffca2c),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                title,
                style: const TextStyle(
                  color: green,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: Color(0xff52665a),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfffbf6e8),
    appBar: AppBar(
      backgroundColor: const Color(0xfffbf6e8),
      elevation: 0,
      titleSpacing: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: OutlinedButton(
          onPressed: () => Navigator.maybePop(context),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: const CircleBorder(),
            side: const BorderSide(color: border),
            backgroundColor: Colors.white,
          ),
          child: const Icon(Icons.chevron_left, color: green, size: 22),
        ),
      ),
      title: const Text(
        'Daftar akun',
        style: TextStyle(
          fontFamily: 'DonationPoppins',
          color: green,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'DonationPoppins'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LANGKAH 2 DARI 2',
              style: TextStyle(
                color: Color(0xffff5d15),
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: .7,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'LENGKAPI PROFILMU',
              style: TextStyle(
                color: green,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Data ini dipakai admin untuk verifikasi akun dan tampil di daftar donor.',
              style: TextStyle(color: Color(0xff52665a), fontSize: 11),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                roleCard(
                  'donor',
                  'Aku Donor',
                  'Punya makanan surplus dari acara, kantin, atau katering.',
                ),
                const SizedBox(width: 8),
                roleCard(
                  'penerima',
                  'Aku Penerima',
                  'Mahasiswa atau komunitas yang mencari makanan gratis.',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role == 'donor' ? 'Data donor' : 'Data penerima',
                    style: const TextStyle(
                      color: green,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (role == 'donor') ...[
                    input('nama_unit', 'Nama organisasi'),
                    dropdown(
                      'Jenis donor',
                      jenis,
                      const [
                        DropdownMenuItem(
                          value: 'panitia_acara',
                          child: Text('Panitia Acara'),
                        ),
                        DropdownMenuItem(
                          value: 'himpunan',
                          child: Text('Himpunan / UKM'),
                        ),
                        DropdownMenuItem(
                          value: 'kantin',
                          child: Text('Kantin Kampus'),
                        ),
                        DropdownMenuItem(
                          value: 'katering',
                          child: Text('Mitra Katering'),
                        ),
                      ],
                      (v) => setState(() {
                        jenis = v!;
                        fieldErrors.remove('jenis');
                      }),
                    ),
                  ] else ...[
                    input('nama_lengkap', 'Nama lengkap'),
                    input('nim', 'NIM'),
                    dropdown(
                      'Fakultas',
                      fakultas,
                      [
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
                          DropdownMenuItem(
                            value: f,
                            child: Text(f.toUpperCase()),
                          ),
                      ],
                      (v) => setState(() {
                        fakultas = v!;
                        fieldErrors.remove('fakultas');
                      }),
                    ),
                  ],
                  input('email', 'Email', icon: Icons.mail_outline),
                  input('kontak', 'Nomor HP', icon: Icons.phone_outlined),
                  if (role == 'donor') ...[
                    input('deskripsi', 'Bio', lines: 3),
                    const Text(
                      'Opsional',
                      style: TextStyle(fontSize: 9, color: Color(0xff52665a)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  input('username', 'Username'),
                  input('password1', 'Password', secret: true),
                  input('password2', 'Konfirmasi password', secret: true),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (role == 'donor')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xffffca2c),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Akun donor perlu disetujui admin sebelum bisa memposting donasi.',
                  style: TextStyle(
                    color: Color(0xff173b27),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xffff5d15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      role == 'donor'
                          ? 'Daftar sebagai donor'
                          : 'Daftar sebagai penerima',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text('Buat Akun', style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.maybePop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: const BorderSide(color: green, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Kembali',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
    ),
  );
}
