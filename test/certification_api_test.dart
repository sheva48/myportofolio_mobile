import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/certification.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

void main() {
  const data = {
    'id': 8,
    'name': 'Flutter Dasar',
    'issuer': 'Pelatihan',
    'credential_url': 'https://example.com/cert/8',
  };

  test('Model memakai snake_case dan ID hanya dibaca dari server', () {
    final item = Certification.fromJson(data);
    expect(item.id, 8);
    expect(item.credentialUrl, data['credential_url']);
    expect(item.toJson(), {
      'name': 'Flutter Dasar',
      'issuer': 'Pelatihan',
      'credential_url': 'https://example.com/cert/8',
    });
  });

  test(
    'GET publik dan POST bertoken memakai endpoint serta JSON yang benar',
    () async {
      final requests = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'https://example.com/',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode(request.method == 'GET' ? [data] : data),
            request.method == 'GET' ? 200 : 201,
          );
        }),
      );
      final items = await api.getCertifications();
      expect(items.single.name, 'Flutter Dasar');
      expect(requests.single.url.path, '/api/v1/certifications/');
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
      final created = await api.createCertification(
        items.single,
        token: 'test-token',
      );
      expect(created.id, 8);
      expect(requests.last.method, 'POST');
      expect(requests.last.headers['Authorization'], 'Token test-token');
      expect(
        requests.last.headers['Content-Type'],
        contains('application/json'),
      );
      expect(jsonDecode(requests.last.body), items.single.toJson());
    },
  );

  test('HTTP non-2xx dilempar sebagai ApiException', () async {
    final api = ApiClient(
      client: MockClient((_) async => http.Response('private detail', 401)),
    );
    await expectLater(
      api.createCertification(Certification.fromJson(data), token: 'revoked'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
  });
}
