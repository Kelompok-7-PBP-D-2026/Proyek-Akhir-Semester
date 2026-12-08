import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/donasi/donation_form_input.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/klaim/claim_service.dart';

/// Opt-in only: uses the isolated local test server and disposable local accounts.
void main() {
  test(
    'local Django session supports donor CRUD and rejects another donor',
    () async {
      final base = Uri.parse('http://127.0.0.1:18797');
      final endpoint = base.resolve('/donasi/api/donasi/');
      final owner = AuthSession(client: http.Client(), baseUrl: base);
      final other = AuthSession(client: http.Client(), baseUrl: base);
      final recipient = AuthSession(client: http.Client(), baseUrl: base);
      final claims = ClaimService(
        client: _LocalClaimClient(recipient.moduleClient, base),
      );
      final service = DonationService(
        client: owner.moduleClient,
        endpoint: endpoint,
      );
      final otherService = DonationService(
        client: other.moduleClient,
        endpoint: endpoint,
      );
      int? id;
      try {
        await owner.login('local_donasi_owner', 'local-only-test');
        await other.login('local_donasi_other', 'local-only-test');
        await recipient.login('local_donasi_recipient', 'local-only-test');
        expect(owner.user?['role'], 'donor');
        final now = DateTime.now().toUtc();
        final photo = await File('assets/donasi/logo.png').readAsBytes();
        DonationFormInput input(String name, {bool withPhoto = false}) =>
            DonationFormInput(
              name: name,
              portions: 4,
              location: 'Venue Uji Lokal',
              start: now.add(const Duration(hours: 1)),
              end: now.add(const Duration(hours: 3)),
              note: 'Uji lokal',
              photo: withPhoto ? photo : null,
              photoName: withPhoto ? 'uji.png' : null,
            );
        final created = await service.create(
          input('Donasi integrasi lokal', withPhoto: true),
        );
        id = created.id;
        expect(created.canEdit, true);
        expect(created.photoUrl, isNotNull);
        // Halaman web PTS harus menampilkan data yang baru dikirim Flutter.
        final webDetail = await http.get(base.resolve('/donasi/$id/'));
        expect(webDetail.statusCode, 200);
        expect(webDetail.body, contains('Donasi integrasi lokal'));
        final imageResponse = await http.get(base.resolve(created.photoUrl!));
        expect(imageResponse.statusCode, 200);
        expect(imageResponse.bodyBytes.take(4).toList(), [137, 80, 78, 71]);
        // Klaim memakai client sebenarnya, tetapi diarahkan ke server lokal terisolasi.
        final form = await claims.fetchFormInfo(id);
        expect(form.donationId, id);
        expect(form.canClaim, true);
        expect(form.slots, isNotEmpty);
        final claim = await claims.createClaim(
          donationId: id,
          portions: 1,
          pickupTime: form.slots.first.value,
        );
        expect(claim.donationId, id);
        final afterClaim = await service.fetchDetail(id);
        expect(afterClaim.portionCount, 3);
        expect(afterClaim.claimedPortions, 1);
        await claims.cancelClaim(claim.id);
        final afterCancel = await service.fetchDetail(id);
        expect(afterCancel.portionCount, 4);
        expect(afterCancel.claimedPortions, 0);
        expect(
          (await service.fetchDonations(mine: true)).items
              .any((item) => item.id == id),
          true,
        );
        expect(
          (await service.update(id, input('Donasi lokal diedit'))).name,
          'Donasi lokal diedit',
        );
        final updatedWebDetail = await http.get(base.resolve('/donasi/$id/'));
        expect(updatedWebDetail.statusCode, 200);
        expect(updatedWebDetail.body, contains('Donasi lokal diedit'));
        await expectLater(
          otherService.delete(id),
          throwsA(
            isA<DonationWriteException>().having(
              (e) => e.statusCode,
              'status',
              403,
            ),
          ),
        );
        final deletedId = id;
        await service.delete(deletedId);
        id = null;
        final deletedWebDetail = await http.get(
          base.resolve('/donasi/$deletedId/'),
        );
        expect(deletedWebDetail.statusCode, 404);
        await owner.logout();
        await other.logout();
        await recipient.logout();
      } finally {
        if (id != null) await service.delete(id);
      }
    },
    skip: Platform.environment['DONASI_RUN_LOCAL_TEST'] == '1' ? false : 'Hanya untuk backend dan akun uji lokal yang disiapkan secara terpisah.',
  );
}

/// Mengalihkan request Klaim ke server uji, tanpa mengubah kode modul teman.
class _LocalClaimClient extends http.BaseClient {
  _LocalClaimClient(this.client, this.base);
  final http.Client client;
  final Uri base;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final source = request as http.Request;
    final localUri = source.url.replace(
      scheme: base.scheme,
      host: base.host,
      port: base.port,
    );
    final localRequest = http.Request(source.method, localUri)
      ..headers.addAll(source.headers)
      ..bodyBytes = source.bodyBytes;
    return client.send(localRequest);
  }
}
