import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../comun/api_exception.dart';
import '../../comun/cliente_api.dart';
import '../../comun/moneda.dart';
import '../../config/api_config.dart';
import '../modelo/perfil.dart';

/// Comunicacion con /perfil (HU001).
class PerfilServicio {
  static Duration get _timeout => ApiConfig.timeout;

  final http.Client _cliente;

  PerfilServicio({http.Client? cliente}) : _cliente = cliente ?? ClienteApi();

  final String _base = '${ApiConfig.baseUrl}/perfil';

  /// Devuelve el perfil, o null si todavia no se ha creado.
  ///
  /// El 404 con codigo REC-404 NO se trata como error: es la senal de que
  /// el usuario entra por primera vez y hay que mostrarle el formulario de
  /// creacion. Un 404 sin ese codigo (ruta inexistente, backend desplegado
  /// con otro root-path) si es un error: tratarlo como "sin perfil" le
  /// mostraria el formulario de creacion a quien ya tiene perfil.
  Future<Perfil?> obtener() async {
    final res = await _cliente.get(Uri.parse(_base)).timeout(_timeout);
    try {
      verificarRespuesta(res);
    } on ApiException catch (e) {
      if (e.codigo == 'REC-404') return null;
      rethrow;
    }

    return Perfil.desdeJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }

  Future<Perfil> crear({
    required String nombre,
    required Moneda moneda,
    required NivelConocimiento nivel,
  }) async {
    final res = await _cliente
        .post(
          Uri.parse(_base),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'nombre': nombre,
            'moneda': moneda.codigo,
            'nivel': nivel.codigo,
          }),
        )
        .timeout(_timeout);

    verificarRespuesta(res);
    return Perfil.desdeJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }

  /// HU013: actualiza nombre, moneda y nivel del perfil ya creado.
  Future<Perfil> actualizar({
    required String nombre,
    required Moneda moneda,
    required NivelConocimiento nivel,
  }) async {
    final res = await _cliente
        .put(
          Uri.parse(_base),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'nombre': nombre.trim(),
            'moneda': moneda.codigo,
            'nivel': nivel.codigo,
          }),
        )
        .timeout(_timeout);

    verificarRespuesta(res);
    return Perfil.desdeJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }
}
