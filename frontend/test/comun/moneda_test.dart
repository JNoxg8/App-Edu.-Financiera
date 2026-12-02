import 'package:finanzas_app/comun/moneda.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los montos se interpretan con los mismos separadores con que la app los
/// muestra: en COP el punto separa miles ("$ 1.200.000").
void main() {
  test('formatoEditable se vuelve a interpretar como el mismo monto', () {
    expect(Moneda.cop.formatoEditable(1500000), '1.500.000');
    expect(Moneda.cop.formatoEditable(1500000.5), '1.500.000,5');
    for (final moneda in Moneda.values) {
      for (final monto in [1500.0, 1200000.0, 987654.25]) {
        expect(
          moneda.interpretar(moneda.formatoEditable(monto)),
          monto,
          reason: '${moneda.codigo} $monto',
        );
      }
    }
  });

  group('COP (miles con punto, decimales con coma)', () {
    const cop = Moneda.cop;

    test('"1.500" es mil quinientos, no 1,5', () {
      expect(cop.interpretar('1.500'), 1500);
    });

    test('Acepta el mismo formato que muestra la app', () {
      expect(cop.interpretar('1.200.000'), 1200000);
      expect(cop.interpretar(r'$ 1.200.000'), 1200000);
    });

    test('Sin separadores', () {
      expect(cop.interpretar('1500'), 1500);
      expect(cop.interpretar('  250000 '), 250000);
    });

    test('La coma es el separador decimal', () {
      expect(cop.interpretar('1500,50'), 1500.5);
      expect(cop.interpretar('1.500,25'), 1500.25);
    });

    test('Un punto que no agrupa de a tres es decimal', () {
      expect(cop.interpretar('12.5'), 12.5);
    });

    test('Texto invalido devuelve null', () {
      expect(cop.interpretar(''), isNull);
      expect(cop.interpretar('abc'), isNull);
      expect(cop.interpretar('-500'), isNull);
      expect(cop.interpretar('1.2.3'), isNull);
      expect(cop.interpretar('1,50.25'), isNull);
    });
  });

  group('USD (miles con coma, decimales con punto)', () {
    const usd = Moneda.usd;

    test('La coma separa miles y el punto los decimales', () {
      expect(usd.interpretar('1,500'), 1500);
      expect(usd.interpretar('1,500.25'), 1500.25);
      expect(usd.interpretar('1.5'), 1.5);
    });
  });

  group('EUR (miles con punto, decimales con coma)', () {
    test('Igual que COP', () {
      expect(Moneda.eur.interpretar('1.500'), 1500);
      expect(Moneda.eur.interpretar('1.500,75'), 1500.75);
    });
  });
}
