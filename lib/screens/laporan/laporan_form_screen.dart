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
  Widget build(BuildContext context) => LaporanFrame(
    title: _isEdit ? 'Edit Laporan' : 'Buat Laporan',
    child: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null) ...[
            _InlineAlert(message: _error!, isError: true),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _judulController,
            maxLength: 160,
            decoration: const InputDecoration(
              labelText: 'Judul laporan',
              hintText: 'Kosongkan untuk memakai nama periode otomatis',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DateFieldTile(
                  label: 'Periode mulai',
                  value: tanggalLaporan(_mulai),
                  onTap: _saving ? null : () => _pilihTanggal(isStart: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateFieldTile(
                  label: 'Periode selesai',
                  value: tanggalLaporan(_selesai),
                  onTap: _saving ? null : () => _pilihTanggal(isStart: false),
                ),
              ),
            ],
          ),
          if (!_periodeValid)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Tanggal akhir tidak boleh sebelum tanggal mulai.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _catatanController,
            maxLines: 3,
            maxLength: 3000,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk laporan',
              hintText: 'Opsional, tampil di detail dan ekspor PDF',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: (_saving || _previewing) ? null : _muatPratinjau,
            icon: _previewing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.visibility_outlined),
            label: const Text('Pratinjau dampak'),
          ),
          if (_previewError != null) ...[
            const SizedBox(height: 12),
            _InlineAlert(message: _previewError!, isError: true),
          ],
          if (_pratinjau != null) ...[
            const SizedBox(height: 12),
            Text(
              'Pratinjau agregasi klaim',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LaporanMetricsCard(
              totalPorsi: _pratinjau!.totalPorsi,
              jumlahDonor: _pratinjau!.jumlahDonor,
              jumlahPenerima: _pratinjau!.jumlahPenerima,
              jumlahKlaim: _pratinjau!.jumlahKlaim,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _simpan,
            style: FilledButton.styleFrom(
              backgroundColor: laporanHijau,
              padding: const EdgeInsets.symmetric(vertical: 14),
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
                : Text(_isEdit ? 'Simpan perubahan' : 'Buat & hitung laporan'),
          ),
        ],
      ),
    ),
  );
}

class _DateFieldTile extends StatelessWidget {
  const _DateFieldTile({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: const Icon(Icons.calendar_today, size: 18),
      ),
      child: Text(value),
    ),
  );
}

class _InlineAlert extends StatelessWidget {
  const _InlineAlert({required this.message, this.isError = false});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isError ? Colors.red.shade50 : Colors.green.shade50,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: isError ? Colors.red.shade200 : Colors.green.shade200,
      ),
    ),
    child: Text(
      message,
      style: TextStyle(
        color: isError ? Colors.red.shade900 : laporanHijau,
      ),
    ),
  );
}
