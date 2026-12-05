/// Halaman Detail Klaim (3C) dan sheet konfirmasi pembatalan.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../venue/venue_geo.dart';
import '../venue/venue_location.dart';
import '../venue/venue_map.dart';
import 'claim_service.dart';
import 'klaim.dart';
import 'klaim_ui.dart';

/// Pop dengan `true` bila klaim berubah (dibatalkan), supaya daftar dimuat ulang.
class KlaimDetailScreen extends StatefulWidget {
  const KlaimDetailScreen({super.key, required this.claimId});

  final int claimId;

  @override
  State<KlaimDetailScreen> createState() => _KlaimDetailScreenState();
}

class _KlaimDetailScreenState extends State<KlaimDetailScreen> {
  final ClaimService _service = claimService;
  late Future<Claim> _claim;
  bool _cancelling = false;
  bool _changed = false;
  UserLocation? _user; // null = izin ditolak, jarak dari pusat kampus

  @override
  void initState() {
    super.initState();
    _claim = _service.fetchClaim(widget.claimId);
    currentUserLocation().then((user) {
      if (mounted) setState(() => _user = user);
    });
  }

  void _reload() => setState(() {
    _claim = _service.fetchClaim(widget.claimId);
  });

  Future<void> _confirmCancel(Claim claim) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: KlaimColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _CancelSheet(foodName: claim.foodName),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      final updated = await _service.cancelClaim(claim.id);
      _changed = true;
      if (!mounted) return;
      setState(() {
        _claim = Future.value(updated);
      });
      _snack('Klaim berhasil dibatalkan.');
    } on ClaimApiException catch (e) {
      _snack(e.message, error: true);
    } catch (_) {
      _snack('Klaim belum dapat dibatalkan. Coba lagi.', error: true);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? KlaimColors.red : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: KlaimColors.background,
        appBar: klaimAppBar(context, 'Detail klaim'),
        body: FutureBuilder<Claim>(
          future: _claim,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _DetailError(error: snapshot.error, onRetry: _reload);
            }
            return _buildBody(snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildBody(Claim claim) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              _CodeCard(claim: claim),
              const SizedBox(height: 16),
              _TimelineCard(steps: claim.timeline),
              const SizedBox(height: 16),
              _DetailsCard(claim: claim),
              const SizedBox(height: 16),
              _LocationCard(claim: claim, user: _user),
            ],
          ),
        ),
        if (claim.canCancel)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _cancelling ? null : () => _confirmCancel(claim),
                  style: FilledButton.styleFrom(
                    backgroundColor: KlaimColors.red,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: KlaimColors.red.withValues(
                      alpha: 0.5,
                    ),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: _cancelling
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Batalkan klaim'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---- kartu kode ambil -----------------------------------------------------

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.claim});

  final Claim claim;

  String get _message {
    switch (claim.status) {
      case 'picked_up':
        return 'Makanan sudah diambil. Terima kasih sudah ikut menyelamatkan makanan.';
      case 'cancelled':
        return 'Klaim ini dibatalkan. Kode ambil tidak berlaku lagi.';
      case 'expired':
        return 'Klaim ini kedaluwarsa. Kode ambil tidak berlaku lagi.';
      default:
        final expires = claim.expiresAt;
        return 'Tunjukkan kode ini ke panitia saat mengambil makanan.'
            '${expires == null ? '' : ' Ambil sebelum ${formatClock(expires)}.'}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showCode = claim.status == 'pending' && claim.pickupCode.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: KlaimColors.green,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'KODE AMBIL',
                style: TextStyle(
                  color: KlaimColors.yellow,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              KlaimStatusPill(status: claim.status, label: claim.statusLabel),
            ],
          ),
          if (showCode) ...[
            const SizedBox(height: 16),
            CustomPaint(
              painter: _DashedBorderPainter(
                color: KlaimColors.yellow,
                radius: 18,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      claim.pickupCode,
                      style: const TextStyle(
                        color: KlaimColors.yellow,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: claim.pickupCode),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Kode ambil disalin.'),
                            ),
                          );
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.copy_outlined,
                          color: KlaimColors.yellow,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            _message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 7), paint);
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

// ---- status, rincian ------------------------------------------------------

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.steps});

  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return KlaimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status klaim',
            style: TextStyle(
              color: KlaimColors.green,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          for (final step in steps) _TimelineRow(step: step),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step});

  final TimelineStep step;

  @override
  Widget build(BuildContext context) {
    final (
      Color bg,
      Color border,
      IconData icon,
      Color iconColor,
    ) = switch (step.state) {
      'done' => (
        KlaimColors.lime,
        KlaimColors.lime,
        Icons.check,
        KlaimColors.green,
      ),
      'failed' => (KlaimColors.red, KlaimColors.red, Icons.close, Colors.white),
      _ => (
        Colors.transparent,
        KlaimColors.border,
        Icons.check,
        KlaimColors.border,
      ),
    };
    final active = step.state != 'pending';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 2),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.label,
                  style: TextStyle(
                    color: active ? KlaimColors.green : KlaimColors.muted,
                    fontSize: 15,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
                if (step.caption.isNotEmpty)
                  Text(
                    step.caption,
                    style: const TextStyle(
                      color: KlaimColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.claim});

  final Claim claim;

  @override
  Widget build(BuildContext context) {
    final pickup = claim.pickupTime;
    final expires = claim.expiresAt;
    return KlaimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian',
            style: TextStyle(
              color: KlaimColors.green,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          KlaimInfoRow(label: 'Makanan', value: claim.foodName),
          KlaimInfoRow(label: 'Jumlah porsi', value: '${claim.portions} porsi'),
          KlaimInfoRow(label: 'Donor', value: claim.donorName),
          KlaimInfoRow(
            label: 'Waktu ambil',
            value: pickup == null ? '-' : formatDateLong(pickup),
          ),
          KlaimInfoRow(
            label: 'Batas ambil',
            value: expires == null ? '-' : formatDateLong(expires),
          ),
          if (claim.note.isNotEmpty)
            KlaimInfoRow(label: 'Catatan', value: claim.note),
        ],
      ),
    );
  }
}

// ---- lokasi pengambilan (koordinat dari modul venue lewat API) ----------

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.claim, required this.user});

  final Claim claim;
  final UserLocation? user;

  /// Rute dan jarak hanya untuk klaim yang masih aktif, seperti di web.
  bool get _showRoute => claim.status == 'pending' && claim.location != null;

  String get _distance {
    final venue = claim.location;
    if (!_showRoute || venue == null) return '-';
    final km = haversineKm(
      user?.latitude ?? kCampusLat,
      user?.longitude ?? kCampusLng,
      venue.lat,
      venue.lng,
    );
    final minutes = (km / 5 * 60).ceil().clamp(1, 9999); // jalan kaki ~5 km/jam
    final origin = user == null ? ' dari pusat kampus' : '';
    return '${formatKm(km)} km ($minutes menit jalan kaki)$origin';
  }

  Future<void> _openRoute(BuildContext context, VenuePoint point) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${point.lat},${point.lng}&travelmode=walking',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aplikasi peta tidak dapat dibuka.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final venue = claim.location;
    return KlaimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lokasi pengambilan',
            style: TextStyle(
              color: KlaimColors.green,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 150,
              child: venue == null
                  ? Container(
                      color: KlaimColors.stepperBg,
                      alignment: Alignment.center,
                      child: const Text(
                        'Peta belum tersedia untuk lokasi ini.',
                        style: TextStyle(color: KlaimColors.muted),
                      ),
                    )
                  : VenuePinMap(
                      latitude: venue.lat,
                      longitude: venue.lng,
                      height: 150,
                    ),
            ),
          ),
          const SizedBox(height: 10),
          KlaimInfoRow(label: 'Lokasi ambil', value: claim.pickupLocation),
          KlaimInfoRow(label: 'Jarak', value: _distance),
          if (_showRoute && venue != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => _openRoute(context, venue),
                style: FilledButton.styleFrom(
                  backgroundColor: KlaimColors.stepperBg,
                  foregroundColor: KlaimColors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                icon: const Icon(Icons.navigation_outlined, size: 18),
                label: const Text('Lihat rute'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- sheet konfirmasi batal ----------------------------------------------

class _CancelSheet extends StatelessWidget {
  const _CancelSheet({required this.foodName});

  final String foodName;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: KlaimColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 20),
            // Ganti dengan maskot: Image.asset('assets/maskot_sedih.png', height: 96)
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: KlaimColors.orange.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.sentiment_dissatisfied_outlined,
                size: 52,
                color: KlaimColors.orange,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Batalkan klaim ini?',
              style: TextStyle(
                color: KlaimColors.green,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '“$foodName” akan dibatalkan dan porsinya dikembalikan ke donasi.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: KlaimColors.muted,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Klaim yang dibatalkan tidak bisa dipulihkan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KlaimColors.red,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KlaimColors.green,
                        side: const BorderSide(
                          color: KlaimColors.green,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: KlaimColors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('Ya, batalkan'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 64,
              color: KlaimColors.green,
            ),
            const SizedBox(height: 16),
            const Text(
              'Detail klaim belum dapat dimuat.',
              style: TextStyle(color: KlaimColors.green),
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: KlaimColors.muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: KlaimColors.orange,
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
