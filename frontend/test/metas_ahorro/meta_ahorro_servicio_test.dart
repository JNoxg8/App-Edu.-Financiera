import 'dart:convert';

import 'package:finanzas_app/comun/api_exception.dart';
import 'package:finanzas_app/config/api_config.dart';
import 'package:finanzas_app/metas_ahorro/servicio/meta_ahorro_servicio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Pruebas de la modificacion de metas (HU020) SIN backend: un MockClient
/// simula las respuestas de Quarkus.
void main() {
  const cabeceras = {'content-type': 'application/json; charset=utf-8'};

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test(
    'actualizar hace PUT con nombre, objetivo y fecha, sin monto inicial',
    () async {
      late http.Request peticion;
      final servicio = MetaAhorroServicio(
        cliente: MockClient((p) async {
          peticion = p;
          return http.Response(
            jsonEncode({
              'id': 3,
              'nombre': 'Viaje a Cartagena',
              'montoObjetivo': 600000.0,
              'fechaLimite': '2027-06-30',
              'montoInicial': 100000.0,
              'montoAcumulado': 600000.0,
              'estado': 'COMPLETADA',
            }),
            200,
            headers: cabeceras,
          );
        }),
      );

      final meta = await servicio.actualizar(
        id: 3,
        nombre: '  Viaje a Cartagena ',
        montoObjetivo: 600000,
        fechaLimite: DateTime(2027, 6, 30),
      );

      expect(peticion.method, 'PUT');
      expect(peticion.url.toString(), '${ApiConfig.baseUrl}/metas-ahorro/3');
      expect(jsonDecode(peticion.body), {
        'nombre': 'Viaje a Cartagena',
        'montoObjetivo': 600000,
        'fechaLimite': '2027-06-30',
      });
      expect(meta.estado, 'COMPLETADA');
      expect(meta.montoAcumulado, 600000);
    },
  );

  test(
    'una fecha limite invalida (409) es un error con el mensaje del backend',
    () async {
      const mensaje = 'La fecha límite debe ser posterior a la fecha actual';
      final servicio = MetaAhorroServicio(
        cliente: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'mensaje': mensaje,
              'status': 409,
              'success': false,
              'error': {
                'mensaje': mensaje,
                'codigo': 'NEG-409',
                'detalles': [],
              },
            }),
            409,
            headers: cabeceras,
          ),
        ),
      );

      expect(
        () => servicio.actualizar(
          id: 3,
          nombre: 'Viaje',
          montoObjetivo: 1000,
          fechaLimite: DateTime(2020, 1, 1),
        ),
        throwsA(
          isA<ApiException>().having((e) => e.mensaje, 'mensaje', mensaje),
        ),
      );
    },
  );
}
