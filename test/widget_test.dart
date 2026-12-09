import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/main.dart';
import 'package:mbg_mobile/screens/klaim/klaim_form_screen.dart';
import 'package:mbg_mobile/screens/profil/profil_screen.dart';
import 'package:mbg_mobile/screens/profil/register_screen.dart';

void main() {
  for (final role in ['donor', 'penerima']) {
    testWidgets('Cara Kerja uses the Figma typography for $role', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = AuthSession(
        client: MockClient((_) async => http.Response('[]', 200)),
      )..user = {'username': 'Rindu', 'role': role};
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MainNavigation(session: session),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text(
        role == 'donor' ? '1. TITIPKAN MAKANAN' : '1. CARI MAKANAN',
      );
      await tester.scrollUntilVisible(
        title,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final titleWidget = tester.widget<Text>(title);
      expect(titleWidget.style!.fontFamily, 'DonationPoppins');
      expect(titleWidget.style!.fontWeight, FontWeight.w900);
      expect(titleWidget.style!.fontSize, 13);
      expect(titleWidget.style!.color, const Color(0xff19532b));
      final description = find.text(
        role == 'donor'
            ? 'Isi nama makanan, jumlah porsi, lokasi, dan jam kedaluwarsa.'
            : 'Lihat donasi yang tersedia.',
      );
      final bodyWidget = tester.widget<Text>(description);
      expect(bodyWidget.style!.fontFamily, 'DonationPoppins');
      expect(bodyWidget.style!.fontWeight, FontWeight.w500);
      expect(bodyWidget.style!.color, const Color(0xff4a5d4f));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('donor contribution uses real counts and all claim pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final pages = <int>[];
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/donasi/api/donasi/')) {
          return http.Response(
            '[{"id":1,"nama":"Nasi","jumlah_porsi":2,"lokasi":"UI","waktu_tersedia":"2026-12-01T00:00:00Z","waktu_akhir_pengambilan":"2027-12-01T00:00:00Z"}]',
            200,
          );
        }
        if (request.url.path.endsWith('/incoming/stats/')) {
          return http.Response(
            '{"waiting":2,"picked_up":2,"not_picked":0}',
            200,
          );
        }
        if (request.url.path.endsWith('/incoming/')) {
          expect(request.url.queryParameters['status'], 'picked_up');
          final page = int.parse(request.url.queryParameters['page']!);
          pages.add(page);
          return http.Response(
            page == 1
                ? '{"count":2,"next":"page2","results":[{"id":1,"portions":3}]}'
                : '{"count":2,"next":null,"results":[{"id":2,"portions":4}]}',
            200,
          );
        }
        return http.Response('[]', 200);
      }),
    )..user = {'username': 'Rindu', 'role': 'donor'};
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('porsi tersalurkan'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('donasi dibagikan'), findsOneWidget);
    expect(find.text('porsi tersalurkan'), findsOneWidget);
    expect(find.text('klaim selesai'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(pages, [1, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('donor active donation shows real claimed progress', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/donasi/api/donasi/')) {
          return http.Response(
            '[{"id":7,"nama":"Nasi uji","jumlah_porsi":3,"total_porsi":10,"porsi_diklaim":7,"lokasi":"UI","waktu_tersedia":"2027-01-01T00:00:00Z","waktu_akhir_pengambilan":"2099-01-01T00:00:00Z","status_tampilan":"Tersedia"},{"id":8,"nama":"Roti uji","jumlah_porsi":2,"lokasi":"UI","waktu_tersedia":"2027-01-01T00:00:00Z","waktu_akhir_pengambilan":"2099-01-01T00:00:00Z","status_tampilan":"Tersedia"}]',
            200,
          );
        }
        if (request.url.path.endsWith('/incoming/stats/')) {
          return http.Response(
            '{"waiting":0,"picked_up":0,"not_picked":0}',
            200,
          );
        }
        if (request.url.path.endsWith('/incoming/')) {
          return http.Response('{"count":0,"next":null,"results":[]}', 200);
        }
        return http.Response('[]', 200);
      }),
    )..user = {'username': 'Rindu', 'role': 'donor'};
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('3 dari 10 porsi tersisa'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, closeTo(0.7, 0.001));
    expect(find.textContaining('2 porsi tersisa'), findsOneWidget);
    expect(find.text('Bar oranye = porsi yang sudah diklaim.'), findsOneWidget);
  });

  testWidgets('recipient home food card opens the claim form directly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/donasi/api/donasi/')) {
          return http.Response(
            '[{"id":7,"nama":"Nasi uji","jumlah_porsi":3,"lokasi":"UI","waktu_tersedia":"2027-01-01T00:00:00Z","waktu_akhir_pengambilan":"2099-01-01T00:00:00Z","status_tampilan":"Tersedia"}]',
            200,
          );
        }
        if (request.url.path.endsWith('/klaim/api/claim/')) {
          return http.Response('{"count":0,"next":null,"results":[]}', 200);
        }
        return http.Response('{}', 200);
      }),
    )..user = {'username': 'Rindu', 'role': 'penerima'};
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Nasi uji'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nasi uji'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<KlaimFormScreen>(find.byType(KlaimFormScreen)).donationId,
      7,
    );
  });

  testWidgets('home marquee moves and responds to a horizontal drag', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession(
      client: MockClient((_) async => http.Response('[]', 200)),
    )..user = {'username': 'Rindu', 'role': 'donor'};
    await tester.pumpWidget(
      MaterialApp(home: MainNavigation(session: session)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    final marquee = find.byKey(const ValueKey('home_marquee')).first;
    await tester.ensureVisible(marquee);
    await tester.pump();
    final text = find
        .descendant(of: marquee, matching: find.text('MAKANAN BERLEBIH GRATIS'))
        .first;
    final before = tester.getTopLeft(text).dx;
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(text).dx, lessThan(before));
    final beforeDrag = tester.getTopLeft(text).dx;
    await tester.drag(marquee, const Offset(40, 0));
    await tester.pump();
    expect(tester.getTopLeft(text).dx, isNot(beforeDrag));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('successful registration returns from landing to home', (
    tester,
  ) async {
    var registered = false;
    final session = AuthSession(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/csrf/':
            return http.Response('{"csrfToken":"token"}', 200);
          case '/api/auth/register/':
            registered = true;
            return http.Response('{}', 201);
          case '/api/auth/me/':
            return registered
                ? http.Response('{"username":"Rindu","role":"penerima"}', 200)
                : http.Response('{}', 401);
          default:
            return http.Response('[]', 200);
        }
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Buat Akun'));
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();
    expect(registered, isTrue);
    expect(find.text('Halo, Rindu!'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landing opens registration and login before showing home', (
    tester,
  ) async {
    var loggedIn = false;
    final session = AuthSession(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/csrf/':
            return http.Response('{"csrfToken":"token"}', 200);
          case '/api/auth/login/':
            loggedIn = true;
            return http.Response('{}', 200);
          case '/api/auth/me/':
            return loggedIn
                ? http.Response('{"username":"Rindu","role":"donor"}', 200)
                : http.Response('{}', 401);
          case '/api/auth/logout/':
            loggedIn = false;
            return http.Response('{}', 200);
          default:
            return http.Response('[]', 200);
        }
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SELAMATKAN MAKANAN DARI SISA ACARA'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('username')), 'Rindu');
    await tester.enterText(find.byKey(const Key('password')), 'test');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Rindu!'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('admin navigation uses admin destinations', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession(
      client: MockClient((_) async => http.Response('[]', 200)),
    )..user = {'username': 'Admin', 'role': 'admin'};
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MainNavigation(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Venue'), findsWidgets);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Donor'), findsOneWidget);
    expect(find.text('Profil'), findsWidgets);
    expect(find.text('PANTAU DAMPAK MBG DI KAMPUS'), findsOneWidget);
  });

  for (final role in ['donor', 'penerima']) {
    testWidgets('navbar dan beranda menyesuaikan peran $role', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <Uri>[];
      final session = AuthSession(
        client: MockClient((request) async {
          requests.add(request.url);
          if (request.url.path.endsWith('/incoming/stats/')) {
            return http.Response(
              '{"waiting":2,"picked_up":0,"not_picked":0}',
              200,
            );
          }
          if (request.url.path.endsWith('/klaim/api/claim/')) {
            return http.Response(
              '{"count":1,"next":null,"results":[{"id":1,"donation_id":2,"food_name":"Roti","portions":1,"status":"pending","pickup_code":"MBG-7K2Q"}]}',
              200,
            );
          }
          return http.Response('[]', 200);
        }),
      )..user = {'username': 'Rindu', 'role': role};
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MainNavigation(session: session),
        ),
      );
      await tester.pumpAndSettle();
      // Ringkasan dan daftar dimuat paralel; urutan jaringan tidak menentukan
      // kebenaran filter kepemilikan pada request Donasi.
      final donationRequest = requests.firstWhere(
        (uri) => uri.path == '/donasi/api/donasi/',
      );
      expect(
        donationRequest.queryParameters['mine'],
        role == 'donor' ? '1' : null,
      );
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text(role == 'donor' ? 'Donasi' : 'Makanan'), findsOneWidget);
      expect(
        find.text(role == 'donor' ? 'Klaim masuk' : 'Klaim'),
        findsOneWidget,
      );
      expect(find.text('Venue'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Halo, Rindu!'), findsOneWidget);
      expect(
        find.text(role == 'donor' ? '2 klaim menunggu' : 'Klaim aktif: Roti'),
        findsOneWidget,
      );
      if (role == 'penerima') expect(find.text('MBG-7K2Q'), findsOneWidget);
      if (role == 'donor') {
        await tester.tap(find.text('Mulai donasi'));
        await tester.pumpAndSettle();
        expect(find.text('BUAT DONASI'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilScreen), findsOneWidget);
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, Rindu!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final role in ['donor', 'penerima', 'admin']) {
    testWidgets('$role home reads non-admin impact summary from ringkasan endpoint', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = AuthSession(
        client: MockClient((request) async {
          if (request.url.path == '/laporan/api/laporan/ringkasan/') {
            return http.Response(
              '{"periode_mulai":"2026-01-01","periode_selesai":"2026-12-31","total_porsi":1240,"jumlah_donor":86,"jumlah_penerima":412,"jumlah_klaim":214}',
              200,
            );
          }
          if (request.url.path.endsWith('/venue/api/venue/')) {
            return http.Response('[{"id":1},{"id":2}]', 200);
          }
          if (request.url.path.endsWith('/incoming/stats/')) {
            return http.Response('{"waiting":0,"picked_up":0,"not_picked":0}', 200);
          }
          if (request.url.path.endsWith('/incoming/') ||
              request.url.path.endsWith('/klaim/api/claim/')) {
            return http.Response('{"count":0,"next":null,"results":[]}', 200);
          }
          return http.Response('[]', 200);
        }),
      )..user = {'username': 'Joshua', 'role': role};

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MainNavigation(session: session),
        ),
      );
      await tester.pumpAndSettle();
      if (role != 'admin') {
        await tester.scrollUntilVisible(
          find.text('1.240'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('1.240'), findsWidgets);
      expect(find.text('86'), findsWidgets);
      if (role == 'admin') {
        expect(find.text('2'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
