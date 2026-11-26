import 'dart:convert';

import 'package:finanzas_app/comun/api_exception.dart';
import 'package:finanzas_app/perfil/servicio/perfil_servicio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Perfil (HU001) SIN backend: solo el 404 REC-404 significa "todavia no
/// hay perfil"; cualquier otro 404 es un error.
void main() {
  const cabeceras = {'content-type': 'application/json; charset=utf-8'};

  String errorApi(int status, String codigoInterno) => jsonEncode({
        'mensaje': 'Error',
        'status': status,
        'success': false,
        'error': {'mensaje': 'Error', 'codigo': codigoInterno, 'detalles': []},
      });

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('404 con codigo REC-404: el perfil no existe y devuelve null', () async {
    final servicio = PerfilServicio(
      cliente: MockClient(
          (_) async => http.Response(errorApi(404, 'REC-404'), 404, headers: cabeceras)),
    );

    expect(await servicio.obtener(), isNull);
  });

  test('404 de otra causa (ruta inexistente): lanza ApiException', () async {
    final servicio = PerfilServicio(
      cliente: MockClient(
          (_) async => http.Response(errorApi(404, 'HTTP-404'), 404, headers: cabeceras)),
    );

    expect(servicio.obtener(), throwsA(isA<ApiException>()));
  });
}
