package edu.ucentral.zenfi.recomendaciones.dominio.modelo;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;

/**
 * HU012 (RQ-12): reglas de las recomendaciones automaticas. Java puro: sin
 * Quarkus ni base de datos, para probar cada umbral con pruebas unitarias.
 *
 * Reglas:
 * - 80 % del presupuesto: alerta de que se acerca al limite.
 * - 100 % del presupuesto: alerta de que lo alcanzo. Reemplaza a la del 80 %
 *   (no tiene sentido avisar "te acercas" cuando ya llego).
 * - Una categoria con MAS del 40 % de los gastos del mes: recomendacion con
 *   su nombre y su porcentaje. Exactamente 40 % no cuenta.
 * - Sin presupuesto solo se evalua la concentracion por categoria.
 * - Si no se cumple ninguna condicion, la lista queda vacia.
 */
public final class GeneradorRecomendaciones {

    static final BigDecimal UMBRAL_ALERTA = new BigDecimal("80");
    static final BigDecimal LIMITE = new BigDecimal("100");
    static final BigDecimal UMBRAL_CONCENTRACION = new BigDecimal("40");

    private GeneradorRecomendaciones() {
    }

    /**
     * Primero las alertas del presupuesto y luego las categorias, en el
     * orden en que llegan (de la que mas gasto a la que menos).
     */
    public static List<Recomendacion> generar(ResumenMes resumen) {
        List<Recomendacion> recomendaciones = new ArrayList<>();

        BigDecimal usado = resumen.porcentajePresupuesto();
        if (usado != null) {
            if (usado.compareTo(LIMITE) >= 0) {
                recomendaciones.add(alertaLimite(usado));
            } else if (usado.compareTo(UMBRAL_ALERTA) >= 0) {
                recomendaciones.add(new Recomendacion(TipoRecomendacion.PRESUPUESTO_80,
                        "Ya usaste el " + texto(usado) + " % de tu presupuesto del mes: "
                                + "te estás acercando al límite.",
                        null, usado));
            }
        }

        for (ResumenMes.GastoCategoria gasto : resumen.categorias()) {
            if (gasto.porcentaje().compareTo(UMBRAL_CONCENTRACION) > 0) {
                recomendaciones.add(new Recomendacion(TipoRecomendacion.CATEGORIA_CONCENTRADA,
                        "El " + texto(gasto.porcentaje()) + " % de tus gastos de este mes "
                                + "fueron en " + gasto.categoria()
                                + ", revisa si puedes reducirlos.",
                        gasto.categoria(), gasto.porcentaje()));
            }
        }
        return List.copyOf(recomendaciones);
    }

    private static Recomendacion alertaLimite(BigDecimal usado) {
        String mensaje = usado.compareTo(LIMITE) == 0
                ? "Alcanzaste el 100 % de tu presupuesto del mes."
                : "Superaste tu presupuesto del mes: ya usaste el " + texto(usado) + " %.";
        return new Recomendacion(TipoRecomendacion.PRESUPUESTO_100, mensaje, null, usado);
    }

    /**
     * Porcentaje para leer: maximo un decimal, sin ceros sobrantes y con coma
     * decimal, como se escribe en Colombia (45 -> "45", 45.67 -> "45,7").
     */
    static String texto(BigDecimal porcentaje) {
        return porcentaje.setScale(1, RoundingMode.HALF_UP)
                .stripTrailingZeros()
                .toPlainString()
                .replace('.', ',');
    }
}
