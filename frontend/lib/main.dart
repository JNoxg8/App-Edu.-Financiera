import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'comun/sesion.dart';
import 'comun/tema.dart';
import 'config/api_config.dart';
import 'inicio/arranque_pantalla.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Falla al arrancar si --dart-define=BACKEND trae un valor invalido
  ApiConfig.validar();

  await initializeDateFormatting('es_CO');
  // Recupera la sesion guardada para no pedir la contrasena cada vez
  await Sesion.cargar();

  runApp(const FinanzasApp());
}

class FinanzasApp extends StatelessWidget {
  const FinanzasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zenfi',
      debugShowCheckedModeBanner: false,
      theme: temaZenfi(),
      home: const ArranquePantalla(),
    );
  }
}
