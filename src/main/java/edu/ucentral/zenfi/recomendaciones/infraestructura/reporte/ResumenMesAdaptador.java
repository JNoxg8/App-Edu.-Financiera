package edu.ucentral.zenfi.recomendaciones.infraestructura.reporte;

import edu.ucentral.zenfi.presupuesto.dominio.modelo.EstadoPresupuesto;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.ResumenMes;
import edu.ucentral.zenfi.recomendaciones.dominio.puerto.ResumenMesPuerto;
import edu.ucentral.zenfi.reporte.aplicacion.ReporteServicio;
import edu.ucentral.zenfi.reporte.dominio.modelo.ReporteMensual;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;

import java.time.YearMonth;

/**
 * Adaptador de salida: traduce el reporte mensual (HU025) al ResumenMes de
 * HU012. Es la unica clase de recomendaciones que conoce el modulo reporte.
 */
@ApplicationScoped
public class ResumenMesAdaptador implements ResumenMesPuerto {

    @Inject
    ReporteServicio reportes;

    @Override
    public ResumenMes resumen(Long usuarioId, YearMonth mes) {
        ReporteMensual reporte = reportes.generar(usuarioId, mes);
        return new ResumenMes(
                reporte.getPresupuesto()
                        .map(EstadoPresupuesto::porcentajeUtilizado)
                        .orElse(null),
                reporte.getGastosPorCategoria().stream()
                        .map(g -> new ResumenMes.GastoCategoria(g.categoria(), g.porcentaje()))
                        .toList());
    }
}
