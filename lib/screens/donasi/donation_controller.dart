import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'donation_cache.dart';
import 'donation_service.dart';

enum DonationLoadState { initial, loading, success, error }

class DonationController extends ChangeNotifier {
  DonationController(this.service, {this.cache});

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
  Timer? _debounce;
  int _requestId = 0;
  bool _disposed = false;

  Future<void> load() async {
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

  bool get _unfiltered =>
      !mine &&
      query.isEmpty &&
      location.isEmpty &&
      time.isEmpty &&
      status.isEmpty;

  void setMine(bool value) {
    if (mine == value) return;
    mine = value;
    _debounce?.cancel();
    load();
  }

  void search(String value) {
    query = value.trim();
    _scheduleSearch();
  }

  void searchLocation(String value) {
    location = value.trim();
    _scheduleSearch();
  }

  void _scheduleSearch() {
    _debounce?.cancel();
    // Invalidate an in-flight request before the next debounce completes.
    _requestId++;
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  void setFilters({String? location, String? time, String? status}) {
    this.location = location ?? this.location;
    this.time = time ?? this.time;
    this.status = status ?? this.status;
    _debounce?.cancel();
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
