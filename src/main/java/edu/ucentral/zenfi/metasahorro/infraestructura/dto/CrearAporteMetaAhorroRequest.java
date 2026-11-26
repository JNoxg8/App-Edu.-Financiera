
package edu.ucentral.zenfi.metasahorro.infraestructura.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.time.LocalDate;

public record CrearAporteMetaAhorroRequest(

        @NotNull(message = "El monto es obligatorio")
        @DecimalMin(value = "0.01", message = "El aporte debe ser mayor que cero")
        // El aporte se anota como gasto en movimiento.monto, NUMERIC(12,2):
        // sin este limite un monto mayor desborda la columna y responde 500
        @Digits(integer = 10, fraction = 2, message = "El monto del aporte tiene un formato invalido")
        BigDecimal monto,

        @NotNull(message = "La fecha del aporte es obligatoria")
        LocalDate fecha

) {
}
