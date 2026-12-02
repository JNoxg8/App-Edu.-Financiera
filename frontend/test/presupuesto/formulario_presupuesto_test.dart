import 'dart:convert';

import 'package:finanzas_app/comun/moneda.dart';
import 'package:finanzas_app/presupuesto/modelo/mes.dart';
import 'package:finanzas_app/presupuesto/modelo/presupuesto.dart';
import 'package:finanzas_app/presupuesto/pantallas/formulario_presupuesto_pantalla.dart';
import 'package:finanzas_app/presupuesto/servicio/presupuesto_servicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Formulario de presupuesto en modo edicion (HU024), sin backend.
void main() {
  final mes = mesActual();
  final existente = Presupuesto(
    id: 1,
    mes: codigoMes(mes),
    montoLimite: 1000000,
    totalGastado: 900000,
    porcentajeUtilizado: 90,
    disponible: 100000,
    excedido: false,
  );

  /// Abre el formulario encima de otra pantalla para leer lo que devuelve.
  Future<bool? Function()> abrir(
    WidgetTester tester,
    PresupuestoServicio servicio,
  ) async {
    bool? devuelto;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              devuelto = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => FormularioPresupuestoPantalla(
                    mesInicial: mes,
                    moneda: Moneda.cop,
                    presupuesto: existente,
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
    return () => devuelto;
  }

  PresupuestoServicio servicio(void Function(http.Request) alRecibir) =>
      PresupuestoServicio(
        cliente: MockClient((peticion) async {
          alRecibir(peticion);
          return http.Response(
            jsonEncode({
              'id': 1,
              'mes': codigoMes(mes),
              'montoLimite': 1500000,
              'totalGastado': 900000,
              'porcentajeUtilizado': 60,
              'disponible': 600000,
              'excedido': false,
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

  testWidgets('muestra el limite actual y el mes sin poder cambiarlo', (
    tester,
  ) async {
    await abrir(tester, servicio((_) {}));

    expect(find.text('Modificar presupuesto'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1.000.000'), findsOneWidget);
    expect(find.text(nombreMes(mes)), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<DateTime>), findsNothing);
  });

  testWidgets('un limite vacio muestra el error y no se envia', (tester) async {
    var peticiones = 0;
    await abrir(tester, servicio((_) => peticiones++));

    await tester.enterText(find.widgetWithText(TextFormField, '1.000.000'), '');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();

    expect(find.text('El monto limite es requerido'), findsOneWidget);
    expect(peticiones, 0);
  });

  testWidgets('al guardar envia solo el monto del mes y cierra la pantalla', (
    tester,
  ) async {
    late http.Request enviada;
    final leer = await abrir(tester, servicio((p) => enviada = p));

    await tester.enterText(
      find.widgetWithText(TextFormField, '1.000.000'),
      '1.500.000',
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(enviada.method, 'PUT');
    expect(enviada.url.path, endsWith('/presupuestos/${codigoMes(mes)}'));
    expect(jsonDecode(enviada.body), {'montoLimite': 1500000});
    expect(leer(), isTrue);
  });
}
