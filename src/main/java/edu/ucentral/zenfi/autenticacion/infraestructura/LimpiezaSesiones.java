package edu.ucentral.zenfi.autenticacion.infraestructura;

import edu.ucentral.zenfi.autenticacion.aplicacion.AutenticacionServicio;
import io.quarkus.logging.Log;
import io.quarkus.runtime.StartupEvent;
import io.quarkus.scheduler.Scheduled;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.enterprise.event.Observes;
import jakarta.inject.Inject;

/**
 * Borra las sesiones vencidas una vez al dia y al arrancar. En el plan
 * gratuito de Render el servidor se apaga sin trafico y el cron casi nunca
 * lo encuentra despierto, por eso tambien se limpia al iniciar.
 */
@ApplicationScoped
public class LimpiezaSesiones {

    @Inject
    AutenticacionServicio autenticacion;

    @Scheduled(cron = "0 0 3 * * ?", timeZone = "America/Bogota")
    void limpiarCadaDia() {
        limpiar();
    }

    /**
     * Una excepcion en un observer de StartupEvent aborta el arranque de
     * Quarkus. La limpieza es solo mantenimiento: si la base aun no responde
     * (Render despierta el servicio antes que Postgres), se registra y la
     * aplicacion arranca igual; el cron diario lo vuelve a intentar.
     */
    void alIniciar(@Observes StartupEvent evento) {
        try {
            limpiar();
        } catch (RuntimeException ex) {
            Log.warn("No se pudieron limpiar las sesiones vencidas al arrancar", ex);
        }
    }

    private void limpiar() {
        long borradas = autenticacion.limpiarSesionesVencidas();
        if (borradas > 0) {
            Log.infof("Sesiones vencidas eliminadas: %d", borradas);
        }
    }
}
