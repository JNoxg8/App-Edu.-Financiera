import 'dart:convert';

import 'package:finanzas_app/comun/moneda.dart';
import 'package:finanzas_app/perfil/modelo/perfil.dart';
import 'package:finanzas_app/perfil/pantallas/editar_perfil_pantalla.dart';
import 'package:finanzas_app/perfil/servicio/perfil_servicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Pantalla de edicion del perfil (HU013), sin backend.
void main() {
  final perfil = Perfil(
    id: 5,
    nombre: 'Ana',
    moneda: Moneda.cop,
    nivel: NivelConocimiento.basico,
    fechaCreacion: DateTime(2026, 11, 1),
  );

  /// Abre la pantalla encima de otra para poder leer lo que devuelve.
  ///
  /// La pantalla de prueba se agranda para que todo el formulario quepa:
  /// el ListView solo construye lo visible, y un campo fuera de la vista
  /// no mostraria su mensaje de error.
  Future<Perfil? Function()> abrir(
    WidgetTester tester,
    PerfilServicio servicio,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Perfil? devuelto;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              devuelto = await Navigator.push<Perfil>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      EditarPerfilPantalla(perfil: perfil, servicio: servicio),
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

  PerfilServicio servicioQueResponde(void Function(http.Request) alRecibir) =>
      PerfilServicio(
        cliente: MockClient((peticion) async {
          alRecibir(peticion);
          final cuerpo = jsonDecode(peticion.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 5,
              ...cuerpo,
              'fechaCreacion': '2026-11-01T00:00:00',
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

  testWidgets('muestra los datos actuales del perfil', (tester) async {
    await abrir(tester, servicioQueResponde((_) {}));

    expect(find.widgetWithText(TextFormField, 'Ana'), findsOneWidget);
    expect(
      find.text(r'Peso colombiano · Ejemplo: $ 1.500.000'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(Card, 'Básico'),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
  });

  testWidgets('con el nombre vacio muestra el error debajo y no guarda', (
    tester,
  ) async {
    var peticiones = 0;
    await abrir(tester, servicioQueResponde((_) => peticiones++));

    await tester.enterText(find.byKey(const Key('campo_nombre')), '   ');
    await tester.tap(find.byKey(const Key('boton_guardar_perfil')));
    await tester.pump();

    expect(find.text('El nombre es obligatorio'), findsOneWidget);
    expect(peticiones, 0);
  });

  testWidgets('volver sin confirmar no llama al backend y no devuelve perfil', (
    tester,
  ) async {
    var peticiones = 0;
    final leer = await abrir(tester, servicioQueResponde((_) => peticiones++));

    await tester.enterText(find.byKey(const Key('campo_nombre')), 'Otro');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(leer(), isNull);
    expect(peticiones, 0);
  });

  testWidgets('al guardar devuelve el perfil con los datos nuevos', (
    tester,
  ) async {
    final leer = await abrir(tester, servicioQueResponde((_) {}));

    await tester.enterText(find.byKey(const Key('campo_nombre')), 'Ana Maria');
    await tester.tap(find.text('USD'));
    await tester.tap(find.text('Avanzado'));
    await tester.tap(find.byKey(const Key('boton_guardar_perfil')));
    await tester.pumpAndSettle();

    final devuelto = leer();
    expect(devuelto, isNotNull);
    expect(devuelto!.nombre, 'Ana Maria');
    expect(devuelto.moneda, Moneda.usd);
    expect(devuelto.nivel, NivelConocimiento.avanzado);
  });
}
