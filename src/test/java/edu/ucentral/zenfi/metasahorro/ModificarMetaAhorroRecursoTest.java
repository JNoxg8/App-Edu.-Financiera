package edu.ucentral.zenfi.metasahorro;

import edu.ucentral.zenfi.Sesiones;
import io.quarkus.test.junit.QuarkusTest;
import io.restassured.RestAssured;
import io.restassured.config.JsonConfig;
import io.restassured.config.RestAssuredConfig;
import io.restassured.http.ContentType;
import io.restassured.path.json.config.JsonPathConfig;
import io.restassured.response.ValidatableResponse;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.comparesEqualTo;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;

/**
 * Pruebas de integracion de HU020 (modificar meta de ahorro) contra H2.
 * Cada prueba crea su propia meta, asi no dependen del orden.
 */
@QuarkusTest
class ModificarMetaAhorroRecursoTest {

    private static final LocalDate HOY = LocalDate.now();

    @BeforeAll
    static void configurarNumeros() {
        RestAssured.config = RestAssuredConfig.config()
                .jsonConfig(JsonConfig.jsonConfig()
                        .numberReturnType(JsonPathConfig.NumberReturnType.BIG_DECIMAL));
    }

    @BeforeEach
    void iniciarSesion() {
        Sesiones.usarCuentaPrincipal();
    }

    private int crearMeta(String objetivo, String inicial) {
        return given()
                .contentType(ContentType.JSON)
                .body("""
                        {"nombre": "Viaje", "montoObjetivo": %s,
                         "fechaLimite": "%s", "montoInicial": %s}
                        """.formatted(objetivo, HOY.plusMonths(6), inicial))
                .when().post("/metas-ahorro")
                .then().statusCode(201)
                .extract().path("id");
    }

    private ValidatableResponse modificar(int metaId, String nombre, String objetivo,
                                          LocalDate fechaLimite) {
        return given()
                .contentType(ContentType.JSON)
                .body("""
                        {"nombre": "%s", "montoObjetivo": %s, "fechaLimite": "%s"}
                        """.formatted(nombre, objetivo, fechaLimite))
                .when().put("/metas-ahorro/%d".formatted(metaId))
                .then();
    }

    @Test
    @DisplayName("Cambia nombre, objetivo y fecha, y conserva el acumulado y los aportes")
    void modificarDatos() {
        int id = crearMeta("1000", "200");
        LocalDate nuevaFecha = HOY.plusMonths(10);

        modificar(id, "Viaje a Cartagena", "3000", nuevaFecha)
                .statusCode(200)
                .body("nombre", is("Viaje a Cartagena"))
                .body("estado", is("ACTIVA"));

        // Los montos se comprueban releyendo la meta: asi se verifica lo
        // que quedo guardado en la base, no solo lo que se respondio.
        String meta = "find { it.id == %d }.".formatted(id);
        given().when().get("/metas-ahorro")
                .then().statusCode(200)
                .body(meta + "montoObjetivo", comparesEqualTo(new BigDecimal("3000")))
                .body(meta + "fechaLimite", is(nuevaFecha.toString()))
                .body(meta + "montoInicial", comparesEqualTo(new BigDecimal("200")))
                .body(meta + "montoAcumulado", comparesEqualTo(new BigDecimal("200")));

        given().when().get("/metas-ahorro/%d/aportes".formatted(id))
                .then().statusCode(200)
                .body("", hasSize(1))
                .body("[0].monto", comparesEqualTo(new BigDecimal("200")));
    }

    @Test
    @DisplayName("Si lo ahorrado alcanza el nuevo objetivo, la meta queda COMPLETADA")
    void bajarObjetivoCompleta() {
        int id = crearMeta("1000", "600");

        modificar(id, "Viaje", "600", HOY.plusMonths(6))
                .statusCode(200)
                .body("estado", is("COMPLETADA"));
    }

    @Test
    @DisplayName("Una fecha limite de hoy o anterior responde 409 y no guarda cambios")
    void fechaNoPosterior() {
        int id = crearMeta("1000", "0");

        modificar(id, "Otro nombre", "2000", HOY)
                .statusCode(409)
                .body("error.codigo", is("NEG-409"));

        given().when().get("/metas-ahorro")
                .then().body("find { it.id == %d }.nombre".formatted(id), is("Viaje"));
    }

    @Test
    @DisplayName("Nombre vacio o monto objetivo en cero responden 400")
    void datosInvalidos() {
        int id = crearMeta("1000", "0");

        modificar(id, " ", "2000", HOY.plusMonths(1))
                .statusCode(400)
                .body("error.codigo", is("VAL-400"));
        modificar(id, "Viaje", "0", HOY.plusMonths(1))
                .statusCode(400)
                .body("error.codigo", is("VAL-400"));
    }

    @Test
    @DisplayName("La meta de otro usuario o una inexistente responden 404")
    void metaAjenaOInexistente() {
        int id = crearMeta("1000", "0");

        Sesiones.usar("otro-metas-hu020@zenfi.co");
        modificar(id, "Ajena", "2000", HOY.plusMonths(1))
                .statusCode(404)
                .body("error.codigo", is("REC-404"));

        Sesiones.usarCuentaPrincipal();
        modificar(999999, "Viaje", "2000", HOY.plusMonths(1))
                .statusCode(404);
        given().when().get("/metas-ahorro")
                .then().body("find { it.id == %d }.nombre".formatted(id), is("Viaje"));
    }
}
