import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/certification_detail_screen.dart';
import 'package:myportofolio_mobile/screens/certification_form.dart';
import 'package:myportofolio_mobile/screens/certification_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';
import 'certification_form_test.dart' show fillForm, submit;

void main() {
  for (final source in ['kartu', 'drawer']) {
    testWidgets('Sertifikasi publik dari $source dan tambah memerlukan login', (
      tester,
    ) async {
      await tester.pumpWidget(MyApp(apiClient: testApi()));
      if (source == 'kartu') {
        await tester.ensureVisible(find.text('Lihat Sertifikasi'));
        await tester.tap(find.text('Lihat Sertifikasi'));
      } else {
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Lihat Sertifikasi'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(CertificationListScreen), findsOneWidget);
      expect(find.text('Belum ada sertifikasi.'), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(CertificationFormPage), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(0), 'owner');
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();
      expect(find.byType(CertificationFormPage), findsOneWidget);
    });

    testWidgets(
      'Tambah sertifikasi dari $source meminta login dan bisa dibatalkan',
      (tester) async {
        await tester.pumpWidget(MyApp(apiClient: testApi()));
        if (source == 'kartu') {
          await tester.ensureVisible(find.text('Tambah Sertifikasi'));
          await tester.tap(find.text('Tambah Sertifikasi'));
        } else {
          await tester.tap(find.byTooltip('Open navigation menu'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ListTile, 'Tambah Sertifikasi'));
        }
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(CertificationFormPage), findsNothing);
      },
    );
  }

  testWidgets('Loading, retry, empty, dan refresh bekerja tanpa login', (
    tester,
  ) async {
    final first = Completer<http.Response>();
    var calls = 0;
    final api = ApiClient(
      client: MockClient((_) async {
        calls++;
        return calls == 1 ? first.future : http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(testApp(const CertificationListScreen(), api: api));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    first.complete(http.Response('private detail', 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('private detail'), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada sertifikasi.'), findsOneWidget);
    await tester.fling(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(calls, 3);
  });

  testWidgets(
    'Simpan bertoken lalu Lihat Daftar menampilkan entri dan detail terbaru',
    (tester) async {
      final records = <Map<String, dynamic>>[];
      http.Request? post;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.method == 'POST') {
            post = request;
            records.add({
              'id': 9,
              ...jsonDecode(request.body) as Map<String, dynamic>,
            });
            return http.Response(jsonEncode(records.last), 201);
          }
          return http.Response(jsonEncode(records), 200);
        }),
      );
      await tester.pumpWidget(
        testApp(const CertificationFormPage(), api: api, loggedIn: true),
      );
      await fillForm(tester);
      await submit(tester);
      expect(post!.headers['Authorization'], 'Token test-token');
      expect(find.text('Sertifikasi berhasil disimpan!'), findsOneWidget);
      await tester.tap(find.text('Lihat Daftar'));
      await tester.pumpAndSettle();
      expect(find.byType(CertificationListScreen), findsOneWidget);
      expect(find.text('Flutter Dasar'), findsOneWidget);
      await tester.tap(find.text('Flutter Dasar'));
      await tester.pumpAndSettle();
      expect(find.byType(CertificationDetailScreen), findsOneWidget);
      for (final text in [
        'ID: 9',
        'Penerbit: Lembaga Pelatihan',
        'URL Kredensial: https://example.com/sertifikat/123',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
    },
  );

  for (final code in [400, 401, 403, 500]) {
    testWidgets('POST $code tidak mengaku berhasil dan 401 menghapus sesi', (
      tester,
    ) async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('private detail', code)),
      );
      await tester.pumpWidget(
        testApp(const CertificationFormPage(), api: api, loggedIn: true),
      );
      final auth = tester
          .element(find.byType(CertificationFormPage))
          .read<AuthState>();
      await fillForm(tester);
      await submit(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('private detail'), findsNothing);
      if (code == 401) {
        expect(auth.token, isNull);
        expect(find.byType(LoginScreen), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Flutter Dasar'), findsOneWidget);
      } else {
        expect(find.byType(SnackBar), findsOneWidget);
      }
    });
  }
}
