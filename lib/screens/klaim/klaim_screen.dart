/// Halaman Klaim Saya (3B)
library;

import 'package:flutter/material.dart';

import '../../auth/auth_session.dart';
import 'claim_service.dart';
import 'klaim.dart';
import 'klaim_detail_screen.dart';
import 'klaim_form_screen.dart';
import 'klaim_ui.dart';

class KlaimScreen extends StatefulWidget {
  const KlaimScreen({super.key});

  @override
  State<KlaimScreen> createState() => _KlaimScreenState();
}

class _KlaimScreenState extends State<KlaimScreen> {
  static const _filters = <(String, String)>[
    ('', 'Semua'),
    ('pending', 'Menunggu'),
    ('picked_up', 'Sudah diambil'),
    ('cancelled', 'Dibatalkan'),
    ('expired', 'Kedaluwarsa'),
  ];

<<<<<<< HEAD
  final ClaimService _service = claimService;
=======
  final ClaimService _service = ClaimService(
    client: sharedSession.moduleClient,
  );
>>>>>>> origin/main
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
      MaterialPageRoute(builder: (_) => KlaimDetailScreen(claimId: claim.id)),
    );
    if (mounted) _refresh();
  }

  /// SEMENTARA: jalan masuk ke form sebelum halaman Donasi tersambung.
  Future<void> _openTestForm() async {
    final claim = await Navigator.of(context).push<Claim>(
      MaterialPageRoute(builder: (_) => const KlaimFormScreen(donationId: 1)),
    );
    if (claim != null) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KlaimColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RIWAYAT', style: KlaimText.eyebrow),
                        const SizedBox(height: 4),
                        Text('KLAIM SAYA', style: KlaimText.displayM),
                      ],
                    ),
                  ),
                  // Hilang otomatis saat kUseFakeClaimApi = false.
                  if (kUseFakeClaimApi)
                    IconButton(
                      tooltip: 'Tes form klaim',
                      onPressed: _openTestForm,
                      icon: const Icon(
                        Icons.add_circle_outline,
                        color: KlaimColors.green,
                      ),
                    ),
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
                  child: _FilterChip(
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
                    children: const [SizedBox(height: 100), _EmptyClaims()],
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? KlaimColors.green : KlaimColors.background,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? KlaimColors.green : KlaimColors.border,
          width: 2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            style: KlaimText.button.copyWith(
              color: selected ? Colors.white : KlaimColors.green,
            ),
          ),
        ),
      ),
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
  const _EmptyClaims();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: KlaimColors.green,
          ),
          const SizedBox(height: 16),
          Text('Belum ada klaim.', style: KlaimText.bodyStrong),
          const SizedBox(height: 8),
          Text(
            'Klaim makanan dari halaman Makanan, lalu pantau di sini.',
            textAlign: TextAlign.center,
            style: KlaimText.bodyM.copyWith(color: KlaimColors.muted),
          ),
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
