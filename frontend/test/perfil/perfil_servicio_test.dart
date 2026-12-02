import 'dart:convert';

import 'package:finanzas_app/comun/api_exception.dart';
import 'package:finanzas_app/comun/moneda.dart';
import 'package:finanzas_app/perfil/modelo/perfil.dart';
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

  test('HU013: actualizar hace PUT /perfil con los codigos de moneda y nivel',
      () async {
    late http.Request peticion;
    final servicio = PerfilServicio(
      cliente: MockClient((p) async {
        peticion = p;
        return http.Response(
            jsonEncode({
              'id': 5,
              'nombre': 'Ana Maria',
              'moneda': 'USD',
              'simboloMoneda': r'US$',
              'nivel': 'AVANZADO',
              'fechaCreacion': '2026-11-01T10:00:00',
            }),
            200,
            headers: cabeceras);
      }),
    );

    final perfil = await servicio.actualizar(
      nombre: ' Ana Maria ',
      moneda: Moneda.usd,
      nivel: NivelConocimiento.avanzado,
    );

    expect(peticion.method, 'PUT');
    expect(peticion.url.path, endsWith('/perfil'));
    expect(jsonDecode(peticion.body),
        {'nombre': 'Ana Maria', 'moneda': 'USD', 'nivel': 'AVANZADO'});
    expect(perfil.moneda, Moneda.usd);
    expect(perfil.nivel, NivelConocimiento.avanzado);
  });
}
