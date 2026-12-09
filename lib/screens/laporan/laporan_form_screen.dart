import 'package:flutter/material.dart';

import 'laporan.dart';
import 'laporan_widgets.dart';

class LaporanFormScreen extends StatefulWidget {
  const LaporanFormScreen({super.key, required this.service, this.laporan});

  final LaporanService service;
  final Laporan? laporan;

  @override
  State<LaporanFormScreen> createState() => _LaporanFormScreenState();
}

class _LaporanFormScreenState extends State<LaporanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _judulController = TextEditingController(
    text: widget.laporan?.judul ?? '',
  );
  late final _catatanController = TextEditingController(
    text: widget.laporan?.catatan ?? '',
  );
  late DateTime _mulai;
  late DateTime _selesai;

  PratinjauLaporan? _pratinjau;
  String? _error;
  String? _previewError;
  bool _saving = false;
  bool _previewing = false;
  bool _recalculating = false;

  bool get _isEdit => widget.laporan != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _mulai = widget.laporan?.mulai ?? DateTime(now.year, now.month, 1);
    _selesai = widget.laporan?.selesai ?? DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _judulController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool get _periodeValid => !_selesai.isBefore(_mulai);
  bool get _busy => _saving || _previewing || _recalculating;

  Future<void> _pilihTanggal({required bool isStart}) async {
    final initial = isStart ? _mulai : _selesai;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _mulai = picked;
      } else {
        _selesai = picked;
      }
      _pratinjau = null;
      _previewError = null;
      _error = null;
    });
  }

  Future<void> _muatPratinjau() async {
    if (!_periodeValid) {
      setState(() {
        _previewError = 'Tanggal akhir tidak boleh sebelum tanggal mulai.';
      });
      return;
    }
    setState(() {
      _previewing = true;
      _previewError = null;
    });
    try {
      final hasil = await widget.service.pratinjau(
        periodeMulai: _mulai,
        periodeSelesai: _selesai,
      );
      if (!mounted) return;
      setState(() => _pratinjau = hasil);
    } catch (error) {
      if (!mounted) return;
      setState(() => _previewError = pesanLaporan(error));
    } finally {
      if (mounted) setState(() => _previewing = false);
    }
  }

  Future<void> _hitungUlangData() async {
    final target = widget.laporan;
    if (target == null) return;
    setState(() {
      _recalculating = true;
      _error = null;
    });
    try {
      final updated = await widget.service.hitungUlang(target.id);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = pesanLaporan(error));
    } finally {
      if (mounted) setState(() => _recalculating = false);
    }
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_periodeValid) {
      setState(() {
        _error = 'Tanggal akhir tidak boleh sebelum tanggal mulai.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = _isEdit
          ? await widget.service.ubah(
              widget.laporan!.id,
              judul: _judulController.text,
              periodeMulai: _mulai,
              periodeSelesai: _selesai,
              catatan: _catatanController.text,
            )
          : await widget.service.buat(
              judul: _judulController.text,
              periodeMulai: _mulai,
              periodeSelesai: _selesai,
              catatan: _catatanController.text,
            );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = pesanLaporan(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eyebrow = _isEdit
        ? 'LAPORAN \u00b7 ${widget.laporan!.judul.toUpperCase()}'
        : 'LAPORAN';
    return LaporanFrame(
      child: Column(
        children: [
          LaporanSubHeader(title: _isEdit ? 'Edit laporan' : 'Buat laporan'),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Text(
                    eyebrow,
                    style: const TextStyle(
                      fontFamily: 'DonationPoppins',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.4,
                      color: laporanOranye,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isEdit ? 'EDIT LAPORAN' : 'BUAT LAPORAN',
                    style: const TextStyle(
                      fontFamily: 'DonationFredokaOne',
                      fontSize: 28,
                      color: laporanHijau,
                    ),
                  ),
                  if (!_isEdit) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Total dihitung otomatis dari klaim yang sudah diambil pada periode terpilih.',
                      style: TextStyle(
                        fontFamily: 'DonationPoppins',
                        fontSize: 13.5,
                        height: 1.5,
                        color: laporanTeksMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_error != null) ...[
                    _InlineBanner(
                      message: _error!,
                      background: Colors.red.shade50,
                      borderColor: Colors.red.shade200,
                      textColor: Colors.red.shade900,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: laporanBorder, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Judul laporan',
                          style: TextStyle(
                            fontFamily: 'DonationPoppins',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: laporanHijau,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _judulController,
                          maxLength: 160,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Kosongkan untuk memakai nama periode',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: laporanBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: laporanBorder,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: laporanHijau,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _DateInputBox(
                                label: 'Mulai',
                                value: tanggalLaporan(_mulai),
                                onTap: _busy
                                    ? null
                                    : () => _pilihTanggal(isStart: true),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _DateInputBox(
                                label: 'Selesai',
                                value: tanggalLaporan(_selesai),
                                onTap: _busy
                                    ? null
                                    : () => _pilihTanggal(isStart: false),
                              ),
                            ),
                          ],
                        ),
                        if (!_periodeValid)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Tanggal akhir tidak boleh sebelum tanggal mulai.',
                              style: TextStyle(
                                color: laporanMerah,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (_isEdit) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Catatan',
                            style: TextStyle(
                              fontFamily: 'DonationPoppins',
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: laporanHijau,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _catatanController,
                            maxLines: 3,
                            maxLength: 3000,
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Catatan opsional untuk laporan',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.all(14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: laporanBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: laporanBorder,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: laporanHijau,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _InlineBanner(
                            message:
                                'Mengubah periode akan menghitung ulang semua angka di laporan ini.',
                            background: laporanKuning,
                            borderColor: laporanKuning,
                            textColor: laporanHijau,
                            bold: true,
                          ),
                        ] else ...[
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Pratinjau agregasi',
                                  style: TextStyle(
                                    fontFamily: 'DonationFredoka',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: laporanHijau,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _busy ? null : _muatPratinjau,
                                style: TextButton.styleFrom(
                                  backgroundColor: laporanKremCard,
                                  foregroundColor: laporanHijau,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: _previewing
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: laporanHijau,
                                        ),
                                      )
                                    : const Icon(Icons.refresh, size: 16),
                                label: const Text(
                                  'Hitung ulang',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_previewError != null) ...[
                            const SizedBox(height: 10),
                            _InlineBanner(
                              message: _previewError!,
                              background: Colors.red.shade50,
                              borderColor: Colors.red.shade200,
                              textColor: Colors.red.shade900,
                            ),
                          ],
                          const SizedBox(height: 12),
                          LaporanStatTilesRow(
                            totalPorsi: _pratinjau?.totalPorsi,
                            jumlahDonor: _pratinjau?.jumlahDonor,
                            jumlahPenerima: _pratinjau?.jumlahPenerima,
                            compact: true,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _pratinjau == null
                                ? 'Tekan Hitung ulang untuk melihat pratinjau klaim berstatus sudah diambil pada periode ini.'
                                : 'Angka diambil dari ${angkaLaporan(_pratinjau!.jumlahKlaim)} klaim berstatus sudah diambil pada periode ini.',
                            style: const TextStyle(
                              fontFamily: 'DonationPoppins',
                              fontSize: 12,
                              height: 1.4,
                              color: laporanTeksMuted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Catatan (opsional)',
                            style: TextStyle(
                              fontFamily: 'DonationPoppins',
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: laporanHijau,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _catatanController,
                            maxLines: 2,
                            maxLength: 3000,
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Opsional, tampil di detail laporan',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.all(12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: laporanBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: laporanBorder,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: _busy ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: laporanHijau,
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          side: const BorderSide(color: laporanHijau, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'DonationPoppins',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy ? null : _simpan,
                          style: FilledButton.styleFrom(
                            backgroundColor: laporanOranye,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'DonationPoppins',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isEdit
                                      ? 'Simpan perubahan'
                                      : 'Simpan laporan',
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: _busy ? null : _hitungUlangData,
                        style: TextButton.styleFrom(
                          backgroundColor: laporanKremCard,
                          foregroundColor: laporanHijau,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'DonationPoppins',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        icon: _recalculating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: laporanHijau,
                                ),
                              )
                            : const Icon(Icons.refresh, size: 18),
                        label: const Text('Hitung ulang data'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateInputBox extends StatelessWidget {
  const _DateInputBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'DonationPoppins',
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: laporanHijau,
        ),
      ),
      const SizedBox(height: 8),
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: laporanBorder, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'DonationPoppins',
                    fontSize: 13.5,
                    color: laporanHijau,
                  ),
                ),
              ),
              const Icon(
                Icons.calendar_today_outlined,
                size: 17,
                color: laporanTeksMuted,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _InlineBanner extends StatelessWidget {
  const _InlineBanner({
    required this.message,
    required this.background,
    required this.borderColor,
    required this.textColor,
    this.bold = false,
  });

  final String message;
  final Color background;
  final Color borderColor;
  final Color textColor;
  final bool bold;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: borderColor),
    ),
    child: Text(
      message,
      style: TextStyle(
        fontFamily: 'DonationPoppins',
        fontSize: 13,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        color: textColor,
      ),
    ),
  );
}
