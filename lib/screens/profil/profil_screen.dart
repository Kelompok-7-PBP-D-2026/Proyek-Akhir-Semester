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

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil Pengguna')),
    body: AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final user = session.user;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (user == null) ...[
              TextField(
                key: const Key('username'),
                controller: username,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              TextField(
                key: const Key('password'),
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => run(() async {
                        await session.login(username.text, password.text);
                        if (mounted) password.clear();
                      }),
                child: const Text('Masuk'),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RegisterScreen(session: session),
                  ),
                ),
                child: const Text('Daftar Akun'),
              ),
            ] else ...[
              Text(
                user['username']?.toString() ?? '',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text('Peran: ${user['role'] ?? '-'}'),
              if (user['profile'] is Map)
                for (final entry in (user['profile'] as Map).entries)
                  ListTile(
                    title: Text(entry.key.toString()),
                    subtitle: Text(entry.value?.toString() ?? '-'),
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
              if (user['profile'] is Map)
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfilEditScreen(session: session),
                    ),
                  ),
                  child: const Text('Edit Profil'),
                ),
              FilledButton(
                onPressed: busy ? null : () => run(session.logout),
                child: const Text('Keluar'),
              ),
            ],
            if (busy) const Center(child: CircularProgressIndicator()),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        );
      },
    ),
  );
}
