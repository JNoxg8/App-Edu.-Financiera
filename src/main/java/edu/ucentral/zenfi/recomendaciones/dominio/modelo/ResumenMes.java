package edu.ucentral.zenfi.recomendaciones.dominio.modelo;

import java.math.BigDecimal;
import java.util.List;

/**
 * Lo que HU012 necesita saber de los gastos del mes. Es un tipo propio del
 * modulo: asi el dominio de recomendaciones no depende de como el reporte
 * (HU025) arma sus datos.
 *
 * @param porcentajePresupuesto porcentaje del presupuesto utilizado, o null
 *                              si el mes no tiene presupuesto
 * @param categorias            gastos del mes por categoria, de mayor a menor
 */
public record ResumenMes(BigDecimal porcentajePresupuesto, List<GastoCategoria> categorias) {

    public ResumenMes {
        categorias = categorias == null ? List.of() : List.copyOf(categorias);
    }

    /**
     * @param porcentaje parte del total gastado del mes que representa la
     *                   categoria (0 a 100)
     */
    public record GastoCategoria(String categoria, BigDecimal porcentaje) {
    }
}
