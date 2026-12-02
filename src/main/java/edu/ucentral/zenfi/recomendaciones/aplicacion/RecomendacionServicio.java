package edu.ucentral.zenfi.recomendaciones.aplicacion;

import edu.ucentral.zenfi.recomendaciones.dominio.modelo.GeneradorRecomendaciones;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.Recomendacion;
import edu.ucentral.zenfi.recomendaciones.dominio.puerto.ResumenMesPuerto;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import java.time.YearMonth;
import java.util.List;

/**
 * Capa de aplicacion de HU012: pide los gastos del mes al puerto y deja que
 * el dominio decida que recomendaciones aplican.
 *
 * Nada se guarda: las recomendaciones se calculan en cada consulta, asi
 * reflejan al instante cualquier movimiento registrado, modificado o
 * eliminado, y una alerta desaparece sola cuando su condicion deja de
 * cumplirse.
 */
@ApplicationScoped
public class RecomendacionServicio {

    @Inject
    ResumenMesPuerto resumenes;

    public List<Recomendacion> generar(Long usuarioId, YearMonth mes) {
        return GeneradorRecomendaciones.generar(resumenes.resumen(usuarioId, mes));
    }
}
