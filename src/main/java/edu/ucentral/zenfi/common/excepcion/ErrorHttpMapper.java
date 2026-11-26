package edu.ucentral.zenfi.common.excepcion;

import edu.ucentral.zenfi.common.infraestructura.ResponseApi;
import edu.ucentral.zenfi.common.infraestructura.ResponseApiError;
import io.quarkus.logging.Log;
import jakarta.ws.rs.WebApplicationException;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.HttpHeaders;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.core.UriInfo;
import jakarta.ws.rs.ext.ExceptionMapper;
import jakarta.ws.rs.ext.Provider;

import java.util.List;

/**
 * Errores HTTP que lanza el propio framework: metodo no permitido (405),
 * tipo de contenido no soportado (415), JSON mal escrito (400), etc.
 * Conserva el codigo HTTP y los encabezados originales (Allow en un 405,
 * WWW-Authenticate en un 401, Retry-After en un 503...), pero responde con
 * el formato ResponseApi para que el cliente Flutter lea siempre la misma
 * estructura.
 */
@Provider
public class ErrorHttpMapper implements ExceptionMapper<WebApplicationException> {

    @Context
    UriInfo uriInfo;

    @Override
    public Response toResponse(WebApplicationException ex) {
        return responder(ex, uriInfo.getPath());
    }

    static Response responder(WebApplicationException ex, String path) {
        Response original = ex.getResponse();
        int status = original.getStatus();
        if (status < 400) {
            // Una redireccion (RedirectionException) no es un error: se
            // devuelve tal cual, con su encabezado Location.
            return original;
        }

        ResponseApi cuerpo;
        if (status >= 500) {
            // El detalle tecnico de un 5xx no se le muestra al cliente,
            // pero la excepcion completa si va al log.
            cuerpo = ErrorInesperadoMapper.cuerpoInterno(ex, path, status);
        } else {
            String mensaje = mensaje(status);
            Log.warnf("Error HTTP %d en %s", status, path);
            ResponseApiError error = ResponseApiError.builder()
                    .mensaje(mensaje)
                    .codigo("HTTP-" + status)
                    .detalles(List.of())
                    .build();
            cuerpo = ResponseApi.deError(status, titulo(status), mensaje, path, error);
        }

        // fromResponse copia los encabezados originales; solo se reemplaza
        // el cuerpo. Content-Length se quita porque describia el cuerpo viejo.
        return Response.fromResponse(original)
                .header(HttpHeaders.CONTENT_LENGTH, null)
                .type(MediaType.APPLICATION_JSON_TYPE)
                .entity(cuerpo)
                .build();
    }

    static String titulo(int status) {
        return switch (status) {
            case 401 -> "No autenticado";
            case 403 -> "Acceso denegado";
            case 404 -> "Recurso no encontrado";
            case 405 -> "Metodo no permitido";
            case 406 -> "Formato no aceptable";
            case 415 -> "Tipo de contenido no soportado";
            default -> "Peticion invalida";
        };
    }

    private static String mensaje(int status) {
        return switch (status) {
            case 400 -> "La peticion tiene un formato invalido";
            case 401 -> "Debe iniciar sesion para acceder a este recurso";
            case 403 -> "No tiene permiso para acceder a este recurso";
            case 404 -> "El recurso solicitado no existe";
            case 405 -> "Metodo HTTP no permitido para esta ruta";
            case 406 -> "No se puede responder en el formato solicitado";
            case 415 -> "Tipo de contenido no soportado: envie JSON";
            default -> "No se pudo procesar la peticion";
        };
    }
}
