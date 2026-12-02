package edu.ucentral.zenfi.recomendaciones.infraestructura.dto;

import edu.ucentral.zenfi.recomendaciones.dominio.modelo.Recomendacion;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.TipoRecomendacion;

import java.math.BigDecimal;

/** HU012: una recomendacion tal como la recibe la app. */
public record RecomendacionRespuestaDto(
        TipoRecomendacion tipo,
        String mensaje,
        String categoria,
        BigDecimal porcentaje
) {

    public static RecomendacionRespuestaDto desde(Recomendacion r) {
        return new RecomendacionRespuestaDto(r.tipo(), r.mensaje(), r.categoria(), r.porcentaje());
    }
}
