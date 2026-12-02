import 'package:flutter/material.dart';

import '../../comun/cambios_financieros.dart';
import '../../comun/tema.dart';
import '../modelo/recomendacion.dart';
import '../servicio/recomendacion_servicio.dart';

/// HU012: recomendaciones del mes, en el panel principal.
///
/// Escucha CambiosFinancieros: al registrar, modificar o eliminar un
/// movimiento en otra pestaña vuelve a consultar, así que una alerta
/// desaparece sola cuando su condición deja de cumplirse.
///
/// Si no hay recomendaciones no ocupa espacio. Si la consulta falla
/// tampoco se muestra: es información complementaria y no debe tapar el
/// resto del panel, que ya muestra su propio error si no hay conexión.
class TarjetaRecomendaciones extends StatefulWidget {
  /// Se puede inyectar para las pruebas (con un MockClient adentro).
  final RecomendacionServicio? servicio;

  const TarjetaRecomendaciones({super.key, this.servicio});

  @override
  State<TarjetaRecomendaciones> createState() => _TarjetaRecomendacionesState();
}

class _TarjetaRecomendacionesState extends State<TarjetaRecomendaciones> {
  late final RecomendacionServicio _servicio =
      widget.servicio ?? RecomendacionServicio();
  late Future<List<Recomendacion>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _servicio.consultar();
    CambiosFinancieros.escuchar.addListener(_recargar);
  }

  @override
  void dispose() {
    CambiosFinancieros.escuchar.removeListener(_recargar);
    super.dispose();
  }

  void _recargar() {
    if (!mounted) return;
    // Cuerpo con llaves: con "=>" el callback devolveria el Future asignado
    // y setState lo rechaza.
    setState(() {
      _futuro = _servicio.consultar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Recomendacion>>(
      future: _futuro,
      builder: (context, snapshot) {
        final recomendaciones = snapshot.data;
        if (snapshot.hasError ||
            recomendaciones == null ||
            recomendaciones.isEmpty) {
          return const SizedBox.shrink();
        }
        final tema = Theme.of(context);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: tema.colorScheme.secondaryContainer,
                      child: Icon(
                        Icons.lightbulb_outline,
                        size: 18,
                        color: tema.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Recomendaciones',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final r in recomendaciones) _Aviso(recomendacion: r),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Un aviso con el color de su gravedad: rojo al 100 %, ámbar al 80 % y el
/// acento de la app para las sugerencias por categoría.
class _Aviso extends StatelessWidget {
  final Recomendacion recomendacion;

  const _Aviso({required this.recomendacion});

  @override
  Widget build(BuildContext context) {
    final (icono, color, fondo) = switch (recomendacion.tipo) {
      TipoRecomendacion.presupuesto100 => (
        Icons.error_outline,
        ColoresZenfi.negativo,
        ColoresZenfi.negativoFondo,
      ),
      TipoRecomendacion.presupuesto80 => (
        Icons.warning_amber_rounded,
        ColoresZenfi.advertencia,
        const Color(0xFFF5E6CC),
      ),
      TipoRecomendacion.categoriaConcentrada => (
        Icons.pie_chart_outline,
        ColoresZenfi.petroleo,
        ColoresZenfi.petroleoClaro,
      ),
    };
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              recomendacion.mensaje,
              style: TextStyle(color: ColoresZenfi.texto),
            ),
          ),
        ],
      ),
    );
  }
}
