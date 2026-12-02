/// Tipos de recomendación de HU012. Espejo del enum TipoRecomendacion del
/// backend.
enum TipoRecomendacion {
  presupuesto80('PRESUPUESTO_80'),
  presupuesto100('PRESUPUESTO_100'),
  categoriaConcentrada('CATEGORIA_CONCENTRADA');

  final String codigo;

  const TipoRecomendacion(this.codigo);

  /// null si el backend envía un tipo que esta versión de la app no
  /// conoce: ese aviso se omite en vez de romper el panel.
  static TipoRecomendacion? desdeCodigo(String codigo) {
    for (final tipo in values) {
      if (tipo.codigo == codigo) return tipo;
    }
    return null;
  }
}

/// Espejo en Dart del RecomendacionRespuestaDto del backend (HU012).
///
/// El mensaje llega ya redactado desde Quarkus: la app solo lo muestra.
class Recomendacion {
  final TipoRecomendacion tipo;
  final String mensaje;

  /// Solo en las de categoría concentrada.
  final String? categoria;
  final double porcentaje;

  const Recomendacion({
    required this.tipo,
    required this.mensaje,
    required this.categoria,
    required this.porcentaje,
  });
}
