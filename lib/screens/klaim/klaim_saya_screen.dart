/// Halaman Klaim Saya (3B)
library;

import 'package:flutter/material.dart';

import 'claim_service.dart';
import 'klaim.dart';
import 'klaim_detail_screen.dart';
import 'klaim_ui.dart';

class KlaimSayaScreen extends StatefulWidget {
  const KlaimSayaScreen({
    super.key,
    this.service,
    this.showBack = false,
    this.onFindFood,
  });

  /// Untuk pengujian; bawaannya memakai [claimService] bersama.
  final ClaimService? service;

  /// true bila dibuka sebagai rute baru (mis. setelah kirim klaim).
  final bool showBack;

  /// Pindah ke tab/halaman Makanan (tombol "Cari Makanan").
  final VoidCallback? onFindFood;

  @override
  State<KlaimSayaScreen> createState() => _KlaimSayaScreenState();
}

class _KlaimSayaScreenState extends State<KlaimSayaScreen> {
  static const _filters = <(String, String)>[
    ('', 'Semua'),
    ('pending', 'Menunggu'),
    ('picked_up', 'Sudah diambil'),
    ('cancelled', 'Dibatalkan'),
    ('expired', 'Kedaluwarsa'),
  ];

  late final ClaimService _service = widget.service ?? claimService;
  late Future<PagedResult<Claim>> _claims;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _claims = _service.fetchClaims();
  }

  Future<void> _refresh() async {
    final future = _service.fetchClaims();
    setState(() {
      _claims = future;
    });
    try {
      await future;
    } catch (_) {
      // Kesalahan ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _openDetail(Claim claim) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => KlaimDetailScreen(claimId: claim.id, service: _service),
      ),
    );
    if (mounted) _refresh();
  }

  void _findFood() {
    if (widget.onFindFood != null) {
      widget.onFindFood!();
    } else if (widget.showBack) {
      Navigator.of(context).maybePop(); // kembali ke halaman sebelumnya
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
            KlaimBrandBar(showBack: widget.showBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RIWAYAT', style: KlaimText.eyebrowAccent),
                  const SizedBox(height: 4),
                  Text('KLAIM SAYA', style: KlaimText.pageTitle),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<PagedResult<Claim>>(
                future: _claims,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _ClaimError(
                      error: snapshot.error,
                      onRetry: _refresh,
                    );
                  }
                  return _buildContent(snapshot.data!.items);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(List<Claim> all) {
    final counts = <String, int>{};
    for (final c in all) {
      counts[c.status] = (counts[c.status] ?? 0) + 1;
    }
    final visible = _status.isEmpty
        ? all
        : all.where((c) => c.status == _status).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: visible.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 24),
                      // Tombol hanya muncul bila pengguna belum punya klaim
                      // sama sekali. Ganti dengan `_findFood` bila ingin
                      // tombol juga muncul saat filter kosong.
                      _EmptyClaims(onFindFood: all.isEmpty ? _findFood : null),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, i) => _ClaimCard(
                      claim: visible[i],
                      onDetail: () => _openDetail(visible[i]),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({required this.claim, required this.onDetail});

  final Claim claim;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final pickup = claim.pickupTime;
    final meta = KlaimText.caption.copyWith(color: KlaimColors.muted);

    return KlaimCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  claim.foodName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: KlaimText.displayS,
                ),
              ),
              const SizedBox(width: 8),
              KlaimStatusPill(status: claim.status, label: claim.statusLabel),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 16,
                color: KlaimColors.green,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  claim.donorName,
                  overflow: TextOverflow.ellipsis,
                  style: meta,
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.ramen_dining_outlined,
                size: 16,
                color: KlaimColors.green,
              ),
              const SizedBox(width: 6),
              Text('${claim.portions} porsi', style: meta),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: KlaimColors.green),
              const SizedBox(width: 6),
              Text(pickup == null ? '-' : formatDateShort(pickup), style: meta),
              const Spacer(),
              if (claim.status == 'pending')
                FilledButton(
                  onPressed: onDetail,
                  style: FilledButton.styleFrom(
                    backgroundColor: KlaimColors.orange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(KlaimRadius.control),
                    ),
                    textStyle: KlaimText.caption,
                  ),
                  child: const Text('Lihat Detail'),
                )
              else
                Text(
                  'Tidak ada aksi',
                  style: meta.copyWith(fontWeight: FontWeight.w400),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyClaims extends StatelessWidget {
  const _EmptyClaims({this.onFindFood});

  /// Dipanggil saat tombol "Cari Makanan" ditekan. Bila null, tombol disembunyikan.
  final VoidCallback? onFindFood;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Image.asset(
            'assets/donasi/empty.png',
            height: 180,
            fit: BoxFit.contain,
            // Cadangan bila aset gagal dimuat.
            errorBuilder: (_, _, _) => const Icon(
              Icons.receipt_long_outlined,
              size: 50,
              color: KlaimColors.green,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada klaim',
            textAlign: TextAlign.center,
            style: KlaimText.displayS,
          ),
          const SizedBox(height: 8),
          Text(
            'Klaim makanan dari halaman Makanan, lalu pantau di sini.',
            textAlign: TextAlign.center,
            style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
          ),
          if (onFindFood != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onFindFood,
              style: FilledButton.styleFrom(
                backgroundColor: KlaimColors.orange,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(KlaimRadius.control),
                ),
                textStyle: KlaimText.button,
              ),
              child: const Text('Cari Makanan'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClaimError extends StatelessWidget {
  const _ClaimError({required this.error, required this.onRetry});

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
                  ? 'Masuk dulu untuk melihat klaim.'
                  : 'Klaim belum dapat dimuat.',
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
