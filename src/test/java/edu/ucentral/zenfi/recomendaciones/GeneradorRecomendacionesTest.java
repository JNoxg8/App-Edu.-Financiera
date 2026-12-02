package edu.ucentral.zenfi.recomendaciones;

import edu.ucentral.zenfi.recomendaciones.dominio.modelo.GeneradorRecomendaciones;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.Recomendacion;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.ResumenMes;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.ResumenMes.GastoCategoria;
import edu.ucentral.zenfi.recomendaciones.dominio.modelo.TipoRecomendacion;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Pruebas unitarias de las reglas de HU012: sin Quarkus ni base de datos. */
class GeneradorRecomendacionesTest {

    private static List<Recomendacion> generar(String porcentajePresupuesto,
                                               GastoCategoria... categorias) {
        return GeneradorRecomendaciones.generar(new ResumenMes(
                porcentajePresupuesto == null ? null : new BigDecimal(porcentajePresupuesto),
                List.of(categorias)));
    }

    private static GastoCategoria categoria(String nombre, String porcentaje) {
        return new GastoCategoria(nombre, new BigDecimal(porcentaje));
    }

    private static List<TipoRecomendacion> tipos(List<Recomendacion> recomendaciones) {
        return recomendaciones.stream().map(Recomendacion::tipo).toList();
    }

    @ParameterizedTest(name = "{0} % del presupuesto -> {1}")
    @CsvSource({
            "0, ''",
            "79.99, ''",
            "80, PRESUPUESTO_80",
            "99.99, PRESUPUESTO_80",
            "100, PRESUPUESTO_100",
            "115, PRESUPUESTO_100"
    })
    @DisplayName("Alertas del presupuesto: 80 % y 100 %, y la del 100 % reemplaza a la del 80 %")
    void alertasDelPresupuesto(String porcentaje, String esperado) {
        List<TipoRecomendacion> obtenidos = tipos(generar(porcentaje));

        assertEquals(esperado.isEmpty() ? List.of() : List.of(TipoRecomendacion.valueOf(esperado)),
                obtenidos);
    }

    @Test
    @DisplayName("Una categoria con mas del 40 % genera una recomendacion con su nombre y porcentaje")
    void categoriaConcentrada() {
        List<Recomendacion> recomendaciones =
                generar(null, categoria("Entretenimiento", "45"), categoria("Transporte", "30"));

        assertEquals(1, recomendaciones.size());
        Recomendacion r = recomendaciones.get(0);
        assertEquals(TipoRecomendacion.CATEGORIA_CONCENTRADA, r.tipo());
        assertEquals("Entretenimiento", r.categoria());
        // El ejemplo de RQ-12
        assertEquals("El 45 % de tus gastos de este mes fueron en Entretenimiento, "
                + "revisa si puedes reducirlos.", r.mensaje());
    }

    @Test
    @DisplayName("Exactamente 40 % no cuenta; 40,01 % si")
    void umbralDeConcentracion() {
        assertTrue(generar(null, categoria("Hogar", "40"), categoria("Otros", "60"))
                .stream().noneMatch(r -> "Hogar".equals(r.categoria())));
        assertEquals(List.of("Hogar", "Otros"),
                generar(null, categoria("Hogar", "40.01"), categoria("Otros", "59.99"))
                        .stream().map(Recomendacion::categoria).toList());
    }

    @Test
    @DisplayName("Primero las alertas del presupuesto y luego las categorias")
    void orden() {
        List<Recomendacion> recomendaciones =
                generar("85", categoria("Alimentación", "70"), categoria("Hogar", "30"));

        assertEquals(List.of(TipoRecomendacion.PRESUPUESTO_80,
                TipoRecomendacion.CATEGORIA_CONCENTRADA), tipos(recomendaciones));
        assertEquals("Ya usaste el 85 % de tu presupuesto del mes: te estás acercando al límite.",
                recomendaciones.get(0).mensaje());
    }

    @Test
    @DisplayName("Si no se cumple ninguna condicion no hay recomendaciones")
    void sinRecomendaciones() {
        assertEquals(List.of(), generar(null));
        assertEquals(List.of(), generar("50", categoria("Hogar", "35"),
                categoria("Transporte", "35"), categoria("Otros", "30")));
    }

    @Test
    @DisplayName("Los porcentajes se escriben con maximo un decimal y coma decimal")
    void formatoDelPorcentaje() {
        assertEquals("Superaste tu presupuesto del mes: ya usaste el 115,5 %.",
                generar("115.46").get(0).mensaje());
        assertEquals("Alcanzaste el 100 % de tu presupuesto del mes.",
                generar("100.00").get(0).mensaje());
    }
}
