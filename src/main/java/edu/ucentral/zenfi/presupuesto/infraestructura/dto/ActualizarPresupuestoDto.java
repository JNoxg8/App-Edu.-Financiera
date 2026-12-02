package edu.ucentral.zenfi.presupuesto.infraestructura.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

/**
 * HU024 (RQ-24): nuevo monto limite del presupuesto.
 *
 * El mes NO esta aqui a proposito: va en la ruta y no se puede cambiar.
 */
public record ActualizarPresupuestoDto(

        @NotNull(message = "El monto limite es requerido")
        @DecimalMin(value = "0.01", message = "El monto limite debe ser mayor a cero")
        @Digits(integer = 10, fraction = 2, message = "El monto limite tiene un formato invalido")
        BigDecimal montoLimite
) {
}
