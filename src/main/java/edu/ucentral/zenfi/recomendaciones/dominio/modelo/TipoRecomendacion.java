package edu.ucentral.zenfi.recomendaciones.dominio.modelo;

/**
 * HU012: las tres condiciones que generan una recomendacion. La app usa el
 * tipo para elegir el color y el icono de cada aviso.
 */
public enum TipoRecomendacion {

    /** Lo gastado llego al 80 % del presupuesto del mes, sin alcanzar el 100 %. */
    PRESUPUESTO_80,

    /** Lo gastado llego al 100 % del presupuesto del mes (o lo supero). */
    PRESUPUESTO_100,

    /** Una sola categoria representa mas del 40 % de los gastos del mes. */
    CATEGORIA_CONCENTRADA
}
