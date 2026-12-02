package edu.ucentral.zenfi.metasahorro.infraestructura.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * HU020 (RQ-20): datos editables de una meta de ahorro.
 *
 * El monto inicial NO esta aqui a proposito: ya quedo registrado como el
 * primer aporte, y el requisito dice que los aportes no se modifican.
 */
public record ActualizarMetaAhorroRequest(

        @NotBlank(message = "El nombre es obligatorio")
        @Size(max = 100, message = "El nombre no puede superar los 100 caracteres")
        String nombre,

        @NotNull(message = "El monto objetivo es obligatorio")
        @DecimalMin(value = "0.01", message = "El monto objetivo debe ser mayor que 0")
        @Digits(integer = 10, fraction = 2, message = "El monto objetivo tiene un formato invalido")
        BigDecimal montoObjetivo,

        @NotNull(message = "La fecha límite es obligatoria")
        LocalDate fechaLimite
) {
}
