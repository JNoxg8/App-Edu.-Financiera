import 'package:flutter/material.dart';

import '../../comun/api_exception.dart';
import '../../comun/moneda.dart';
import '../../comun/tema.dart';
import '../modelo/perfil.dart';
import '../servicio/perfil_servicio.dart';
import 'campos_perfil.dart';

/// HU013: formulario para actualizar el perfil.
///
/// Se abre encima de "Mi perfil" con los datos actuales. Solo guarda al
/// presionar "Guardar cambios": si el usuario vuelve atrás sin confirmar,
/// la pantalla se cierra sin llamar al backend y el perfil no cambia.
/// Al guardar, se cierra devolviendo el perfil actualizado.
class EditarPerfilPantalla extends StatefulWidget {
  final Perfil perfil;

  /// Se puede inyectar para las pruebas; en la app se usa el real.
  final PerfilServicio? servicio;

  const EditarPerfilPantalla({super.key, required this.perfil, this.servicio});

  @override
  State<EditarPerfilPantalla> createState() => _EditarPerfilPantallaState();
}

class _EditarPerfilPantallaState extends State<EditarPerfilPantalla> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.perfil.nombre);
  late final PerfilServicio _servicio = widget.servicio ?? PerfilServicio();

  late Moneda? _moneda = widget.perfil.moneda;
  late NivelConocimiento? _nivel = widget.perfil.nivel;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _mostrarError(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: ColoresZenfi.negativo,
    ));
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    // Si falta un campo obligatorio, cada campo muestra su error y no se guarda
    if (!_formKey.currentState!.validate()) {
      _mostrarError('Completa los campos obligatorios');
      return;
    }

    setState(() => _guardando = true);
    try {
      final actualizado = await _servicio.actualizar(
        nombre: _nombre.text,
        moneda: _moneda!,
        nivel: _nivel!,
      );
      if (mounted) Navigator.pop(context, actualizado);
    } on ApiException catch (e) {
      _mostrarError(e.toString());
    } catch (_) {
      _mostrarError('No se pudo conectar con el servidor');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('campo_nombre'),
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (valor) => (valor == null || valor.trim().isEmpty)
                    ? 'El nombre es obligatorio'
                    : null,
              ),
              const SizedBox(height: 16),
              Text('Moneda de preferencia', style: tema.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Solo cambia cómo se muestran los montos; no convierte valores.',
                style: tema.textTheme.bodySmall
                    ?.copyWith(color: tema.colorScheme.outline),
              ),
              const SizedBox(height: 8),
              CampoMoneda(
                inicial: _moneda,
                onCambio: (elegida) => setState(() => _moneda = elegida),
              ),
              const SizedBox(height: 20),
              Text('Nivel de conocimiento financiero',
                  style: tema.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Cambiar de nivel no borra lo que ya aprendiste.',
                style: tema.textTheme.bodySmall
                    ?.copyWith(color: tema.colorScheme.outline),
              ),
              const SizedBox(height: 8),
              CampoNivel(
                inicial: _nivel,
                onCambio: (nivel) => setState(() => _nivel = nivel),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('boton_guardar_perfil'),
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_guardando ? 'Guardando...' : 'Guardar cambios'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
