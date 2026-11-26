
package edu.ucentral.zenfi.notificaciones.dominio.repositorio;

import edu.ucentral.zenfi.notificaciones.dominio.modelo.RecordatorioMeta;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface RecordatorioMetaRepositorio {

    RecordatorioMeta guardar(RecordatorioMeta recordatorio);

    Optional<RecordatorioMeta> buscarPorMetaAhorroId(Long metaAhorroId);

    /**
     * Recordatorios activos cuya fecha ya llego, con las filas bloqueadas
     * hasta el fin de la transaccion: dos procesos simultaneos no generan
     * la misma notificacion dos veces.
     */
    List<RecordatorioMeta> buscarActivosVencidos(LocalDate fecha);

    /** Igual que buscarActivosVencidos, solo de las metas del usuario. */
    List<RecordatorioMeta> buscarActivosVencidosDeUsuario(LocalDate fecha, Long usuarioId);

    void actualizar(RecordatorioMeta recordatorio);

    void eliminarPorMetaAhorroId(Long metaAhorroId);
}
