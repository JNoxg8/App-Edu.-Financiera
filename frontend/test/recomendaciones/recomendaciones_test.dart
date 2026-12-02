import 'dart:convert';

import 'package:finanzas_app/comun/cambios_financieros.dart';
import 'package:finanzas_app/config/api_config.dart';
import 'package:finanzas_app/recomendaciones/modelo/recomendacion.dart';
import 'package:finanzas_app/recomendaciones/servicio/recomendacion_servicio.dart';
import 'package:finanzas_app/recomendaciones/widgets/tarjeta_recomendaciones.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Recomendaciones (HU012) SIN backend: un MockClient simula a Quarkus.
void main() {
  const cabeceras = {'content-type': 'application/json; charset=utf-8'};

  const alerta80 = {
    'tipo': 'PRESUPUESTO_80',
    'mensaje':
        'Ya usaste el 85 % de tu presupuesto del mes: '
        'te estás acercando al límite.',
    'categoria': null,
    'porcentaje': 85.0,
  };
  const categoria = {
    'tipo': 'CATEGORIA_CONCENTRADA',
    'mensaje':
        'El 45 % de tus gastos de este mes fueron en '
        'Entretenimiento, revisa si puedes reducirlos.',
    'categoria': 'Entretenimiento',
    'porcentaje': 45.0,
  };

  RecomendacionServicio servicio(List<Object> Function() respuesta) =>
      RecomendacionServicio(
        cliente: MockClient(
          (_) async =>
              http.Response(jsonEncode(respuesta()), 200, headers: cabeceras),
        ),
      );

  test('consultar lee los tipos y omite los que la app no conoce', () async {
    Uri? url;
    final s = RecomendacionServicio(
      cliente: MockClient((peticion) async {
        url = peticion.url;
        return http.Response(
          jsonEncode([
            alerta80,
            categoria,
            {'tipo': 'NUEVO_TIPO', 'mensaje': 'x', 'porcentaje': 1},
          ]),
          200,
          headers: cabeceras,
        );
      }),
    );

    final recomendaciones = await s.consultar();

    expect(url.toString(), '${ApiConfig.baseUrl}/recomendaciones');
    expect(recomendaciones.map((r) => r.tipo), [
      TipoRecomendacion.presupuesto80,
      TipoRecomendacion.categoriaConcentrada,
    ]);
    expect(recomendaciones[1].categoria, 'Entretenimiento');
  });

  testWidgets('muestra cada recomendacion con su mensaje', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaRecomendaciones(
            servicio: servicio(() => [alerta80, categoria]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recomendaciones'), findsOneWidget);
    expect(find.text(alerta80['mensaje']! as String), findsOneWidget);
    expect(find.text(categoria['mensaje']! as String), findsOneWidget);
  });

  testWidgets('sin recomendaciones la tarjeta no se muestra', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaRecomendaciones(servicio: servicio(() => [])),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recomendaciones'), findsNothing);
  });

  testWidgets(
    'al cambiar los movimientos se actualiza y la alerta desaparece',
    (tester) async {
      var respuesta = <Object>[alerta80];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TarjetaRecomendaciones(servicio: servicio(() => respuesta)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(alerta80['mensaje']! as String), findsOneWidget);

      // Otra pestaña elimina un gasto: el backend ya no devuelve la alerta
      respuesta = [];
      CambiosFinancieros.notificar();
      await tester.pumpAndSettle();

      expect(find.text(alerta80['mensaje']! as String), findsNothing);
      expect(find.text('Recomendaciones'), findsNothing);
    },
  );

  testWidgets('si la consulta falla no muestra nada ni rompe la pantalla', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaRecomendaciones(
            servicio: RecomendacionServicio(
              cliente: MockClient((_) async => http.Response('', 500)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recomendaciones'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
