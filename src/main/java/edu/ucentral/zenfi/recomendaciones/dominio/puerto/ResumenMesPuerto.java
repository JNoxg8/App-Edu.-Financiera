package edu.ucentral.zenfi.recomendaciones.dominio.puerto;

import edu.ucentral.zenfi.recomendaciones.dominio.modelo.ResumenMes;

import java.time.YearMonth;

/**
 * Puerto de salida: los gastos del mes que necesita HU012. Lo implementa
 * ResumenMesAdaptador con el reporte mensual (HU025), que ya cruza los
 * gastos por categoria con el presupuesto usando un solo total gastado.
 */
public interface ResumenMesPuerto {

    ResumenMes resumen(Long usuarioId, YearMonth mes);
}
