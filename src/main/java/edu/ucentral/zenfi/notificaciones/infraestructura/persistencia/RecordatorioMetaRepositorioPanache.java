

package edu.ucentral.zenfi.notificaciones.infraestructura.persistencia;

import edu.ucentral.zenfi.notificaciones.dominio.modelo.RecordatorioMeta;
import edu.ucentral.zenfi.notificaciones.dominio.repositorio.RecordatorioMetaRepositorio;
import io.quarkus.hibernate.orm.panache.PanacheRepository;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.persistence.LockModeType;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@ApplicationScoped
public class RecordatorioMetaRepositorioPanache
        implements RecordatorioMetaRepositorio, PanacheRepository<RecordatorioMeta> {

    @Override
    public RecordatorioMeta guardar(RecordatorioMeta recordatorio) {
        persist(recordatorio);
        return recordatorio;
    }

    @Override
    public Optional<RecordatorioMeta> buscarPorMetaAhorroId(Long metaAhorroId) {
        return find("metaAhorroId", metaAhorroId).firstResultOptional();
    }

    /**
     * SELECT ... FOR UPDATE. Si otra transaccion ya tiene la fila, esta
     * espera; cuando la otra confirma, PostgreSQL vuelve a evaluar el WHERE
     * sobre la fila nueva y, como proximoRecordatorio ya avanzo, la descarta.
     */
    @Override
    public List<RecordatorioMeta> buscarActivosVencidos(LocalDate fecha) {
        return find("activo = true and proximoRecordatorio <= ?1", fecha)
                .withLock(LockModeType.PESSIMISTIC_WRITE)
                .list();
    }

    @Override
    public List<RecordatorioMeta> buscarActivosVencidosDeUsuario(LocalDate fecha, Long usuarioId) {
        return find("""
                        activo = true and proximoRecordatorio <= ?1
                        and metaAhorroId in (select m.id from MetaAhorro m where m.usuarioId = ?2)
                        """, fecha, usuarioId)
                .withLock(LockModeType.PESSIMISTIC_WRITE)
                .list();
    }

    @Override
    public void actualizar(RecordatorioMeta recordatorio) {
        // Hibernate gestiona los cambios de entidades administradas
        // dentro de una transacción.
    }

    @Override
    public void eliminarPorMetaAhorroId(Long metaAhorroId) {
        delete("metaAhorroId", metaAhorroId);
    }
}
