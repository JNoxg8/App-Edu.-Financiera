package edu.ucentral.zenfi.presupuesto;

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
import java.time.YearMonth;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.anyOf;
import static org.hamcrest.Matchers.comparesEqualTo;
import static org.hamcrest.Matchers.is;

/**
 * Pruebas de integracion de HU024 (modificar el monto limite) contra H2.
 *
 * Usan una cuenta propia y el mes siguiente: asi no comparten presupuesto
 * ni gastos con PresupuestoRecursoTest, que trabaja en orden fijo sobre el
 * mes actual de la cuenta principal.
 */
@QuarkusTest
class ActualizarPresupuestoRecursoTest {

    private static final String CUENTA = "presupuesto-hu024@zenfi.co";
    private static final YearMonth MES = YearMonth.now().plusMonths(1);

    @BeforeAll
    static void configurarNumeros() {
        RestAssured.config = RestAssuredConfig.config()
                .jsonConfig(JsonConfig.jsonConfig()
                        .numberReturnType(JsonPathConfig.NumberReturnType.BIG_DECIMAL));
    }

    /** Cada prueba parte del presupuesto del mes con limite 1.000.000. */
    @BeforeEach
    void presupuestoInicial() {
        Sesiones.usar(CUENTA);
        given().contentType(ContentType.JSON)
                .body("""
                        {"mes": "%s", "montoLimite": 1000000}
                        """.formatted(MES))
                .when().post("/presupuestos")
                .then().statusCode(anyOf(is(201), is(409)));
        actualizar(MES.toString(), "1000000").statusCode(200);
    }

    private ValidatableResponse actualizar(String mes, String monto) {
        return given().contentType(ContentType.JSON)
                .body("""
                        {"montoLimite": %s}
                        """.formatted(monto))
                .when().put("/presupuestos/" + mes)
                .then();
    }

    @Test
    @DisplayName("PUT /presupuestos/{mes} cambia el limite, conserva el mes y GET lo refleja")
    void actualizarLimite() {
        actualizar(MES.toString(), "1500000")
                .statusCode(200)
                .body("mes", is(MES.toString()))
                .body("montoLimite", comparesEqualTo(new BigDecimal("1500000")));

        given().queryParam("mes", MES.toString())
                .when().get("/presupuestos")
                .then().statusCode(200)
                .body("montoLimite", comparesEqualTo(new BigDecimal("1500000")));
    }

    @Test
    @DisplayName("Un limite en cero o vacio responde 400 y conserva el anterior")
    void limiteInvalido() {
        actualizar(MES.toString(), "0")
                .statusCode(400)
                .body("error.codigo", is("VAL-400"));
        actualizar(MES.toString(), "null")
                .statusCode(400);

        given().queryParam("mes", MES.toString())
                .when().get("/presupuestos")
                .then().body("montoLimite", comparesEqualTo(new BigDecimal("1000000")));
    }

    @Test
    @DisplayName("Un mes sin presupuesto responde 404 y un mes mal escrito 400")
    void mesSinPresupuestoOInvalido() {
        actualizar(MES.plusMonths(1).toString(), "500000")
                .statusCode(404)
                .body("error.codigo", is("REC-404"));
        actualizar("2026-13", "500000")
                .statusCode(400);
    }
}
