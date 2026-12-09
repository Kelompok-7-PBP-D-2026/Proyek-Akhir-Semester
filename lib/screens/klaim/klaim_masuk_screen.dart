/// Halaman Klaim Masuk untuk donor (3D) dan sheet verifikasi kode (3E).
library;

import 'package:flutter/material.dart';

import 'claim_service.dart';
import 'klaim.dart';
import 'klaim_ui.dart';

class KlaimMasukScreen extends StatefulWidget {
  const KlaimMasukScreen({super.key, this.service});

  /// Untuk pengujian; bawaannya memakai [claimService] bersama.
  final ClaimService? service;

  @override
  State<KlaimMasukScreen> createState() => _KlaimMasukScreenState();
}

class _IncomingData {
  const _IncomingData(this.claims, this.stats);

  final List<IncomingClaim> claims;
  final ClaimStats stats;
}

class _KlaimMasukScreenState extends State<KlaimMasukScreen> {
  static const _filters = <(String, String)>[
    ('', 'Semua'),
    ('pending', 'Menunggu'),
    ('picked_up', 'Selesai'),
    ('expired', 'Lewat batas'),
    ('cancelled', 'Dibatalkan'),
  ];

  late final ClaimService _service = widget.service ?? claimService;
  late Future<_IncomingData> _data;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_IncomingData> _load() async {
    final results = await Future.wait([
      _service.fetchIncoming(pageSize: 50),
      _service.fetchStats(),
    ]);
    return _IncomingData(
      (results[0] as PagedResult<IncomingClaim>).items,
      results[1] as ClaimStats,
    );
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _data = future;
    });
    try {
      await future;
    } catch (_) {
      // Kesalahan ditampilkan oleh FutureBuilder.
    }
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(klaimSnackBar(message, error: error));
  }

  Future<void> _verify(IncomingClaim claim) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KlaimColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KlaimRadius.tile),
        ),
      ),
      builder: (_) => _VerifySheet(claim: claim, service: _service),
    );
    if (message == null || !mounted) return;
    _snack(message);
    _refresh();
  }

  Future<void> _delete(IncomingClaim claim) async {
    final confirmed = await showKlaimConfirmSheet(
      context,
      title: 'Hapus klaim ini?',
      message:
          '“${claim.foodName}” akan hilang dari daftar dan tidak bisa dikembalikan.',
      confirmLabel: 'Ya, hapus',
      icon: Icons.delete_outline,
    );
    if (!confirmed || !mounted) return;
    try {
      final message = await _service.deleteIncoming(claim.id);
      if (!mounted) return;
      _snack(message);
      _refresh();
    } on ClaimApiException catch (e) {
      _snack(e.message, error: true);
    } catch (_) {
      _snack('Klaim belum dapat dihapus. Coba lagi.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KlaimColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const KlaimBrandBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DONOR', style: KlaimText.eyebrowAccent),
                  const SizedBox(height: 4),
                  Text('KLAIM MASUK', style: KlaimText.pageTitle),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<_IncomingData>(
                future: _data,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _IncomingError(
                      error: snapshot.error,
                      onRetry: _refresh,
                    );
                  }
                  return _buildContent(snapshot.data!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(_IncomingData data) {
    final all = data.claims;
    final counts = <String, int>{};
    for (final c in all) {
      counts[c.status] = (counts[c.status] ?? 0) + 1;
    }
    final visible = _status.isEmpty
        ? all
        : all.where((c) => c.status == _status).toList();

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          _StatsRow(stats: data.stats),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (value, label) in _filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: KlaimFilterChip(
                      label:
                          '$label (${value.isEmpty ? all.length : counts[value] ?? 0})',
                      selected: _status == value,
                      onTap: () => setState(() => _status = value),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const _EmptyIncoming()
          else
            for (final claim in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _IncomingCard(
                  claim: claim,
                  onVerify: () => _verify(claim),
                  onDelete: () => _delete(claim),
                ),
              ),
          const SizedBox(height: 4),
          Text(
            'Tekan Setujui lalu masukkan kode klaim dari penerima. '
            'Klaim yang lewat batas waktu bisa dihapus dari daftar.',
            style: KlaimText.bodyM.copyWith(
              color: KlaimColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- ringkasan angka --------------------------------------------------------

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final ClaimStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            value: stats.waiting,
            label: 'menunggu',
            background: KlaimColors.yellow,
            foreground: KlaimColors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            value: stats.pickedUp,
            label: 'sudah diambil',
            background: KlaimColors.green,
            foreground: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            value: stats.notPicked,
            label: 'tidak diambil',
            background: KlaimColors.card,
            foreground: KlaimColors.green,
            bordered: true,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.background,
    required this.foreground,
    this.bordered = false,
  });

  final int value;
  final String label;
  final Color background;
  final Color foreground;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KlaimRadius.tile),
        border: bordered
            ? Border.all(color: KlaimColors.border, width: 2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: KlaimText.displayM.copyWith(color: foreground)),
          const SizedBox(height: 4),
          Text(
            label,
            style: KlaimText.caption.copyWith(
              color: foreground,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- kartu klaim masuk ------------------------------------------------------

/// Label status dari sisi donor, sesuai desain.
String _donorStatusLabel(String status, String fallback) {
  switch (status) {
    case 'picked_up':
      return 'Selesai';
    case 'expired':
      return 'Lewat batas';
    default:
      return fallback;
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.substring(0, 1);
  final second = parts.length > 1 ? parts[1].substring(0, 1) : '';
  return (first + second).toUpperCase();
}

/// "Rina Sari (2506 xxxx)" -> "NPM 2506 xxxx"
String _npm(String label) {
  final match = RegExp(r'\(([^)]*)\)\s*$').firstMatch(label);
  return match == null ? '' : 'NPM ${match.group(1)}';
}

class _IncomingCard extends StatelessWidget {
  const _IncomingCard({
    required this.claim,
    required this.onVerify,
    required this.onDelete,
  });

  final IncomingClaim claim;
  final VoidCallback onVerify;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final npm = _npm(claim.recipientLabel);
    final expires = claim.expiresAt;
    final meta = KlaimText.caption.copyWith(
      color: KlaimColors.muted,
      fontWeight: FontWeight.w400,
    );

    Widget? action;
    if (claim.canVerify) {
      action = _ActionButton(
        label: 'Setujui',
        icon: Icons.vpn_key_outlined,
        background: KlaimColors.orange,
        foreground: Colors.white,
        onPressed: onVerify,
      );
    } else if (claim.status == 'expired' || claim.status == 'cancelled') {
      action = _ActionButton(
        label: 'Hapus klaim',
        icon: Icons.delete_outline,
        background: KlaimColors.cream,
        foreground: KlaimColors.green,
        onPressed: onDelete,
      );
    }

    return KlaimCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: KlaimColors.cream.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                  border: Border.all(color: KlaimColors.green, width: 2),
                ),
                child: Text(
                  _initials(claim.recipientName),
                  style: KlaimText.displayS.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.recipientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KlaimText.bodyStrong,
                    ),
                    if (npm.isNotEmpty) Text(npm, style: meta),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              KlaimStatusPill(
                status: claim.status,
                label: _donorStatusLabel(claim.status, claim.statusLabel),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KlaimColors.cream.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(KlaimRadius.control),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(claim.foodName, style: KlaimText.bodyM),
                Text(
                  '${claim.portions} porsi'
                  '${expires == null ? '' : ' · Batas ambil ${formatClock(expires)}'}',
                  style: meta,
                ),
                if (claim.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Catatan: ${claim.note}', style: meta),
                ],
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KlaimRadius.control),
          ),
          textStyle: KlaimText.button,
        ),
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}

// ---- sheet verifikasi kode (3E) -------------------------------------------

class _VerifySheet extends StatefulWidget {
  const _VerifySheet({required this.claim, required this.service});

  final IncomingClaim claim;
  final ClaimService service;

  @override
  State<_VerifySheet> createState() => _VerifySheetState();
}

class _VerifySheetState extends State<_VerifySheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() {
        _error = 'Isi kode ambil dulu.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final message = await widget.service.verifyCode(widget.claim.id, code);
      if (!mounted) return;
      Navigator.of(context).pop(message);
    } on ClaimApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Kode belum dapat diperiksa. Periksa koneksi lalu coba lagi.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _error != null;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: KlaimColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('VERIFIKASI KODE', style: KlaimText.eyebrow),
              const SizedBox(height: 4),
              Text(
                'Verifikasi kode klaim',
                style: KlaimText.displayM.copyWith(fontSize: 26, height: 1.2),
              ),
              const SizedBox(height: 8),
              Text(
                'Minta kode ambil dari ${widget.claim.recipientName}, lalu '
                'masukkan di sini. Klaim baru disetujui kalau kodenya cocok.',
                style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
              ),
              const SizedBox(height: 16),
              Text('Kode ambil', style: KlaimText.bodyStrong),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                enabled: !_busy,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onChanged: (_) {
                  if (_error != null) {
                    setState(() {
                      _error = null;
                    });
                  }
                },
                style: KlaimText.bodyStrong.copyWith(
                  fontSize: 20,
                  letterSpacing: 1,
                ),
                decoration: InputDecoration(
                  hintText: 'MBG-XXXX',
                  hintStyle: KlaimText.bodyStrong.copyWith(
                    fontSize: 20,
                    letterSpacing: 1,
                    color: KlaimColors.muted.withValues(alpha: 0.4),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  enabledBorder: _border(
                    hasError ? KlaimColors.red : KlaimColors.border,
                  ),
                  focusedBorder: _border(
                    hasError ? KlaimColors.red : KlaimColors.green,
                  ),
                  disabledBorder: _border(KlaimColors.border),
                ),
              ),
              if (hasError) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: KlaimText.caption.copyWith(color: KlaimColors.red),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KlaimColors.green,
                        side: const BorderSide(
                          color: KlaimColors.green,
                          width: 2,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            KlaimRadius.control,
                          ),
                        ),
                        textStyle: KlaimText.button,
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: KlaimColors.orange,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: KlaimColors.orange
                              .withValues(alpha: 0.5),
                          disabledForegroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              KlaimRadius.control,
                            ),
                          ),
                          textStyle: KlaimText.button,
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Verifikasi & setujui'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(KlaimRadius.control),
    borderSide: BorderSide(color: color, width: 2),
  );
}

// ---- keadaan kosong dan error -----------------------------------------------

class _EmptyIncoming extends StatelessWidget {
  const _EmptyIncoming();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          Image.asset(
            'assets/donasi/image.png',
            height: 180,
            fit: BoxFit.contain,
            // Cadangan bila aset gagal dimuat.
            errorBuilder: (_, _, _) => const Icon(
              Icons.inbox_outlined,
              size: 64,
              color: KlaimColors.green,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada klaim masuk',
            textAlign: TextAlign.center,
            style: KlaimText.displayS,
          ),
          const SizedBox(height: 8),
          Text(
            'Klaim atas donasimu akan muncul di sini.',
            textAlign: TextAlign.center,
            style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
          ),
        ],
      ),
    );
  }
}

class _IncomingError extends StatelessWidget {
  const _IncomingError({required this.error, required this.onRetry});

  final Object? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final needsLogin =
        error is ClaimApiException &&
        (error as ClaimApiException).isAuthProblem;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              needsLogin ? Icons.lock_outline : Icons.cloud_off_outlined,
              size: 64,
              color: KlaimColors.green,
            ),
            const SizedBox(height: 16),
            Text(
              needsLogin
                  ? 'Masuk sebagai donor untuk melihat klaim masuk.'
                  : 'Klaim masuk belum dapat dimuat.',
              textAlign: TextAlign.center,
              style: KlaimText.bodyStrong,
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => onRetry(),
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
    );
  }
}
