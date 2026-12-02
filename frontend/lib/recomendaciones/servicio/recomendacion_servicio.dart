import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../comun/api_exception.dart';
import '../../comun/cliente_api.dart';
import '../../config/api_config.dart';
import '../modelo/recomendacion.dart';

/// Único punto de HU012 que habla HTTP.
class RecomendacionServicio {
  static Duration get _timeout => ApiConfig.timeout;

  /// El cliente HTTP se puede inyectar para las pruebas (MockClient).
  final http.Client _cliente;

  RecomendacionServicio({http.Client? cliente})
    : _cliente = cliente ?? ClienteApi();

  /// Recomendaciones del mes actual. Lista vacía si no se cumple ninguna
  /// condición. Los tipos que la app no conoce se omiten.
  Future<List<Recomendacion>> consultar() async {
    final res = await _cliente
        .get(Uri.parse('${ApiConfig.baseUrl}/recomendaciones'))
        .timeout(_timeout);

    verificarRespuesta(res);
    final datos = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    return [
      for (final item in datos.cast<Map<String, dynamic>>())
        if (TipoRecomendacion.desdeCodigo(item['tipo'] as String)
            case final tipo?)
          Recomendacion(
            tipo: tipo,
            mensaje: item['mensaje'] as String,
            categoria: item['categoria'] as String?,
            porcentaje: (item['porcentaje'] as num).toDouble(),
          ),
    ];
  }
}
