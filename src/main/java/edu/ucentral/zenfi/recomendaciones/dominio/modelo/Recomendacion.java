package edu.ucentral.zenfi.recomendaciones.dominio.modelo;

import java.math.BigDecimal;

/**
 * HU012: un aviso para el usuario. Se calcula en cada consulta y no se
 * guarda: por eso desaparece solo cuando su condicion deja de cumplirse.
 *
 * @param categoria  nombre de la categoria (solo en CATEGORIA_CONCENTRADA)
 * @param porcentaje porcentaje del presupuesto utilizado, o parte de los
 *                   gastos del mes que representa la categoria (0 a 100)
 */
public record Recomendacion(
        TipoRecomendacion tipo,
        String mensaje,
        String categoria,
        BigDecimal porcentaje
) {
}
