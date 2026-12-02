import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../comun/api_exception.dart';
import '../../comun/cambios_financieros.dart';
import '../../comun/moneda.dart';
import '../modelo/meta_ahorro.dart';
import '../servicio/meta_ahorro_servicio.dart';
import '../../comun/tema.dart';

/// Pantalla de creación (HU003) y modificación (HU020) de metas de ahorro.
///
/// Con [meta] abre en modo edición: muestra los datos actuales, oculta el
/// monto inicial (ya es un aporte y los aportes no se modifican) y al
/// guardar cierra la pantalla devolviendo la meta actualizada.
class FormularioMetaAhorroPantalla extends StatefulWidget {
  final MetaAhorroServicio? servicio;
  final MetaAhorro? meta;

  const FormularioMetaAhorroPantalla({super.key, this.servicio, this.meta});

  bool get esEdicion => meta != null;

  /// Mensaje de éxito de HU020, que muestra la pantalla a la que se vuelve.
  /// Avisa si al bajar el objetivo la meta quedó cumplida.
  static String mensajeGuardada(MetaAhorro meta) => meta.estado == 'COMPLETADA'
      ? 'Cambios guardados. ¡Con lo que ya ahorraste, la meta quedó cumplida!'
      : 'Cambios guardados correctamente.';

  @override
  State<FormularioMetaAhorroPantalla> createState() =>
      _FormularioMetaAhorroPantallaState();
}

class _FormularioMetaAhorroPantallaState
    extends State<FormularioMetaAhorroPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _objetivo = TextEditingController();
  final _inicial = TextEditingController(text: '0');
  late final MetaAhorroServicio _servicio =
      widget.servicio ?? MetaAhorroServicio();

  DateTime? _fechaLimite;
  bool _guardando = false;
  MetaAhorro? _creada;

  /// Error de la fecha límite, mostrado debajo del campo (no es un
  /// TextFormField, así que el Form no lo valida solo).
  String? _errorFecha;

  @override
  void initState() {
    super.initState();
    final meta = widget.meta;
    if (meta != null) {
      _nombre.text = meta.nombre;
      // Con separador de miles, igual que la app muestra los montos
      _objetivo.text = NumberFormat.decimalPattern('es_CO')
          .format(meta.montoObjetivo);
      _fechaLimite = meta.fechaLimite;
    }
  }

  final _moneda = NumberFormat.currency(
    locale: 'es_CO',
    symbol: r'$ ',
    decimalDigits: 0,
  );

  @override
  void dispose() {
    _nombre.dispose();
    _objetivo.dispose();
    _inicial.dispose();
    super.dispose();
  }

  /// Las metas se muestran en pesos, donde el punto separa miles: "1.500"
  /// es 1500, no 1,5.
  double? _numero(String texto) => Moneda.cop.interpretar(texto);

  Future<void> _elegirFecha() async {
    final hoy = DateUtils.dateOnly(DateTime.now());
    // showDatePicker exige que initialDate no sea anterior a firstDate: la
    // fecha de una meta vencida que se está editando no sirve como inicial.
    final actual = _fechaLimite;
    final fecha = await showDatePicker(
      context: context,
      initialDate: actual != null && actual.isAfter(hoy)
          ? actual
          : hoy.add(const Duration(days: 30)),
      firstDate: hoy.add(const Duration(days: 1)),
      lastDate: DateTime(hoy.year + 30, hoy.month, hoy.day),
      helpText: 'Selecciona la fecha límite',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (fecha != null && mounted) {
      setState(() {
        _fechaLimite = fecha;
        _errorFecha = null;
      });
    }
  }

  void _mensaje(String texto, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? ColoresZenfi.negativo : ColoresZenfi.positivo,
      ),
    );
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    final fechaValida =
        _fechaLimite != null &&
        DateUtils.dateOnly(_fechaLimite!)
            .isAfter(DateUtils.dateOnly(DateTime.now()));
    setState(
      () => _errorFecha = fechaValida
          ? null
          : 'Selecciona una fecha límite posterior a hoy',
    );
    // Se validan todos los campos antes de salir, para que cada uno muestre
    // su error a la vez.
    if (!_formKey.currentState!.validate() || !fechaValida) return;

    final objetivo = _numero(_objetivo.text)!;

    if (widget.esEdicion) {
      await _guardarCambios(objetivo);
      return;
    }

    final inicial = _numero(_inicial.text)!;
    if (inicial >= objetivo) {
      _mensaje(
        'El monto inicial debe ser menor que el monto objetivo.',
        error: true,
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final meta = await _servicio.crear(
        nombre: _nombre.text,
        montoObjetivo: objetivo,
        fechaLimite: _fechaLimite!,
        montoInicial: inicial,
      );
      CambiosFinancieros.notificar();
      if (!mounted) return;
      setState(() {
        _creada = meta;
        _nombre.clear();
        _objetivo.clear();
        _inicial.text = '0';
        _fechaLimite = null;
      });
      _mensaje('Meta de ahorro creada correctamente.');
    } on ApiException catch (e) {
      _mensaje(e.toString(), error: true);
    } catch (_) {
      _mensaje(
        'No se pudo conectar con el servidor. Verifica que Quarkus esté activo.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// HU020: guarda los cambios y vuelve al detalle con la meta actualizada.
  /// El mensaje de éxito lo muestra el detalle, que es la pantalla que queda.
  Future<void> _guardarCambios(double objetivo) async {
    setState(() => _guardando = true);
    try {
      final actualizada = await _servicio.actualizar(
        id: widget.meta!.id,
        nombre: _nombre.text,
        montoObjetivo: objetivo,
        fechaLimite: _fechaLimite!,
      );
      CambiosFinancieros.notificar();
      if (mounted) Navigator.pop(context, actualizada);
    } on ApiException catch (e) {
      _mensaje(e.toString(), error: true);
    } catch (_) {
      _mensaje('No se pudo conectar con el servidor.', error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final edicion = widget.esEdicion;
    return Scaffold(
      appBar: AppBar(
        title: Text(edicion ? 'Editar meta' : 'Metas de ahorro'),
        actions: [
          if (!edicion)
            IconButton(
              onPressed: _guardando
                  ? null
                  : () => setState(() {
                      _nombre.clear();
                      _objetivo.clear();
                      _inicial.text = '0';
                      _fechaLimite = null;
                      _errorFecha = null;
                      _creada = null;
                    }),
              icon: const Icon(Icons.refresh),
              tooltip: 'Limpiar formulario',
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.savings_outlined,
                      size: 42,
                      color: tema.colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      edicion ? 'Ajusta tu meta' : 'Define tu próxima meta',
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      edicion
                          ? 'Tus aportes no cambian: el avance y el estado '
                                'se recalculan con los nuevos datos.'
                          : 'Establece cuánto quieres ahorrar y para cuándo.',
                      style: tema.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nombre,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la meta',
                      hintText: 'Ej. Viaje a Cartagena',
                      prefixIcon: Icon(Icons.flag_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'El nombre es obligatorio';
                      }
                      if (v.trim().length > 100) {
                        return 'Máximo 100 caracteres';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _objetivo,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Monto objetivo',
                      hintText: 'Ej. 2000000',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final n = v == null ? null : _numero(v);
                      if (v == null || v.trim().isEmpty) {
                        return 'El monto objetivo es obligatorio';
                      }
                      if (n == null || n <= 0) {
                        return 'El monto debe ser mayor que cero';
                      }
                      return null;
                    },
                  ),
                  if (!edicion) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _inicial,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Monto inicial',
                        helperText: 'Puedes comenzar con \$0',
                        prefixText: r'$ ',
                        prefixIcon: Icon(Icons.savings_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'El monto inicial es obligatorio';
                        }
                        final n = _numero(v);
                        if (n == null || n < 0) {
                          return 'El monto inicial no puede ser negativo';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _guardando ? null : _elegirFecha,
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Fecha límite',
                        prefixIcon: const Icon(Icons.calendar_month_outlined),
                        border: const OutlineInputBorder(),
                        errorText: _errorFecha,
                      ),
                      child: Text(
                        _fechaLimite == null
                            ? 'Seleccionar fecha'
                            : DateFormat('dd/MM/yyyy').format(_fechaLimite!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _guardando ? null : _guardar,
                      icon: _guardando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _guardando
                            ? 'Guardando...'
                            : (edicion ? 'Guardar cambios' : 'Crear meta'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_creada != null) ...[
              const SizedBox(height: 20),
              Card(
                color: tema.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle_outline),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Meta creada correctamente',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(_creada!.nombre, style: tema.textTheme.titleMedium),
                      Text(
                        'Objetivo: ${_moneda.format(_creada!.montoObjetivo)}',
                      ),
                      Text(
                        'Acumulado: ${_moneda.format(_creada!.montoAcumulado)}',
                      ),
                      Text(
                        'Fecha límite: ${DateFormat('dd/MM/yyyy').format(_creada!.fechaLimite)}',
                      ),
                      Text('Estado: ${_creada!.estado} · ID: ${_creada!.id}'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
