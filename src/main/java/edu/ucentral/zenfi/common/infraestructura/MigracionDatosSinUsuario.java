package edu.ucentral.zenfi.common.infraestructura;

import io.quarkus.logging.Log;
import io.quarkus.narayana.jta.QuarkusTransaction;
import io.quarkus.runtime.StartupEvent;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.enterprise.event.Observes;
import jakarta.inject.Inject;
import jakarta.persistence.EntityManager;

import java.util.List;
import java.util.Locale;
import java.util.Optional;

/**
 * Antes de existir las cuentas, todo pertenecia al usuario fijo 1: las
 * deudas, movimientos, presupuestos, categorias personalizadas y el perfil
 * guardaban usuario_id = 1, y las metas y notificaciones no tenian dueno.
 *
 * No se puede suponer que la cuenta con id 1 es del dueno original: en un
 * despliegue publico, el id 1 le toca a quien se registre primero, y esa
 * persona heredaria los datos de otro. Por eso, al arrancar:
 *
 * 1. Si NO existe la cuenta 1, los datos del usuario fijo 1 pasan al
 *    dueno configurado (zenfi.datos-heredados.correo) o, si no hay, al
 *    dueno centinela 0, que ninguna cuenta puede tener (los ids empiezan
 *    en 1). Asi la primera cuenta que se registre no hereda nada.
 * 2. Si hay dueno configurado, recibe tambien los datos que quedaron en el
 *    centinela 0 y las metas y notificaciones sin dueno.
 *
 * Es idempotente: despues de la primera vez no quedan filas que mover.
 * Si falla, solo se registra: no debe impedir que la aplicacion arranque.
 */
@ApplicationScoped
public class MigracionDatosSinUsuario {

    static final long USUARIO_ORIGINAL = 1L;
    static final long SIN_DUENO = 0L;

    /** Cambio de dueno en cada entidad que guarda el campo usuarioId. */
    private static final List<String> CAMBIOS_DE_DUENO = List.of(
            "update DeudaEntity set usuarioId = :hacia where usuarioId = :desde",
            "update MovimientoEntity set usuarioId = :hacia where usuarioId = :desde",
            "update PresupuestoEntity set usuarioId = :hacia where usuarioId = :desde",
            // Las categorias predefinidas tienen usuarioId null: no se tocan
            "update CategoriaEntity set usuarioId = :hacia where usuarioId = :desde",
            "update MetaAhorro set usuarioId = :hacia where usuarioId = :desde",
            "update Notificacion set usuarioId = :hacia where usuarioId = :desde");

    /** Metas y notificaciones creadas antes de que tuvieran dueno. */
    private static final List<String> ASIGNAR_SIN_DUENO = List.of(
            "update MetaAhorro set usuarioId = :dueno where usuarioId is null",
            "update Notificacion set usuarioId = :dueno where usuarioId is null");

    @Inject
    EntityManager em;

    @Inject
    DatosHeredadosConfig config;

    void alIniciar(@Observes StartupEvent evento) {
        try {
            QuarkusTransaction.requiringNew().run(this::migrar);
        } catch (RuntimeException ex) {
            Log.error("No se pudieron migrar los datos creados antes de las cuentas", ex);
        }
    }

    void migrar() {
        Long dueno = config.correo().flatMap(this::idDeCuenta).orElse(null);
        if (config.correo().isPresent() && dueno == null) {
            Log.warn("zenfi.datos-heredados.correo no corresponde a ninguna cuenta;"
                    + " los datos heredados quedan sin dueno");
        }

        if (!existeCuenta(USUARIO_ORIGINAL)) {
            cambiarDueno(USUARIO_ORIGINAL, dueno != null ? dueno : SIN_DUENO);
        }
        if (dueno != null) {
            cambiarDueno(SIN_DUENO, dueno);
            int sinDueno = 0;
            for (String jpql : ASIGNAR_SIN_DUENO) {
                sinDueno += em.createQuery(jpql)
                        .setParameter("dueno", dueno)
                        .executeUpdate();
            }
            if (sinDueno > 0) {
                Log.infof("Metas y notificaciones sin dueno asignadas a la cuenta %d: %d",
                        dueno, sinDueno);
            }
        }
    }

    private void cambiarDueno(long desde, long hacia) {
        if (desde == hacia) {
            return;
        }
        int filas = 0;
        for (String jpql : CAMBIOS_DE_DUENO) {
            filas += em.createQuery(jpql)
                    .setParameter("hacia", hacia)
                    .setParameter("desde", desde)
                    .executeUpdate();
        }
        // El perfil usa el id del usuario como llave primaria. SQL nativo
        // porque se modifica la llave; no se pisa un perfil que ya exista.
        filas += em.createNativeQuery("""
                        update perfil set id = :hacia
                        where id = :desde
                          and not exists (select 1 from perfil p where p.id = :hacia)
                        """)
                .setParameter("hacia", hacia)
                .setParameter("desde", desde)
                .executeUpdate();
        if (filas > 0) {
            Log.infof("Datos heredados movidos del usuario %d al %d: %d filas", desde, hacia, filas);
        }
    }

    private boolean existeCuenta(long id) {
        return em.createQuery("select count(c) from CuentaEntity c where c.id = :id", Long.class)
                .setParameter("id", id)
                .getSingleResult() > 0;
    }

    private Optional<Long> idDeCuenta(String correo) {
        return em.createQuery("select c.id from CuentaEntity c where lower(c.correo) = :correo", Long.class)
                .setParameter("correo", correo.trim().toLowerCase(Locale.ROOT))
                .getResultStream()
                .findFirst();
    }
}
