package edu.ucentral.zenfi.recomendaciones.infraestructura;

import edu.ucentral.zenfi.common.seguridad.UsuarioActual;
import edu.ucentral.zenfi.recomendaciones.aplicacion.RecomendacionServicio;
import edu.ucentral.zenfi.recomendaciones.infraestructura.dto.RecomendacionRespuestaDto;
import jakarta.inject.Inject;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import org.eclipse.microprofile.openapi.annotations.Operation;
import org.eclipse.microprofile.openapi.annotations.responses.APIResponse;
import org.eclipse.microprofile.openapi.annotations.security.SecurityRequirement;
import org.eclipse.microprofile.openapi.annotations.tags.Tag;

import java.time.YearMonth;
import java.util.List;

/** RQ-12: adaptador de entrada de las recomendaciones. Sin logica de negocio. */
@Path("/recomendaciones")
@Tag(name = "Recomendaciones", description = "RQ-12: recomendaciones financieras automaticas")
@Produces(MediaType.APPLICATION_JSON)
@SecurityRequirement(name = "token")
public class RecomendacionRecurso {

    /** Usuario de la peticion: lo identifica FiltroAutenticacion con el token. */
    @Inject
    UsuarioActual usuarioActual;

    @Inject
    RecomendacionServicio servicio;

    @GET
    @Operation(
            summary = "Recomendaciones del mes actual",
            description = "Alertas al llegar al 80 % y al 100 % del presupuesto del mes, y "
                    + "una recomendacion por cada categoria con mas del 40 % de los gastos. "
                    + "Lista vacia si no se cumple ninguna condicion")
    @APIResponse(responseCode = "200", description = "Recomendaciones (puede ser una lista vacia)")
    public List<RecomendacionRespuestaDto> recomendaciones() {
        return servicio.generar(usuarioActual.id(), YearMonth.now()).stream()
                .map(RecomendacionRespuestaDto::desde)
                .toList();
    }
}
