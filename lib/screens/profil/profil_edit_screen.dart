import 'dart:convert';

import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'form_errors.dart';

class ProfilEditScreen extends StatefulWidget {
  const ProfilEditScreen({super.key, required this.session});
  final AuthSession session;
  @override
  State<ProfilEditScreen> createState() => _ProfilEditScreenState();
}

class _ProfilEditScreenState extends State<ProfilEditScreen> {
  final controllers = <String, TextEditingController>{};
  bool busy = false;
  String? error;
  Map<String, String> fieldErrors = {};
  late final bool donor = widget.session.user!['role'] == 'donor';
  late final List<String> fields = donor
      ? [
          'nama_unit',
          'jenis',
          'kontak',
          'deskripsi',
          'alamat',
          'latitude',
          'longitude',
        ]
      : ['nama_lengkap', 'fakultas', 'kontak'];
  @override
  void initState() {
    super.initState();
    final profile = widget.session.user!['profile'] as Map;
    for (final field in fields) {
      controllers[field] = TextEditingController(
        text: profile[field]?.toString() ?? '',
      );
    }
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
      fieldErrors.clear();
    });
    try {
      await widget.session.csrf();
      final response = await widget.session.send(
        'PATCH',
        '/api/auth/me/',
        body: {for (final field in fields) field: controllers[field]!.text},
      );
      widget.session.user =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      await widget.session.refresh();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        final result = ProfileFormErrors.fromException(e, fields.toSet());
        setState(() {
          error = result.general;
          fieldErrors = result.fields;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  static const green = Color(0xff19532b);
  static const cream = Color(0xfffbf6e8);
  static const line = Color(0xffe4d8b6);
  static const orange = Color(0xfff86015);
  static const labels = {
    'nama_unit': 'Nama unit',
    'jenis': 'Jenis donor',
    'kontak': 'Kontak',
    'deskripsi': 'Deskripsi',
    'alamat': 'Alamat',
    'latitude': 'Latitude',
    'longitude': 'Longitude',
    'nama_lengkap': 'Nama lengkap',
    'fakultas': 'Fakultas',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(
      backgroundColor: cream,
      foregroundColor: green,
      title: const Text(
        'Edit profil',
        style: TextStyle(
          fontFamily: 'DonationPoppins',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          const Text(
            'PROFIL',
            style: TextStyle(
              color: orange,
              fontFamily: 'DonationPoppins',
              fontWeight: FontWeight.bold,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'EDIT PROFIL',
            style: TextStyle(
              color: green,
              fontFamily: 'DonationFredoka',
              fontWeight: FontWeight.bold,
              fontSize: 23,
            ),
          ),
          const Text(
            'Perubahan langsung tampil di profil.',
            style: TextStyle(
              color: Color(0xff526558),
              fontFamily: 'DonationPoppins',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final field in fields) ...[
                  Text(
                    labels[field]!,
                    style: const TextStyle(
                      color: green,
                      fontFamily: 'DonationPoppins',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: Key('edit_$field'),
                    controller: controllers[field],
                    onChanged: (_) => setState(() => fieldErrors.remove(field)),
                    maxLines: field == 'deskripsi' || field == 'alamat' ? 3 : 1,
                    keyboardType: field == 'latitude' || field == 'longitude'
                        ? const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          )
                        : TextInputType.text,
                    style: const TextStyle(
                      color: Color(0xff153421),
                      fontFamily: 'DonationPoppins',
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      errorText: fieldErrors[field],
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 15,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(color: line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(color: line, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(color: green, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
                if (error != null)
                  Text(error!, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  side: const BorderSide(color: green, width: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                ),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : save,
                  style: FilledButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: const Color(0xff102d19),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: Text(busy ? 'Menyimpan...' : 'Simpan perubahan'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
