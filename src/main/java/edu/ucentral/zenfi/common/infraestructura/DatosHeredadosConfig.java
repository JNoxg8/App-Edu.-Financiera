package edu.ucentral.zenfi.common.infraestructura;

import io.smallrye.config.ConfigMapping;

import java.util.Optional;

/**
 * Configuracion de la migracion de datos creados antes de existir las
 * cuentas (ver MigracionDatosSinUsuario).
 *
 * zenfi.datos-heredados.correo (variable ZENFI_DATOS_HEREDADOS_CORREO):
 * correo de la cuenta que debe recibir esos datos. Si no se define, los
 * datos quedan sin dueno y nadie los ve.
 */
@ConfigMapping(prefix = "zenfi.datos-heredados")
public interface DatosHeredadosConfig {

    Optional<String> correo();
}
