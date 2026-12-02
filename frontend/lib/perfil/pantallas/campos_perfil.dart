import 'package:flutter/material.dart';

import '../../comun/moneda.dart';
import '../modelo/perfil.dart';

/// Campos del perfil compartidos por la creación (HU001) y la edición
/// (HU013), para que ambas pantallas pidan y validen los datos igual.

/// Selector de moneda de preferencia. Es un FormField: el Form lo valida
/// junto con los demás campos y el error aparece debajo del selector.
class CampoMoneda extends StatelessWidget {
  final Moneda? inicial;
  final ValueChanged<Moneda?> onCambio;

  const CampoMoneda({super.key, this.inicial, required this.onCambio});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FormField<Moneda>(
      initialValue: inicial,
      validator: (valor) => valor == null ? 'Selecciona una moneda' : null,
      builder: (campo) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<Moneda>(
            emptySelectionAllowed: true,
            segments: Moneda.values
                .map((m) => ButtonSegment<Moneda>(
                      value: m,
                      label: Text(m.codigo),
                    ))
                .toList(),
            selected: campo.value == null ? <Moneda>{} : {campo.value!},
            onSelectionChanged: (seleccion) {
              final elegida = seleccion.isEmpty ? null : seleccion.first;
              campo.didChange(elegida);
              onCambio(elegida);
            },
          ),
          if (campo.value != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${campo.value!.nombre} · Ejemplo: '
                '${campo.value!.formato.format(1500000)}',
                style: tema.textTheme.bodySmall,
              ),
            ),
          ErrorDeCampo(campo.errorText),
        ],
      ),
    );
  }
}

/// Selector del nivel de conocimiento financiero, también como FormField.
class CampoNivel extends StatelessWidget {
  final NivelConocimiento? inicial;
  final ValueChanged<NivelConocimiento> onCambio;

  const CampoNivel({super.key, this.inicial, required this.onCambio});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FormField<NivelConocimiento>(
      initialValue: inicial,
      validator: (valor) =>
          valor == null ? 'Selecciona tu nivel de conocimiento' : null,
      builder: (campo) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final nivel in NivelConocimiento.values)
            Card(
              color: campo.value == nivel
                  ? tema.colorScheme.primaryContainer
                  : null,
              child: ListTile(
                title: Text(nivel.nombre),
                subtitle: Text(nivel.descripcion),
                trailing: Icon(
                  campo.value == nivel
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color:
                      campo.value == nivel ? tema.colorScheme.primary : null,
                ),
                onTap: () {
                  campo.didChange(nivel);
                  onCambio(nivel);
                },
              ),
            ),
          ErrorDeCampo(campo.errorText),
        ],
      ),
    );
  }
}

/// Muestra el error de un FormField con el mismo estilo de los TextFormField.
class ErrorDeCampo extends StatelessWidget {
  final String? texto;

  const ErrorDeCampo(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    if (texto == null) return const SizedBox.shrink();
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 12),
      child: Text(
        texto!,
        style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.error),
      ),
    );
  }
}
