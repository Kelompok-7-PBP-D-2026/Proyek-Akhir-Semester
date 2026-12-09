/// Halaman Form Klaim Makanan (3A Buat Klaim)
library;

import 'package:flutter/material.dart';

import '../venue/venue_geo.dart';
import '../venue/venue_location.dart';
import 'claim_service.dart';
import 'klaim.dart';
import 'klaim_saya_screen.dart';
import 'klaim_ui.dart';

/// Form untuk mengklaim satu donasi.
///
/// Jarak dihitung dari lokasi perangkat, atau pusat kampus bila izin ditolak.
/// Pop dengan hasil [Claim] bila klaim berhasil dikirim.
class KlaimFormScreen extends StatefulWidget {
  const KlaimFormScreen({super.key, required this.donationId, this.service});

  final int donationId;
  final ClaimService? service;

  @override
  State<KlaimFormScreen> createState() => _KlaimFormScreenState();
}

class _KlaimFormScreenState extends State<KlaimFormScreen> {
  late final ClaimService _service = widget.service ?? claimService;
  late Future<ClaimFormInfo> _info;

  final _noteController = TextEditingController();
  int _portions = 1;
  String? _slot;
  bool _submitting = false;
  UserLocation? _user;

  @override
  void initState() {
    super.initState();
    _info = _load();
    currentUserLocation().then((user) {
      if (mounted) {
        setState(() {
          _user = user;
        });
      }
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<ClaimFormInfo> _load() async {
    final info = await _service.fetchFormInfo(widget.donationId);
    _slot = info.slots.isNotEmpty ? info.slots.first.value : null;
    _portions = 1;
    return info;
  }

  void _reload() {
    setState(() {
      _info = _load();
    });
  }

  Future<void> _submit() async {
    final slot = _slot;
    if (slot == null || _submitting) return;
    setState(() {
      _submitting = true;
    });
    try {
      final claim = await _service.createClaim(
        donationId: widget.donationId,
        portions: _portions,
        pickupTime: slot,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        klaimSnackBar('Klaim terkirim. Tunjukkan kode ambil saat datang.'),
      );
      // Setelah klaim terkirim, tampilkan Klaim Saya (bukan kembali ke Donasi).
      // `result` tetap mengirim Claim ke halaman pemanggil.
      Navigator.of(context).pushReplacement<void, Claim>(
        MaterialPageRoute(
          builder: (_) => KlaimSayaScreen(service: _service, showBack: true),
        ),
        result: claim,
      );
    } on ClaimApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Klaim belum dapat dikirim. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(klaimSnackBar(message, error: true));
  }

  String _distanceText(VenuePoint? venue) {
    if (venue == null) return '-';
    final km = haversineKm(
      _user?.latitude ?? kCampusLat,
      _user?.longitude ?? kCampusLng,
      venue.lat,
      venue.lng,
    );
    return '${formatKm(km)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KlaimColors.background,
      appBar: klaimAppBar(context, 'Klaim makanan'),
      body: FutureBuilder<ClaimFormInfo>(
        future: _info,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _FormError(error: snapshot.error, onRetry: _reload);
          }
          return _buildForm(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildForm(ClaimFormInfo info) {
    final deadline = info.pickupDeadline;
    final deadlineText = deadline == null ? null : formatClock(deadline);
    final canSubmit = info.canClaim && _slot != null && !_submitting;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              Text('CARI MAKANAN › KLAIM', style: KlaimText.eyebrowAccent),
              const SizedBox(height: 4),
              Text('KLAIM MAKANAN', style: KlaimText.pageTitle),
              const SizedBox(height: 16),
              _FoodCard(info: info, deadlineText: deadlineText),
              const SizedBox(height: 16),
              if (!info.canClaim)
                _Banner(
                  text: info.blocker ?? 'Donasi ini belum bisa diklaim.',
                  color: KlaimColors.red,
                  textColor: Colors.white,
                )
              else ...[
                _DetailCard(
                  info: info,
                  portions: _portions,
                  slot: _slot,
                  noteController: _noteController,
                  onPortionsChanged: (v) => setState(() => _portions = v),
                  onSlotChanged: (v) => setState(() => _slot = v),
                ),
                const SizedBox(height: 16),
                if (deadlineText != null)
                  _Banner(
                    text:
                        'Ambil sebelum $deadlineText. Klaim yang tidak diambil '
                        'sampai batas waktu bisa dibatalkan donor.',
                    color: KlaimColors.yellow,
                    textColor: KlaimColors.green,
                  ),
                const SizedBox(height: 16),
                KlaimCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ringkasan', style: KlaimText.displayS),
                      const SizedBox(height: 10),
                      KlaimInfoRow(label: 'Donor', value: info.donorName),
                      KlaimInfoRow(
                        label: 'Lokasi ambil',
                        value: info.pickupLocation,
                      ),
                      KlaimInfoRow(
                        label: 'Jarak',
                        value: _distanceText(info.location),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                SizedBox(
                  height: 54,
                  child: OutlinedButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).maybePop(),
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
                      onPressed: canSubmit ? _submit : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: KlaimColors.orange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: KlaimColors.orange.withValues(
                          alpha: 0.4,
                        ),
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            KlaimRadius.control,
                          ),
                        ),
                        textStyle: KlaimText.button,
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Kirim klaim'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---- komponen ----------------------------------------------------------

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.info, required this.deadlineText});

  final ClaimFormInfo info;
  final String? deadlineText;

  @override
  Widget build(BuildContext context) {
    return KlaimCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: KlaimColors.yellow,
              borderRadius: BorderRadius.circular(KlaimRadius.card),
            ),
            child: const Icon(
              Icons.lunch_dining,
              size: 44,
              color: KlaimColors.green,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.foodName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: KlaimText.displayS,
                ),
                const SizedBox(height: 2),
                Text(
                  '${info.availablePortions} porsi tersisa · ${info.donorName}',
                  style: KlaimText.caption.copyWith(
                    color: KlaimColors.muted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (deadlineText != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: KlaimColors.red,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Sebelum $deadlineText',
                      style: KlaimText.caption.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.info,
    required this.portions,
    required this.slot,
    required this.noteController,
    required this.onPortionsChanged,
    required this.onSlotChanged,
  });

  final ClaimFormInfo info;
  final int portions;
  final String? slot;
  final TextEditingController noteController;
  final ValueChanged<int> onPortionsChanged;
  final ValueChanged<String?> onSlotChanged;

  @override
  Widget build(BuildContext context) {
    final max = info.maxPortions < 1 ? 1 : info.maxPortions;
    return KlaimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Detail klaim', style: KlaimText.displayS),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jumlah porsi', style: KlaimText.bodyStrong),
                    Text(
                      'Maks. $max porsi per klaim',
                      style: KlaimText.caption.copyWith(
                        color: KlaimColors.muted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              _PortionStepper(
                value: portions,
                max: max,
                onChanged: onPortionsChanged,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Waktu ambil', style: KlaimText.bodyStrong),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: slot,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: KlaimColors.green,
            ),
            dropdownColor: KlaimColors.card,
            style: KlaimText.bodyM,
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.schedule,
                color: KlaimColors.green,
                size: 20,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              enabledBorder: _outline(),
              focusedBorder: _outline(color: KlaimColors.green),
            ),
            items: [
              for (final s in info.slots)
                DropdownMenuItem(value: s.value, child: Text(s.label)),
            ],
            onChanged: onSlotChanged,
          ),
          const SizedBox(height: 20),
          Text('Catatan untuk donor', style: KlaimText.bodyStrong),
          const SizedBox(height: 8),
          TextField(
            controller: noteController,
            maxLines: 4,
            minLines: 4,
            maxLength: info.noteMaxLength > 0 ? info.noteMaxLength : null,
            style: KlaimText.bodyM,
            decoration: InputDecoration(
              hintText: 'Contoh: Saya ambil bersama satu teman.',
              hintStyle: KlaimText.bodyM.copyWith(
                color: KlaimColors.muted.withValues(alpha: 0.6),
              ),
              counterStyle: KlaimText.caption.copyWith(
                color: KlaimColors.muted,
              ),
              contentPadding: const EdgeInsets.all(16),
              enabledBorder: _outline(),
              focusedBorder: _outline(color: KlaimColors.green),
            ),
          ),
          Text(
            'Opsional.',
            style: KlaimText.caption.copyWith(color: KlaimColors.muted),
          ),
        ],
      ),
    );
  }
}

OutlineInputBorder _outline({Color color = KlaimColors.border}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(KlaimRadius.control),
    borderSide: BorderSide(color: color, width: 2),
  );
}

class _PortionStepper extends StatelessWidget {
  const _PortionStepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(KlaimRadius.control),
        border: Border.all(color: KlaimColors.border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            background: KlaimColors.cream,
            foreground: KlaimColors.green,
            onTap: value > 1 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 52,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: KlaimText.displayS,
            ),
          ),
          _StepButton(
            icon: Icons.add,
            background: KlaimColors.green,
            foreground: Colors.white,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? background : background.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, color: foreground, size: 22),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.text,
    required this.color,
    required this.textColor,
  });

  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(KlaimRadius.control),
      ),
      child: Text(text, style: KlaimText.caption.copyWith(color: textColor)),
    );
  }
}

class _FormError extends StatelessWidget {
  const _FormError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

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
                  ? 'Masuk dulu untuk mengklaim makanan.'
                  : 'Form klaim belum dapat dimuat.',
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
    );
  }
}
