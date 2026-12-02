import 'package:intl/intl.dart';

/// Monedas de preferencia (HU001). Espejo del enum Moneda del backend.
///
/// Solo cambian como se MUESTRAN los montos; no se convierten valores.
/// Esta en lib/comun porque todos los modulos que muestran dinero la usan.
enum Moneda {
  // En COP se usa un patron propio para poner el simbolo ANTES del numero
  // ($ 1.200.000), que es como se escribe en Colombia; el formato por
  // defecto de 'es_CO' lo pone al final (1.200.000 $).
  cop('COP', 'Peso colombiano', r'$', 'es_CO', 0, '\u00A4 #,##0'),
  usd('USD', 'Dólar estadounidense', r'US$', 'en_US', 2),
  eur('EUR', 'Euro', '€', 'es', 2);

  /// Codigo que viaja en el JSON ("COP", "USD", "EUR").
  final String codigo;
  final String nombre;
  final String simbolo;
  final String _locale;
  final int _decimales;
  final String? _patron;

  const Moneda(this.codigo, this.nombre, this.simbolo, this._locale,
      this._decimales,
      [this._patron]);

  /// Formato de montos para esta moneda: COP -> $ 1.200.000
  NumberFormat get formato => NumberFormat.currency(
        locale: _locale,
        symbol: simbolo,
        decimalDigits: _decimales,
        customPattern: _patron,
      );

  /// Monto para prellenar un campo de texto al editar: con los separadores
  /// de esta moneda y sin símbolo, de modo que [interpretar] lo lea igual.
  /// No redondea: COP muestra 0 decimales, pero si el monto guardado tiene
  /// centavos se conservan, para no cambiar el valor sin que el usuario lo
  /// note al guardar.
  String formatoEditable(double monto) =>
      NumberFormat.decimalPattern(_locale).format(monto);

  static Moneda desdeCodigo(String codigo) => Moneda.values.firstWhere(
        (m) => m.codigo == codigo,
        orElse: () => throw ArgumentError('Moneda desconocida: $codigo'),
      );

  /// Interpreta un monto escrito por el usuario con los separadores de
  /// esta moneda, los mismos con que la app muestra los montos.
  ///
  /// En COP el punto separa miles ($ 1.200.000): "1.500" es mil quinientos,
  /// no 1,5. Antes se hacia double.tryParse(texto.replaceAll(',', '.')), que
  /// tomaba ese punto como decimal y guardaba 1,5 sin avisar.
  ///
  /// Reglas, para COP / EUR (miles ".", decimal ",") y USD (al reves):
  ///   - Con "." y "," a la vez, el ultimo es el decimal: "1.500,25".
  ///   - Con un solo tipo de separador, es de miles si coincide con el de
  ///     la moneda y agrupa de a tres ("1.500", "1.200.000"); si no, y
  ///     aparece una sola vez, es decimal ("1500,5" o "12.5").
  ///   - Cualquier otra cosa (letras, signo, "1.2.3") devuelve null.
  double? interpretar(String texto) {
    final s = texto.replaceAll(RegExp(r'[\s ]'), '').replaceAll(simbolo, '');
    if (!RegExp(r'^[\d.,]+$').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) {
      return null;
    }
    final grupo = formato.symbols.GROUP_SEP;
    final ultimoPunto = s.lastIndexOf('.');
    final ultimaComa = s.lastIndexOf(',');

    String normalizado;
    if (ultimoPunto >= 0 && ultimaComa >= 0) {
      final decimal = ultimoPunto > ultimaComa ? '.' : ',';
      final miles = decimal == '.' ? ',' : '.';
      final partes = s.split(decimal);
      if (partes.length != 2 || !_agrupaDeATres(partes[0], miles)) return null;
      normalizado = '${partes[0].replaceAll(miles, '')}.${partes[1]}';
    } else if (ultimoPunto >= 0 || ultimaComa >= 0) {
      final separador = ultimoPunto >= 0 ? '.' : ',';
      final unaVez = s.indexOf(separador) == s.lastIndexOf(separador);
      if (separador == grupo && _agrupaDeATres(s, separador)) {
        normalizado = s.replaceAll(separador, '');
      } else if (unaVez) {
        normalizado = s.replaceAll(separador, '.');
      } else {
        return null;
      }
    } else {
      normalizado = s;
    }
    return double.tryParse(normalizado);
  }

  /// "1.200.000" agrupa de a tres; "12.00" o "1.5" no. Sin separadores
  /// ("1500") tambien es valido.
  static bool _agrupaDeATres(String entero, String separador) =>
      !entero.contains(separador) ||
      RegExp('^\\d{1,3}(${RegExp.escape(separador)}\\d{3})+\$').hasMatch(entero);
}
