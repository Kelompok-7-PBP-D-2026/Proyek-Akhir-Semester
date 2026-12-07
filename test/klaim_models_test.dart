import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim.dart';

import 'klaim_test_support.dart';

void main() {
  group('Claim.fromJson', () {
    test('membaca semua field respons detail', () {
      final claim = Claim.fromJson(
        claimJson(id: 7, venue: {'lat': -6.3645, 'lng': 106.8287}),
      );

      expect(claim.id, 7);
      expect(claim.donationId, 7);
      expect(claim.foodName, 'Nasi ayam bakar box');
      expect(claim.donorName, 'BEM Fasilkom UI');
      expect(claim.pickupLocation, 'Lobi Gedung A');
      expect(claim.portions, 2);
      expect(claim.pickupCode, 'MBG-7K2Q');
      expect(claim.status, 'pending');
      expect(claim.statusLabel, 'Menunggu');
      expect(claim.canCancel, isTrue);
      expect(claim.pickupTime, isNotNull);
      expect(claim.expiresAt, isNotNull);
      expect(claim.timeline, hasLength(2));
      expect(claim.timeline.first.state, 'done');
      expect(claim.timeline.last.state, 'pending');
      expect(claim.location!.lat, -6.3645);
      expect(claim.location!.lng, 106.8287);
    });

    test('memakai nilai bawaan yang aman bila field tidak ada', () {
      final claim = Claim.fromJson({});

      expect(claim.id, 0);
      expect(claim.foodName, 'Klaim');
      expect(claim.portions, 0);
      expect(claim.pickupCode, '');
      expect(claim.pickupTime, isNull);
      expect(claim.canCancel, isFalse);
      expect(claim.timeline, isEmpty);
      expect(claim.location, isNull);
    });

    test('lokasi diabaikan bila koordinat tidak lengkap', () {
      expect(
        Claim.fromJson({
          'location': {'lat': -6.3},
        }).location,
        isNull,
      );
      expect(Claim.fromJson({'location': 'x'}).location, isNull);
    });

    test('entri timeline yang rusak dilewati', () {
      final claim = Claim.fromJson({
        'timeline': [
          'bukan map',
          {'label': 'Klaim dikirim', 'caption': '16 Okt', 'state': 'done'},
        ],
      });

      expect(claim.timeline, hasLength(1));
      expect(claim.timeline.single.label, 'Klaim dikirim');
    });

    test('state timeline bawaannya pending', () {
      expect(TimelineStep.fromJson({'label': 'A'}).state, 'pending');
    });

    test('tanggal dibaca dengan benar', () {
      final claim = Claim.fromJson({'pickup_time': '2026-10-16T07:00:00Z'});

      expect(claim.pickupTime!.toUtc(), DateTime.utc(2026, 10, 16, 7));
      expect(
        Claim.fromJson({'pickup_time': 'bukan tanggal'}).pickupTime,
        isNull,
      );
    });
  });

  group('IncomingClaim.fromJson', () {
    test('membaca klaim masuk milik donor', () {
      final claim = IncomingClaim.fromJson(
        incomingJson(id: 3, recipient: 'Dimas Pratama'),
      );

      expect(claim.id, 3);
      expect(claim.recipientName, 'Dimas Pratama');
      expect(claim.recipientLabel, 'Dimas Pratama (2506 xxxx)');
      expect(claim.portions, 2);
      expect(claim.status, 'pending');
      expect(claim.canVerify, isTrue);
    });

    test('klaim yang sudah selesai tidak bisa diverifikasi', () {
      final claim = IncomingClaim.fromJson(incomingJson(status: 'picked_up'));

      expect(claim.canVerify, isFalse);
      expect(claim.statusLabel, 'Sudah diambil');
    });
  });

  group('ClaimFormInfo.fromJson', () {
    test('membaca stok, batas, dan slot', () {
      final info = ClaimFormInfo.fromJson(formInfoJson());

      expect(info.canClaim, isTrue);
      expect(info.blocker, isNull);
      expect(info.donationId, 1);
      expect(info.foodName, 'Nasi ayam bakar box');
      expect(info.availablePortions, 26);
      expect(info.maxPortions, 3);
      expect(info.noteMaxLength, 140);
      expect(info.graceMinutes, 30);
      expect(info.slots, hasLength(2));
      expect(info.slots.first.label, '7 Des 2026, 15.00');
      expect(info.pickupDeadline, isNotNull);
    });

    test('membaca alasan klaim ditolak', () {
      final info = ClaimFormInfo.fromJson(
        formInfoJson(canClaim: false, blocker: 'Porsi donasi ini sudah habis.'),
      );

      expect(info.canClaim, isFalse);
      expect(info.blocker, 'Porsi donasi ini sudah habis.');
      expect(info.slots, isEmpty);
    });

    test('tidak error bila bagian donation tidak ada', () {
      final info = ClaimFormInfo.fromJson({'can_claim': false, 'blocker': 'x'});

      expect(info.foodName, '');
      expect(info.availablePortions, 0);
      expect(info.slots, isEmpty);
    });
  });

  group('ClaimStats.fromJson', () {
    test('membaca tiga angka ringkasan', () {
      final stats = ClaimStats.fromJson({
        'waiting': 2,
        'picked_up': 1,
        'not_picked': 4,
      });

      expect(stats.waiting, 2);
      expect(stats.pickedUp, 1);
      expect(stats.notPicked, 4);
    });

    test('angka yang hilang dianggap nol', () {
      final stats = ClaimStats.fromJson({});

      expect(stats.waiting, 0);
      expect(stats.pickedUp, 0);
      expect(stats.notPicked, 0);
    });
  });
}
