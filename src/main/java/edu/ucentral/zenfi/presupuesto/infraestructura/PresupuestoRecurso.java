package edu.ucentral.zenfi.presupuesto.infraestructura;

import edu.ucentral.zenfi.presupuesto.aplicacion.PresupuestoServicio;
import edu.ucentral.zenfi.presupuesto.infraestructura.dto.ActualizarPresupuestoDto;
import edu.ucentral.zenfi.presupuesto.infraestructura.dto.CrearPresupuestoDto;
import edu.ucentral.zenfi.presupuesto.infraestructura.dto.PresupuestoRespuestaDto;
import jakarta.inject.Inject;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Pattern;
import jakarta.ws.rs.Consumes;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.PUT;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.PathParam;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.QueryParam;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import org.eclipse.microprofile.openapi.annotations.Operation;
import org.eclipse.microprofile.openapi.annotations.parameters.Parameter;
import org.eclipse.microprofile.openapi.annotations.responses.APIResponse;
import org.eclipse.microprofile.openapi.annotations.tags.Tag;

import java.time.YearMonth;
import edu.ucentral.zenfi.common.seguridad.UsuarioActual;
import org.eclipse.microprofile.openapi.annotations.security.SecurityRequirement;

/**
 * RQ-11: adaptador de entrada. Traduce HTTP a llamadas al servicio.
 *
 * Aqui no hay logica de negocio: solo convierte el texto "AAAA-MM" en
 * YearMonth, llama al servicio y convierte dominio -> DTO de respuesta.
 */
@Path("/presupuestos")
@Tag(name = "Presupuesto", description = "RQ-11: presupuesto mensual")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
@SecurityRequirement(name = "token")
public class PresupuestoRecurso {

    /** Usuario de la peticion: lo identifica FiltroAutenticacion con el token. */
    @Inject
    UsuarioActual usuarioActual;

    @Inject
    PresupuestoServicio servicio;

    @POST
    @Operation(
            summary = "Definir el presupuesto de un mes",
            description = "Solo uno por mes, para el mes actual o uno futuro. Devuelve lo "
                    + "gastado en el mes y el porcentaje utilizado")
    @APIResponse(responseCode = "201", description = "Presupuesto creado")
    @APIResponse(responseCode = "400", description = "Datos de entrada invalidos")
    @APIResponse(responseCode = "409", description = "El mes ya tiene presupuesto o ya paso")
    public Response crear(@Valid CrearPresupuestoDto dto) {
        PresupuestoRespuestaDto creado = PresupuestoRespuestaDto.desde(
                servicio.crear(usuarioActual.id(), YearMonth.parse(dto.mes()), dto.montoLimite()));

        return Response.status(Response.Status.CREATED)
                .entity(creado)
                .build();
    }

    @PUT
    @Path("/{mes}")
    @Operation(
            summary = "Modificar el monto limite del presupuesto de un mes",
            description = "HU024: solo cambia el monto limite; el mes se mantiene. Devuelve "
                    + "lo gastado y el porcentaje utilizado recalculados con el nuevo limite")
    @APIResponse(responseCode = "200", description = "Presupuesto actualizado")
    @APIResponse(responseCode = "400", description = "Monto o mes invalidos")
    @APIResponse(responseCode = "404", description = "El mes no tiene presupuesto")
    @APIResponse(responseCode = "409", description = "El mes del presupuesto ya termino")
    public PresupuestoRespuestaDto actualizar(
            @Parameter(description = "Mes del presupuesto en formato AAAA-MM")
            @PathParam("mes")
            @Pattern(regexp = "\\d{4}-(0[1-9]|1[0-2])", message = "El mes debe tener el formato AAAA-MM")
            String mes,
            @Valid ActualizarPresupuestoDto dto) {
        return PresupuestoRespuestaDto.desde(servicio.actualizar(
                usuarioActual.id(), YearMonth.parse(mes), dto.montoLimite()));
    }

    @GET
    @Operation(
            summary = "Consultar el presupuesto de un mes",
            description = "Calcula lo gastado sumando los movimientos de tipo gasto del mes "
                    + "(incluidos los abonos a deudas) y el porcentaje utilizado")
    @APIResponse(responseCode = "200", description = "Presupuesto con lo gastado")
    @APIResponse(responseCode = "400", description = "El mes tiene un formato invalido")
    @APIResponse(responseCode = "404", description = "El mes no tiene presupuesto")
    public PresupuestoRespuestaDto consultar(
            @Parameter(description = "Mes en formato AAAA-MM. Si se omite, el mes actual")
            @QueryParam("mes")
            @Pattern(regexp = "\\d{4}-(0[1-9]|1[0-2])", message = "El mes debe tener el formato AAAA-MM")
            String mes) {
        YearMonth consultado = (mes == null) ? YearMonth.now() : YearMonth.parse(mes);
        return PresupuestoRespuestaDto.desde(servicio.consultar(usuarioActual.id(), consultado));
    }
}
