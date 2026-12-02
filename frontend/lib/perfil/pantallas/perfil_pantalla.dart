import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../modelo/perfil.dart';
import '../../comun/menu_lateral.dart';
import 'editar_perfil_pantalla.dart';

/// Pestana "Perfil": muestra los datos registrados en HU001 y permite
/// actualizarlos (HU013).
///
/// El perfil lo guarda InicioPantalla, porque la moneda y el nombre se usan
/// en otras pestanas: al editar se le avisa con [onActualizado] y toda la
/// app se redibuja con los datos nuevos.
class PerfilPantalla extends StatelessWidget {
  final Perfil perfil;
  final ValueChanged<Perfil>? onActualizado;

  const PerfilPantalla({super.key, required this.perfil, this.onActualizado});

  Future<void> _editar(BuildContext context) async {
    final actualizado = await Navigator.push<Perfil>(
      context,
      MaterialPageRoute(builder: (_) => EditarPerfilPantalla(perfil: perfil)),
    );
    // null: el usuario volvio sin confirmar y el perfil no cambio
    if (actualizado == null || !context.mounted) return;

    onActualizado?.call(actualizado);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perfil actualizado correctamente')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final inicial =
        perfil.nombre.isNotEmpty ? perfil.nombre[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(
        leading: const BotonMenu(),
        title: const Text('Mi perfil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: tema.colorScheme.primaryContainer,
              child: Text(inicial,
                  style: tema.textTheme.headlineMedium
                      ?.copyWith(color: tema.colorScheme.onPrimaryContainer)),
            ),
          ),
          const SizedBox(height: 12),
          Text(perfil.nombre,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          Text(
            'En Zenfi desde el '
            '${DateFormat('dd/MM/yyyy').format(perfil.fechaCreacion)}',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodySmall
                ?.copyWith(color: tema.colorScheme.outline),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Moneda de preferencia'),
              subtitle: Text(
                  '${perfil.moneda.nombre} (${perfil.moneda.codigo})'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Nivel de conocimiento'),
              subtitle: Text(perfil.nivel.nombre),
            ),
          ),
          // Criterio HU001 "se habilitan los modulos educativos del nivel":
          // el nivel ya esta guardado; el contenido llega con el modulo educativo.
          Card(
            color: tema.colorScheme.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text('Módulos educativos · ${perfil.nivel.nombre}'),
              subtitle: const Text('Disponibles próximamente'),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('boton_editar_perfil'),
            onPressed: () => _editar(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil'),
          ),
        ],
      ),
    );
  }
}
