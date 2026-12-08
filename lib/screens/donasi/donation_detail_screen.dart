// HALAMAN DETAIL DONASI
// Alur baca: ID -> service.fetchDetail -> FutureBuilder -> data porsi/donor/waktu.
// Aksi donor pemilik: edit atau konfirmasi hapus; penerima dapat membuka form Klaim.
// Hapus membaca ulang jumlah klaim aktif sebelum konfirmasi, lalu DELETE setelah
// disetujui. Backend menghapus donasi dan klaim terkait secara atomik.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/api_config.dart';
import '../../auth/auth_session.dart';
import 'donation.dart';
import 'donation_form_screen.dart';
import 'donation_service.dart';

import '../klaim/claim_service.dart';
import '../klaim/klaim.dart';
import '../klaim/klaim_form_screen.dart';

// Menerima ID objek dan service; data rinci diambil server, bukan hanya salinan kartu.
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
  // Future menyimpan satu proses pengambilan detail. _busy mencegah aksi ganda;
  // sesi yang sama dipakai oleh Donasi dan modul Klaim.
  late Future<Donation> _future;
  late final AuthSession _session;
  bool _busy = false;

  @override
  // Daftarkan listener sesi dan mulai GET sekali ketika halaman dibuka.
  void initState() {
    super.initState();
    _session = widget.session ?? sharedSession;
    _session.addListener(_onSessionChanged);
    _future = widget.service.fetchDetail(widget.id);
  }

  // Perubahan akun/sesi perlu memuat detail ulang karena canEdit dapat berubah.
  void _onSessionChanged() {
    if (mounted) {
      setState(() {
        _future = widget.service.fetchDetail(widget.id);
      });
    }
  }

  @override
  // Hapus listener yang dipasang halaman agar sesi tidak memanggil layar tertutup.
  void dispose() {
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }

  // Form yang sama dipakai untuk edit; callback menentukan operasi PATCH.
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

  // Konfirmasi dulu sebelum DELETE, lalu kembalikan true agar daftar diperbarui.
  Future<void> _delete(Donation donation) async {
    // Tahap 1: blokir ketukan berulang sambil membaca detail terbaru. Jumlah klaim
    // harus diketahui; null tidak boleh dianggap 0 karena bisa menyesatkan konfirmasi.
    if (_busy) return;
    setState(() => _busy = true);
    late final Donation latest;
    try {
      // Ambil jumlah klaim terbaru sebelum pengguna meninjau konfirmasi.
      latest = await widget.service.fetchDetail(donation.id);
      if (latest.activeClaimCount == null) {
        throw const FormatException('Jumlah klaim belum tersedia.');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Informasi klaim belum dapat dimuat. Coba lagi.'),
          ),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    // Tahap 2: bottom sheet hanya mengumpulkan pilihan. Batal mengembalikan false;
    // menutup sheet tanpa memilih juga tidak mengirim DELETE.
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xffe4d8b6),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 12),
              Image.asset(
                'assets/donasi/delete_illustration.png',
                width: 122,
                height: 88,
                fit: BoxFit.cover,
              ),
              const SizedBox(height: 12),
              const Text(
                'Hapus donasi ini?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'DonationFredokaOne',
                  fontSize: 24,
                  fontWeight: FontWeight.normal,
                  color: Color(0xff19532b),
                ),
              ),
              const SizedBox(height: 12),
              // Nama dan jumlah peringatan berasal dari respons terbaru. Jumlah aktif
              // berarti banyak klaim pending, bukan total porsinya atau jumlah seluruh riwayat.
              Text(
                '"${latest.name}" akan hilang dari daftar dan tidak bisa dikembalikan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'DonationPoppins',
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xff4a5d4f),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Ada ${latest.activeClaimCount} klaim aktif yang ikut dibatalkan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'DonationPoppins',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xffd42518),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xff19532b),
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        side: const BorderSide(
                          color: Color(0xff19532b),
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xffd42518),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                          fontFamily: 'DonationPoppins',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        foregroundColor: const Color(0xfff3e8cc),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Ya, hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    // Tahap 3: hanya persetujuan true yang mengirim DELETE. Backend memeriksa
    // kepemilikan lagi; berhasil -> pop(true), gagal -> tetap tampil dan beri pesan.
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

  // Form milik modul Klaim menerima ID donasi dan sesi HTTP yang sama.
  Future<void> _claim(Donation donation) async {
    final claim = await Navigator.of(context).push<Claim>(
      MaterialPageRoute(
        builder: (_) => KlaimFormScreen(
          donationId: donation.id,
          service: ClaimService(client: _session.moduleClient),
        ),
      ),
    );
    if (claim != null && mounted) _retry();
  }

  // Ganti Future agar FutureBuilder menjalankan siklus loading/error/data yang baru.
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
        // FutureBuilder memisahkan tampilan loading, error, dan data detail.
        body: FutureBuilder<Donation>(
          future: _future,
          builder: (context, snapshot) {
            // FutureBuilder membedakan masih menunggu, gagal, dan detail berhasil.
            // requireData baru dibaca setelah kondisi gagal/menunggu selesai diperiksa.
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
            return Column(
              children: [
                Expanded(
                  child: Center(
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
                                          errorBuilder: (_, _, _) =>
                                              placeholder,
                                        ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _DetailBadge(
                                      donation.statusLabel,
                                      const Color(0xff9abc04),
                                      const Color(0xff0f2e19),
                                    ),
                                    _DetailBadge(
                                      'Sebelum ${_wib(donation.pickupEndsAt)}',
                                      const Color(0xffd42518),
                                      const Color(0xfff3e8cc),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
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
                          // Tiga kartu menampilkan total saat ini, stok tersisa, dan porsi pending/diambil
                          // yang dihitung server. Nilai tidak tersedia ditandai, bukan dibuat-buat.
                          const Text(
                            'Informasi porsi',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff19532b),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _PortionCard(
                                  value: donation.totalPortions,
                                  label: 'porsi total',
                                  background: Colors.white,
                                  foreground: const Color(0xff19532b),
                                  outlined: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PortionCard(
                                  value: donation.portionCount,
                                  label: 'porsi tersisa',
                                  background: const Color(0xff19532b),
                                  foreground: const Color(0xfff3e8cc),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PortionCard(
                                  value: donation.claimedPortions,
                                  label: 'porsi diklaim',
                                  background: const Color(0xffffca26),
                                  foreground: const Color(0xff19532b),
                                ),
                              ),
                            ],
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
                          const SizedBox(height: 14),
                          _Panel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'DONOR',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                    color: Color(0xff19532b),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      backgroundColor: Color(0xffffca26),
                                      foregroundColor: Color(0xff19532b),
                                      child: Icon(Icons.person_outline),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            donation.donorName?.isNotEmpty ==
                                                    true
                                                ? donation.donorName!
                                                : 'Informasi donor belum tersedia',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xff19532b),
                                            ),
                                          ),
                                          if (donation.donorType?.isNotEmpty ==
                                              true)
                                            Text(donation.donorType!),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Aksi tetap di bawah sementara isi detail dapat digulir. Role/canEdit
                // mengatur visibilitas; API tetap memeriksa izin saat edit/hapus/claim dikirim.
                if ((_session.user?['role'] == 'donor' && donation.canEdit) ||
                    _session.user?['role'] == 'penerima')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xffe4d8b6), width: 1.5),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_session.user?['role'] == 'penerima') ...[
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: FilledButton(
                                    onPressed:
                                        donation.portionCount > 0 &&
                                            donation.pickupEndsAt.isAfter(
                                              DateTime.now(),
                                            )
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : () => _delete(donation),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xffd42518,
                                          ),
                                          foregroundColor: const Color(
                                            0xfff3e8cc,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(Icons.delete_outline),
                                        label: const Text('Hapus'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : () => _edit(donation),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xff19532b,
                                          ),
                                          foregroundColor: const Color(
                                            0xfff3e8cc,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(Icons.edit_outlined),
                                        label: const Text('Edit donasi'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Kartu nilai porsi; null ditampilkan sebagai tanda belum tersedia, berbeda dari 0.
class _PortionCard extends StatelessWidget {
  const _PortionCard({
    required this.value,
    required this.label,
    required this.background,
    required this.foreground,
    this.outlined = false,
  });
  final int? value;
  final String label;
  final Color background;
  final Color foreground;
  final bool outlined;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 100),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
      border: outlined
          ? Border.all(color: const Color(0xffe4d8b6), width: 1.5)
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value?.toString() ?? '—',
          style: TextStyle(
            fontFamily: 'DonationFredoka',
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: foreground,
          ),
        ),
        Text(label, style: TextStyle(color: foreground, fontSize: 12)),
      ],
    ),
  );
}

// Badge status atau batas waktu dengan warna yang dikirim pemanggil.
class _DetailBadge extends StatelessWidget {
  const _DetailBadge(this.text, this.background, this.foreground);
  final String text;
  final Color background;
  final Color foreground;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: foreground,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

// Wadah putih membulat untuk mengelompokkan informasi yang saling berkaitan.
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

// Satu pasangan label dan nilai; Expanded memberi teks ruang untuk membungkus.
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

// Seluruh tanggal pada detail ditampilkan sebagai WIB dengan konversi UTC+7.
String _wib(DateTime value) {
  final date = value.toUtc().add(const Duration(hours: 7));
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}, ${two(date.hour)}:${two(date.minute)} WIB';
}
