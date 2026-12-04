import 'dart:async';

import 'package:flutter/foundation.dart';

import 'donation_service.dart';

enum DonationLoadState { initial, loading, success, error }

class DonationController extends ChangeNotifier {
  DonationController(this.service);

  final DonationService service;
  DonationLoadState state = DonationLoadState.initial;
  DonationPage? page;
  Object? error;
  String query = '';
  String location = '';
  String time = '';
  String status = '';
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
      );
      if (_disposed || requestId != _requestId) return;
      page = result;
      state = DonationLoadState.success;
    } catch (exception) {
      if (_disposed || requestId != _requestId) return;
      error = exception;
      state = DonationLoadState.error;
    }
    notifyListeners();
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
