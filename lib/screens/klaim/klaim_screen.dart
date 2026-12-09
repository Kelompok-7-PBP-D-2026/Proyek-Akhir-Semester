/// Tab Klaim: donor melihat Klaim Masuk, penerima melihat Klaim Saya.
library;

import 'package:flutter/material.dart';

import 'claim_service.dart';
import 'klaim_masuk_screen.dart';
import 'klaim_saya_screen.dart';
import 'klaim_ui.dart';

class KlaimScreen extends StatefulWidget {
  const KlaimScreen({super.key, this.service, this.onFindFood});

  /// Untuk pengujian; bawaannya memakai [claimService] bersama.
  final ClaimService? service;

  /// Pindah ke tab Makanan (tombol "Cari Makanan" di Klaim Saya).
  final VoidCallback? onFindFood;

  @override
  State<KlaimScreen> createState() => _KlaimScreenState();
}

class _KlaimScreenState extends State<KlaimScreen> {
  late final ClaimService _service = widget.service ?? claimService;
  late Future<String?> _role;

  @override
  void initState() {
    super.initState();
    _role = _service.fetchRole();
  }

  void _retry() {
    setState(() {
      _role = _service.fetchRole();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _role,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: KlaimColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          final needsLogin = error is ClaimApiException && error.isAuthProblem;
          return _Notice(
            icon: needsLogin ? Icons.lock_outline : Icons.cloud_off_outlined,
            message: needsLogin
                ? 'Masuk dulu untuk melihat klaim.'
                : 'Klaim belum dapat dimuat.',
            detail: needsLogin ? null : '$error',
            onRetry: _retry,
          );
        }
        switch (snapshot.data) {
          case 'donor':
            return KlaimMasukScreen(service: widget.service);
          case 'penerima':
            return KlaimSayaScreen(
              service: widget.service,
              onFindFood: widget.onFindFood,
            );
          default:
            return _Notice(
              icon: Icons.person_outline,
              message: 'Lengkapi profil donor atau penerima dulu untuk memakai fitur klaim.',
              onRetry: _retry,
            );
        }
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    required this.onRetry,
    this.detail,
  });

  final IconData icon;
  final String message;
  final String? detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KlaimColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: KlaimColors.green),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: KlaimText.bodyStrong,
              ),
              if (detail != null) ...[
                const SizedBox(height: 8),
                Text(
                  detail!,
                  textAlign: TextAlign.center,
                  style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: KlaimColors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(KlaimRadius.control),
                  ),
                  textStyle: KlaimText.button,
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
