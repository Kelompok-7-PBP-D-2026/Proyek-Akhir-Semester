/// Halaman Form Klaim Makanan (3A Buat Klaim)
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'claim_service.dart';
import 'klaim_screen.dart';
import 'klaim.dart';

//IMPORT SEMENTARA
import 'fake_claim_client.dart';

class _Palette {
  static const background = Color(0xFFFDF4E2);
  static const border = Color(0xFFE9DCB9);
  static const green = Color(0xFF1B4D2B);
  static const orange = Color(0xFFF96316);
  static const yellow = Color(0xFFFFC928);
  static const red = Color(0xFFD62718);
  static const stepperBg = Color(0xFFF1E6CC);
  static const muted = Color(0xFF4A5A4E);
}

/// Form untuk mengklaim satu donasi.
///
/// [origin] adalah titik asal untuk menghitung jarak (lokasi perangkat, atau
/// pusat kampus bila izin lokasi ditolak). Bila null, jarak tampil "-".
/// Pop dengan hasil [Claim] bila klaim berhasil dikirim.
class KlaimFormScreen extends StatefulWidget {
  const KlaimFormScreen({
    super.key,
    required this.donationId,
    this.service,
    this.origin,
  });

  final int donationId;
  final ClaimService? service;
  final VenuePoint? origin;

  @override
  State<KlaimFormScreen> createState() => _KlaimFormScreenState();
}

class _KlaimFormScreenState extends State<KlaimFormScreen> {
  //_service SEMENTARA
  // late final ClaimService _service = widget.service ?? ClaimService();
  late final ClaimService _service = widget.service ?? claimService;

  late Future<ClaimFormInfo> _info;

  final _noteController = TextEditingController();
  int _portions = 1;
  String? _slot;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _info = _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    //comment SEMENTARA
    // if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<ClaimFormInfo> _load() async {
    final info = await _service.fetchFormInfo(widget.donationId);
    _slot = info.slots.isNotEmpty ? info.slots.first.value : null;
    _portions = 1;
    return info;
  }

  void _reload() => setState(() => _info = _load());

  Future<void> _submit() async {
    final slot = _slot;
    if (slot == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      final claim = await _service.createClaim(
        donationId: widget.donationId,
        portions: _portions,
        pickupTime: slot,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Klaim terkirim. Tunjukkan kode ambil saat datang.'),
        ),
      );
      Navigator.of(context).pop(claim);
    } on ClaimApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Klaim belum dapat dikirim. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: _Palette.red),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.background,
      appBar: AppBar(
        backgroundColor: _Palette.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Row(
          children: [
            _RoundBackButton(onTap: () => Navigator.of(context).maybePop()),
            const SizedBox(width: 12),
            const Text(
              'Klaim makanan',
              style: TextStyle(
                color: _Palette.green,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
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
    final deadlineText = deadline == null ? null : _formatTime(deadline);
    final distance = _distanceText(info.location);
    final canSubmit = info.canClaim && _slot != null && !_submitting;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              const Text(
                'CARI MAKANAN › KLAIM',
                style: TextStyle(
                  color: _Palette.orange,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'KLAIM MAKANAN',
                style: TextStyle(
                  color: _Palette.green,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 16),
              _FoodCard(info: info, deadlineText: deadlineText),
              const SizedBox(height: 16),
              if (!info.canClaim)
                _Banner(
                  text: info.blocker ?? 'Donasi ini belum bisa diklaim.',
                  color: _Palette.red,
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
                    color: _Palette.yellow,
                    textColor: _Palette.green,
                  ),
                const SizedBox(height: 16),
                _SummaryCard(
                  donor: info.donorName,
                  location: info.pickupLocation,
                  distance: distance,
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
                      foregroundColor: _Palette.green,
                      side: const BorderSide(color: _Palette.green, width: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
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
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: canSubmit ? _submit : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _Palette.orange,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _Palette.orange.withValues(
                          alpha: 0.4,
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

  /// Jarak garis lurus (haversine) dari [VenuePoint] asal ke venue.
  String _distanceText(VenuePoint? venue) {
    final origin = widget.origin;
    if (origin == null || venue == null) return '-';
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(venue.lat - origin.lat);
    final dLng = rad(venue.lng - origin.lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(origin.lat)) *
            math.cos(rad(venue.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    final km = earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }
}

// ---- komponen ----------------------------------------------------------

class _RoundBackButton extends StatelessWidget {
  const _RoundBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(
        side: BorderSide(color: _Palette.border, width: 2),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.chevron_left, color: _Palette.green, size: 28),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Palette.border, width: 2),
      ),
      child: child,
    );
  }
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.info, required this.deadlineText});

  final ClaimFormInfo info;
  final String? deadlineText;

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: _Palette.yellow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.lunch_dining,
              size: 44,
              color: _Palette.green,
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
                  style: const TextStyle(
                    color: _Palette.green,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${info.availablePortions} porsi tersisa · ${info.donorName}',
                  style: const TextStyle(color: _Palette.muted, fontSize: 13),
                ),
                if (deadlineText != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _Palette.red,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Sebelum $deadlineText',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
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

  static const _labelStyle = TextStyle(
    color: _Palette.green,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );

  @override
  Widget build(BuildContext context) {
    final max = info.maxPortions < 1 ? 1 : info.maxPortions;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail klaim',
            style: TextStyle(
              color: _Palette.green,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jumlah porsi', style: _labelStyle),
                    const SizedBox(height: 2),
                    Text(
                      'Maks. $max porsi per klaim',
                      style: const TextStyle(
                        color: _Palette.muted,
                        fontSize: 12,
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
          const Text('Waktu ambil', style: _labelStyle),
          const SizedBox(height: 8),
          _SlotDropdown(
            slots: info.slots,
            value: slot,
            onChanged: onSlotChanged,
          ),
          const SizedBox(height: 20),
          const Text('Catatan untuk donor', style: _labelStyle),
          const SizedBox(height: 8),
          TextField(
            controller: noteController,
            maxLines: 4,
            minLines: 4,
            maxLength: info.noteMaxLength > 0 ? info.noteMaxLength : null,
            style: const TextStyle(color: _Palette.green, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Contoh: Saya ambil bersama satu teman.',
              hintStyle: TextStyle(
                color: _Palette.muted.withValues(alpha: 0.6),
              ),
              contentPadding: const EdgeInsets.all(16),
              enabledBorder: _outline(),
              focusedBorder: _outline(color: _Palette.green),
            ),
          ),
          const Text(
            'Opsional.',
            style: TextStyle(
              color: _Palette.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

OutlineInputBorder _outline({Color color = _Palette.border}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Palette.border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            background: _Palette.stepperBg,
            foreground: _Palette.green,
            onTap: value > 1 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 52,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _Palette.green,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            background: _Palette.green,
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

class _SlotDropdown extends StatelessWidget {
  const _SlotDropdown({
    required this.slots,
    required this.value,
    required this.onChanged,
  });

  final List<ClaimSlot> slots;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down, color: _Palette.green),
      dropdownColor: const Color(0xFFFFFCF5),
      style: const TextStyle(color: _Palette.green, fontSize: 15),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.schedule, color: _Palette.green, size: 20),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        enabledBorder: _outline(),
        focusedBorder: _outline(color: _Palette.green),
      ),
      items: [
        for (final s in slots)
          DropdownMenuItem(value: s.value, child: Text(s.label)),
      ],
      onChanged: onChanged,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.donor,
    required this.location,
    required this.distance,
  });

  final String donor;
  final String location;
  final String distance;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan',
            style: TextStyle(
              color: _Palette.green,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryRow(label: 'Donor', value: donor),
          _SummaryRow(label: 'Lokasi ambil', value: location),
          _SummaryRow(label: 'Jarak', value: distance),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: _Palette.muted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(color: _Palette.green, fontSize: 16),
            ),
          ),
        ],
      ),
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
              color: _Palette.green,
            ),
            const SizedBox(height: 16),
            Text(
              needsLogin
                  ? 'Masuk dulu untuk mengklaim makanan.'
                  : 'Form klaim belum dapat dimuat.',
              style: const TextStyle(color: _Palette.green),
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _Palette.muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(backgroundColor: _Palette.orange),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Format jam "16.30" seperti di desain.
String _formatTime(DateTime value) {
  final local = value.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h.$m';
}
