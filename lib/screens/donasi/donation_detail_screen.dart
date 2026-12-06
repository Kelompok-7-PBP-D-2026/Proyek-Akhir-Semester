import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/api_config.dart';
import '../../auth/auth_session.dart';
import 'donation.dart';
import 'donation_form_screen.dart';
import 'donation_service.dart';

import '../klaim/klaim.dart';
import '../klaim/klaim_form_screen.dart';

class DonationDetailScreen extends StatefulWidget {
  const DonationDetailScreen({
    super.key,
    required this.id,
    required this.service,
    this.session,
  });

  final int id;
  final DonationService service;
  final AuthSession? session;

  @override
  State<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends State<DonationDetailScreen> {
  late Future<Donation> _future;
  late final AuthSession _session;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _session = widget.session ?? sharedSession;
    _session.addListener(_onSessionChanged);
    _future = widget.service.fetchDetail(widget.id);
  }

  void _onSessionChanged() {
    if (mounted) {
      setState(() {
        _future = widget.service.fetchDetail(widget.id);
      });
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }

  Future<void> _edit(Donation donation) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationFormScreen(
          initial: donation,
          onSubmit: (input) async {
            await widget.service.update(donation.id, input);
          },
        ),
      ),
    );
    if (saved == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete(Donation donation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus donasi?'),
        content: Text('Donasi ${donation.name} akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.service.delete(donation.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Donasi belum dapat dihapus. Periksa sesi atau coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claim(Donation donation) async {
    final claim = await Navigator.of(context).push<Claim>(
      MaterialPageRoute(
        builder: (_) => KlaimFormScreen(donationId: donation.id),
      ),
    );
    if (claim != null && mounted) _retry();
  }

  void _retry() {
    setState(() {
      _future = widget.service.fetchDetail(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme
            .apply(fontFamily: 'DonationPoppins'),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xfffbf6e8),
        appBar: AppBar(
          backgroundColor: const Color(0xfffbf6e8),
          title: const Text(
            'Detail donasi',
            style: TextStyle(color: Color(0xff19532b)),
          ),
        ),
        body: FutureBuilder<Donation>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Detail donasi belum dapat dimuat.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              );
            }
            final donation = snapshot.requireData;
            final photo = donation.photoUrl;
            final placeholder = Container(
              height: 170,
              width: double.infinity,
              color: const Color(0xffffca26),
              alignment: Alignment.center,
              child: SvgPicture.asset('assets/donasi/detail_illustration.svg'),
            );
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: photo == null || photo.isEmpty
                                ? placeholder
                                : Image.network(
                                    Uri.parse(ApiConfig.activeUrl)
                                        .resolve(photo)
                                        .toString(),
                                    height: 170,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => placeholder,
                                  ),
                          ),
                          const SizedBox(height: 12),
                          Chip(
                            label: Text(donation.statusLabel),
                            backgroundColor: const Color(0xff9abc04),
                          ),
                          Text(
                            donation.name,
                            style: const TextStyle(
                              fontSize: 26,
                              fontFamily: 'DonationFredoka',
                              fontWeight: FontWeight.bold,
                              color: Color(0xff19532b),
                            ),
                          ),
                          if (donation.note.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(donation.note),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Informasi porsi',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff19532b),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Panel(
                      child: Text(
                        '${donation.portionCount} porsi tersisa',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Color(0xff19532b),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RINCIAN',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _DetailRow(
                            'Tersedia mulai',
                            _wib(donation.availableAt),
                          ),
                          _DetailRow(
                            'Batas pengambilan',
                            _wib(donation.pickupEndsAt),
                          ),
                          _DetailRow('Lokasi ambil', donation.location),
                        ],
                      ),
                    ),
                    if (_session.user?['role'] != 'donor') ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed:
                              donation.portionCount > 0 &&
                                  donation.pickupEndsAt.isAfter(DateTime.now())
                              ? () => _claim(donation)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xfff86015),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Klaim makanan'),
                        ),
                      ),
                    ],
                    if (_session.user?['role'] == 'donor' &&
                        donation.canEdit) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : () => _delete(donation),
                              child: const Text('Hapus'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy ? null : () => _edit(donation),
                              child: const Text('Edit donasi'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xffe4d8b6), width: 1.5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

String _wib(DateTime value) {
  final date = value.toUtc().add(const Duration(hours: 7));
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}, ${two(date.hour)}:${two(date.minute)} WIB';
}
