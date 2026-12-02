import 'dart:convert';

import 'package:finanzas_app/metas_ahorro/modelo/meta_ahorro.dart';
import 'package:finanzas_app/metas_ahorro/pantallas/formulario_meta_ahorro_pantalla.dart';
import 'package:finanzas_app/metas_ahorro/servicio/meta_ahorro_servicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Pruebas del formulario en modo edicion (HU020), sin backend.
void main() {
  final hoy = DateUtils.dateOnly(DateTime.now());

  MetaAhorro meta({required DateTime fechaLimite}) => MetaAhorro(
    id: 3,
    nombre: 'Viaje',
    montoObjetivo: 1500000,
    fechaLimite: fechaLimite,
    montoInicial: 200000,
    montoAcumulado: 200000,
    estado: 'ACTIVA',
  );

  /// Abre el formulario encima de otra pantalla, para poder leer lo que
  /// devuelve al cerrarse.
  Future<MetaAhorro? Function()> abrir(
    WidgetTester tester,
    MetaAhorro inicial,
    MetaAhorroServicio servicio,
  ) async {
    MetaAhorro? devuelta;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              devuelta = await Navigator.push<MetaAhorro>(
                context,
                MaterialPageRoute(
                  builder: (_) => FormularioMetaAhorroPantalla(
                    meta: inicial,
                    servicio: servicio,
                  ),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return () => devuelta;
  }

  testWidgets('muestra los datos actuales y oculta el monto inicial', (
    tester,
  ) async {
    final fecha = hoy.add(const Duration(days: 60));
    await abrir(
      tester,
      meta(fechaLimite: fecha),
      MetaAhorroServicio(
        cliente: MockClient((_) async => http.Response('', 500)),
      ),
    );

    expect(find.text('Editar meta'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Viaje'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1.500.000'), findsOneWidget);
    expect(find.text('Monto inicial'), findsNothing);
    expect(find.text('Guardar cambios'), findsOneWidget);
  });

  testWidgets(
    'una fecha limite ya vencida se marca debajo del campo y no se envia',
    (tester) async {
      var peticiones = 0;
      await abrir(
        tester,
        meta(fechaLimite: hoy.subtract(const Duration(days: 2))),
        MetaAhorroServicio(
          cliente: MockClient((_) async {
            peticiones++;
            return http.Response('', 500);
          }),
        ),
      );

      await tester.tap(find.text('Guardar cambios'));
      await tester.pump();

      expect(
        find.text('Selecciona una fecha límite posterior a hoy'),
        findsOneWidget,
      );
      expect(peticiones, 0);
    },
  );

  testWidgets('al guardar cierra la pantalla y devuelve la meta actualizada', (
    tester,
  ) async {
    final fecha = hoy.add(const Duration(days: 60));
    final leer = await abrir(
      tester,
      meta(fechaLimite: fecha),
      MetaAhorroServicio(
        cliente: MockClient((peticion) async {
          final cuerpo = jsonDecode(peticion.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 3,
              'nombre': cuerpo['nombre'],
              'montoObjetivo': cuerpo['montoObjetivo'],
              'fechaLimite': cuerpo['fechaLimite'],
              'montoInicial': 200000,
              'montoAcumulado': 200000,
              'estado': 'COMPLETADA',
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, '1.500.000'),
      '200.000',
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    final devuelta = leer();
    expect(devuelta, isNotNull);
    expect(devuelta!.montoObjetivo, 200000);
    expect(devuelta.estado, 'COMPLETADA');
    expect(find.text('Editar meta'), findsNothing);
    expect(
      FormularioMetaAhorroPantalla.mensajeGuardada(devuelta),
      contains('cumplida'),
    );
  });
}
