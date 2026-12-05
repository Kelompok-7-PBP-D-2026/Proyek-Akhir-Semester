import 'dart:convert';

import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';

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
        setState(() {
          error = e is AuthException ? e.body : e.toString();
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit Profil')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        for (final field in fields)
          TextField(
            key: Key('edit_$field'),
            controller: controllers[field],
            decoration: InputDecoration(labelText: field),
          ),
        if (error != null) Text(error!),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}
