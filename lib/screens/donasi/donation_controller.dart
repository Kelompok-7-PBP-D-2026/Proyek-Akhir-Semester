// PENGATUR STATE DAFTAR DONASI
// Menghubungkan halaman daftar dengan DonationService dan cache. Halaman memanggil
// load/search/setFilters; notifyListeners memberi tahu Consumer agar UI dibangun ulang.
// Controller ini mengurus daftar; detail/form memakai service lewat alurnya sendiri.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'donation_cache.dart';
import 'donation_service.dart';

// Empat keadaan tampilan: belum memuat, sedang memuat, berhasil, atau gagal.
enum DonationLoadState { initial, loading, success, error }

class DonationController extends ChangeNotifier {
  DonationController(this.service, {this.cache});

  // Simpan dependensi dan state yang dibaca UI. Filter disimpan agar refresh
  // mengulang permintaan yang sama. isCached menandai hasil yang mungkin sudah basi.
  final DonationService service;
  final DonationCache? cache;
  DonationLoadState state = DonationLoadState.initial;
  DonationPage? page;
  Object? error;
  bool isCached = false;
  String query = '';
  String location = '';
  String time = '';
  String status = '';
  bool mine = false;
  // Timer menunda pencarian; requestId menolak hasil request lama; disposed
  // mencegah notifikasi setelah controller dilepas dari halaman.
  Timer? _debounce;
  int _requestId = 0;
  bool _disposed = false;

  // Alur utama: tampilkan loading -> GET ke service -> simpan hasil/error -> beri
  // notifikasi. await menunggu jaringan tanpa memblokir interaksi Flutter.
  Future<void> load() async {
    // ID mencegah respons pencarian lama menimpa hasil permintaan terbaru.
    final requestId = ++_requestId;
    state = DonationLoadState.loading;
    error = null;
    notifyListeners();
    try {
      final result = await service.fetchDonations(
        query: query,
        location: location,
        time: time,
        status: status,
        mine: mine,
      );
      if (_disposed || requestId != _requestId) return;
      // Hanya respons paling baru yang boleh memperbarui daftar. Hasil sukses berasal
      // dari server, jadi tanda cache dimatikan.
      page = result;
      isCached = false;
      state = DonationLoadState.success;
      if (_unfiltered && cache != null) {
        // Kegagalan penyimpanan tidak boleh menggagalkan respons server.
        try {
          await cache!.write(result);
        } catch (_) {}
      }
    } catch (exception) {
      if (_disposed || requestId != _requestId) return;
      // Fallback hanya untuk daftar publik tanpa filter dan kegagalan jaringan/server.
      DonationPage? cached;
      if (_unfiltered &&
          cache != null &&
          (exception is http.ClientException ||
              exception is TimeoutException ||
              (exception is DonationRequestException &&
                  exception.statusCode >= 500))) {
        try {
          cached = await cache!.read();
        } catch (_) {}
      }
      if (_disposed || requestId != _requestId) return;
      // Cache yang valid tetap dapat ditampilkan dengan peringatan. Jika cache tidak
      // bisa dipakai, simpan error agar halaman menawarkan tombol Coba lagi.
      if (cached != null) {
        page = cached;
        isCached = true;
        state = DonationLoadState.success;
      } else {
        error = exception;
        isCached = false;
        state = DonationLoadState.error;
      }
    }
    if (_disposed || requestId != _requestId) return;
    notifyListeners();
  }

  // Cache dibatasi pada daftar publik polos agar hasil filter/pribadi tidak
  // tertukar dengan daftar umum yang pernah disimpan.
  bool get _unfiltered =>
      !mine &&
      query.isEmpty &&
      location.isEmpty &&
      time.isEmpty &&
      status.isEmpty;

  // Ganti daftar publik/pribadi. Batalkan timer pencarian dan langsung muat ulang
  // karena ini aksi pilihan tab, bukan ketikan yang perlu ditunda.
  void setMine(bool value) {
    if (mine == value) return;
    mine = value;
    _debounce?.cancel();
    load();
  }

  // Rapikan teks pencarian, lalu jadwalkan request setelah jeda mengetik.
  void search(String value) {
    query = value.trim();
    _scheduleSearch();
  }

  // Varian pencarian lokasi berbasis teks; menggunakan debounce yang sama.
  void searchLocation(String value) {
    location = value.trim();
    _scheduleSearch();
  }

  // Debounce menunggu pengguna berhenti mengetik sebelum mengirim request.
  void _scheduleSearch() {
    _debounce?.cancel();
    // Invalidate an in-flight request before the next debounce completes.
    // Walau timer belum selesai, respons pencarian sebelumnya sudah dianggap usang.
    _requestId++;
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  // Ganti hanya filter yang diberikan; null mempertahankan nilai lama dan string
  // kosong menghapus filter. Pilihan dropdown/chip langsung dimuat ke server.
  void setFilters({String? location, String? time, String? status}) {
    this.location = location ?? this.location;
    this.time = time ?? this.time;
    this.status = status ?? this.status;
    _debounce?.cancel();
    load();
  }

  @override
  // Tandai controller sudah tidak aktif dan hentikan timer agar tidak ada
  // callback/notifikasi yang masih mencoba memperbarui halaman tertutup.
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
