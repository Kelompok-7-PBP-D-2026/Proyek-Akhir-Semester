/// Halaman daftar makanan surplus untuk modul Donasi Makanan (Rindu).
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../auth/auth_session.dart';
import '../venue/venue_service.dart';
import '../klaim/claim_service.dart';
import '../klaim/klaim.dart';
import '../klaim/klaim_form_screen.dart';
import 'donation.dart';
import 'donation_cache.dart';
import 'donation_controller.dart';
import 'donation_detail_screen.dart';
import 'donation_form_screen.dart';
import 'donation_service.dart';

class DonasiScreen extends StatefulWidget {
  const DonasiScreen({
    super.key,
    this.service,
    this.venueService,
    this.session,
  });

  final DonationService? service;
  final VenueService? venueService;
  final AuthSession? session;

  @override
  State<DonasiScreen> createState() => _DonasiScreenState();
}

class _DonasiScreenState extends State<DonasiScreen> {
  late final DonationController _controller;
  late final AuthSession _session;
  final _searchController = TextEditingController();
  late Future<List<String>> _locations;

  Future<List<String>> _fetchLocations() async {
    final venues = await (widget.venueService ?? VenueService()).fetchVenues();
    final names =
        venues
            .map((venue) => venue.nama)
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return names;
  }

  @override
  void initState() {
    super.initState();
    _session = widget.session ?? sharedSession;
    _controller = DonationController(
      widget.service ?? DonationService(client: _session.moduleClient),
      cache: widget.service == null ? PreferencesDonationCache() : null,
    )..load();
    _session.addListener(_sessionChanged);
    _locations = _fetchLocations();
  }

  Future<void> _refresh() async {
    await _controller.load();
  }

  Future<void> _onDonationChanged() async {
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perubahan donasi berhasil disimpan.')),
    );
  }

  bool get _isDonor => _session.user?['role'] == 'donor';

  void _sessionChanged() {
    if (!mounted) return;
    if (!_isDonor && _controller.mine) {
      _controller.setMine(false);
    } else {
      _controller.load();
    }
    setState(() {});
  }

  Future<void> _createDonation() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationFormScreen(
          venueService: widget.venueService,
          onSubmit: (input) async {
            await _controller.service.create(input);
          },
        ),
      ),
    );
    if (saved == true && mounted) {
      await _controller.load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Donasi berhasil dibuat.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _session.removeListener(_sessionChanged);
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Theme(
        data: Theme.of(context).copyWith(
          textTheme: Theme.of(context).textTheme
              .apply(fontFamily: 'DonationPoppins'),
          inputDecorationTheme: InputDecorationTheme(
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xffe4d8b6), width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xff19532b), width: 2),
            ),
          ),
        ),
        child: Scaffold(
          backgroundColor: const Color(0xfffbf6e8),
          floatingActionButton: _isDonor
              ? FloatingActionButton.extended(
                  onPressed: _createDonation,
                  backgroundColor: const Color(0xfff86015),
                  icon: const Icon(Icons.add),
                  label: const Text('Buat donasi'),
                )
              : null,
          appBar: AppBar(
            backgroundColor: const Color(0xfffbf6e8),
            title: Row(
              children: [
                Image.asset('assets/donasi/logo.png', width: 44, height: 44),
                const SizedBox(width: 8),
                const Text(
                  'MBG',
                  style: TextStyle(
                    color: Color(0xff19532b),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: Consumer<DonationController>(
            builder: (context, controller, _) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        const Text(
                          'HARI INI',
                          style: TextStyle(
                            color: Color(0xfff86015),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const Text(
                          'MAKANAN TERSEDIA',
                          style: TextStyle(
                            color: Color(0xff19532b),
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const _FilterLabel('Cari makanan'),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _searchController,
                          onChanged: controller.search,
                          decoration: InputDecoration(
                            hintText: 'Cari nama makanan…',
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(15),
                              child: SvgPicture.asset(
                                'assets/donasi/search.svg',
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _FilterLabel('Lokasi'),
                                  const SizedBox(height: 6),
                                  FutureBuilder<List<String>>(
                                    future: _locations,
                                    builder: (context, snapshot) {
                                      if (snapshot.hasError) {
                                        return Row(
                                          children: [
                                            const Expanded(
                                              child: Text(
                                                'Lokasi belum dapat dimuat.',
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: () => setState(() {
                                                _locations = _fetchLocations();
                                              }),
                                              child: const Text('Coba lagi'),
                                            ),
                                          ],
                                        );
                                      }
                                      final names = snapshot.data ?? [];
                                      return DropdownButtonFormField<String>(
                                        key: ValueKey(controller.location),
                                        initialValue:
                                            names.contains(controller.location)
                                            ? controller.location
                                            : '',
                                        isExpanded: true,
                                        decoration: InputDecoration(
                                          prefixIcon: Padding(
                                            padding: const EdgeInsets.all(15),
                                            child: SvgPicture.asset(
                                              'assets/donasi/pin.svg',
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        items: [
                                          const DropdownMenuItem(
                                            value: '',
                                            child: Text('Semua lokasi'),
                                          ),
                                          for (final name in names)
                                            DropdownMenuItem(
                                              value: name,
                                              child: Text(
                                                name,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: snapshot.hasData
                                            ? (value) => controller.setFilters(
                                                location: value,
                                              )
                                            : null,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _FilterLabel('Waktu'),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey('time-${controller.time}'),
                                    initialValue: controller.time,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: '',
                                        child: Text('Semua waktu'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'hari_ini',
                                        child: Text('Hari ini'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'besok',
                                        child: Text('Besok'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'pekan_ini',
                                        child: Text('Pekan ini'),
                                      ),
                                    ],
                                    onChanged: (value) =>
                                        controller.setFilters(time: value),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final filter in const {
                              '': 'Semua',
                              'tersedia': 'Tersedia',
                              'habis': 'Habis',
                            }.entries)
                              ChoiceChip(
                                label: Text(filter.value),
                                selected: controller.status == filter.key,
                                selectedColor: const Color(0xff19532b),
                                backgroundColor: Colors.white,
                                showCheckmark: false,
                                side: const BorderSide(
                                  color: Color(0xffe4d8b6),
                                ),
                                shape: const StadiumBorder(),
                                labelStyle: TextStyle(
                                  color: controller.status == filter.key
                                      ? const Color(0xfff3e8cc)
                                      : const Color(0xff4a5d4f),
                                  fontWeight: FontWeight.bold,
                                ),
                                onSelected: (_) =>
                                    controller.setFilters(status: filter.key),
                              ),
                            if (_isDonor)
                              ChoiceChip(
                                label: const Text('Donasi saya'),
                                selected: controller.mine,
                                onSelected: controller.setMine,
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (controller.isCached &&
                            controller.state == DonationLoadState.success)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Menampilkan data tersimpan. Ketersediaan mungkin sudah berubah; sambungkan internet untuk memperbarui.',
                            ),
                          ),
                        if (controller.state == DonationLoadState.loading ||
                            controller.state == DonationLoadState.initial)
                          const Center(child: CircularProgressIndicator())
                        else if (controller.state == DonationLoadState.error)
                          _RequestError(
                            onRetry: _refresh,
                            error: controller.error,
                          )
                        else if (controller.page!.items.isEmpty)
                          _EmptyDonations(
                            onReset: () {
                              _searchController.clear();
                              controller.query = '';
                              controller.setFilters(
                                location: '',
                                time: '',
                                status: '',
                              );
                            },
                          )
                        else ...[
                          Text(
                            '${controller.page!.totalCount} makanan ditemukan',
                          ),
                          const SizedBox(height: 12),
                          for (final donation in controller.page!.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _DonationCard(
                                donation: donation,
                                service: _controller.service,
                                session: _session,
                                onChanged: _onDonationChanged,
                                onRefresh: _refresh,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.bold,
      color: Color(0xff19532b),
    ),
  );
}

class _DonationCard extends StatelessWidget {
  const _DonationCard({
    required this.donation,
    required this.service,
    required this.session,
    required this.onChanged,
    required this.onRefresh,
  });

  final Donation donation;
  final DonationService service;
  final AuthSession session;
  final Future<void> Function() onChanged;
  final Future<void> Function() onRefresh;

  Future<void> _openDetail(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationDetailScreen(
          id: donation.id,
          service: service,
          session: session,
        ),
      ),
    );
    if (!context.mounted) return;
    if (changed == true) {
      await onChanged();
    } else {
      await onRefresh();
    }
  }

  Future<void> _openClaim(BuildContext context) async {
    final claim = await Navigator.of(context).push<Claim>(
      MaterialPageRoute(
        builder: (_) => KlaimFormScreen(
          donationId: donation.id,
          service: ClaimService(client: session.moduleClient),
        ),
      ),
    );
    if (claim != null && context.mounted) await onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final photo = donation.photoUrl;
    final resolvedPhoto = photo == null || photo.isEmpty
        ? null
        : Uri.parse(ApiConfig.activeUrl).resolve(photo).toString();

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xffe4d8b6), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                _DonationImage(photoUrl: resolvedPhoto),
                Positioned(
                  top: 12,
                  left: 12,
                  child: _StatusChip(
                    label: donation.statusLabel,
                    isAvailable: donation.statusLabel == 'Tersedia',
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donation.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontFamily: 'DonationFredoka',
                      fontWeight: FontWeight.bold,
                      color: Color(0xff19532b),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${donation.portionCount} porsi · ${donation.location}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xff4a5d4f),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xffd42518),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Sebelum ${_formatDateTime(donation.pickupEndsAt)} WIB',
                                style: const TextStyle(
                                  color: Color(0xfff3e8cc),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => _openDetail(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xffffca26),
                          foregroundColor: const Color(0xff0f2e19),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Lihat detail'),
                      ),
                    ],
                  ),
                  if (session.user?['role'] == 'penerima')
                    FilledButton(
                      onPressed:
                          donation.portionCount > 0 &&
                              donation.pickupEndsAt.isAfter(DateTime.now())
                          ? () => _openClaim(context)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xfff86015),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Klaim'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonationImage extends StatelessWidget {
  const _DonationImage({this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: double.infinity,
      height: 112,
      color: const Color(0xffffca26),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        'assets/donasi/illustration.svg',
        width: 120,
        height: 92,
      ),
    );
    if (photoUrl == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: placeholder,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        photoUrl!,
        width: double.infinity,
        height: 112,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.isAvailable});

  final String label;
  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    const foreground = Color(0xff0f2e19);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAvailable ? const Color(0xff9abc04) : const Color(0xfff3e8cc),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}

class _EmptyDonations extends StatelessWidget {
  const _EmptyDonations({required this.onReset});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        children: [
          Container(
            width: 200,
            height: 166,
            decoration: const BoxDecoration(
              color: Color(0xfff3e8cc),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset('assets/donasi/empty.svg'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada donasi di sini',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xff19532b),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Coba ganti lokasi atau waktu, atau lihat semua donasi yang tersedia.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onReset,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xff19532b),
            ),
            child: const Text('Lihat semua donasi'),
          ),
        ],
      ),
    );
  }
}

class _RequestError extends StatelessWidget {
  const _RequestError({required this.onRetry, required this.error});

  final Future<void> Function() onRetry;
  final Object? error;

  String get _message {
    final failure = error;
    if (failure is DonationRequestException &&
        (failure.statusCode == 401 || failure.statusCode == 403)) {
      return 'Sesi atau hak akses tidak tersedia. Silakan login kembali.';
    }
    return 'Periksa koneksi internet dan coba lagi sebentar.';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 64),
            const SizedBox(height: 16),
            const Text('Donasi belum dapat dimuat.'),
            const SizedBox(height: 8),
            Text(_message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => onRetry(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDateTime(DateTime value) {
  final local = value.toUtc().add(const Duration(hours: 7));
  final date =
      '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  final time =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  return '$date, $time';
}
