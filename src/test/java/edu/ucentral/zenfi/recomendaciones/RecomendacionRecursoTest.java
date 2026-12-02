package edu.ucentral.zenfi.recomendaciones;

import edu.ucentral.zenfi.Sesiones;
import io.quarkus.test.junit.QuarkusTest;
import io.restassured.http.ContentType;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.anyOf;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.empty;
import static org.hamcrest.Matchers.is;

/**
 * Pruebas de integracion de HU012 contra H2, con cuentas propias para no
 * mezclar sus gastos con los de otras clases. Cada prueba borra al final
 * los movimientos que creo.
 */
@QuarkusTest
class RecomendacionRecursoTest {

    private static final String CON_PRESUPUESTO = "recomendaciones-hu012@zenfi.co";
    private static final String SIN_PRESUPUESTO = "recomendaciones-hu012-sin-presupuesto@zenfi.co";
    private static final String HOY = LocalDate.now().toString();

    private final List<String> creados = new ArrayList<>();

    @AfterEach
    void borrarMovimientos() {
        creados.forEach(id -> given().when().delete("/movimientos/" + id)
                .then().statusCode(204));
    }

    /** Usa la cuenta con presupuesto del mes actual de 1.000.000. */
    private void usarCuentaConPresupuesto() {
        Sesiones.usar(CON_PRESUPUESTO);
        given().contentType(ContentType.JSON)
                .body("""
                        {"mes": "%s", "montoLimite": 1000000}
                        """.formatted(YearMonth.now()))
                .when().post("/presupuestos")
                .then().statusCode(anyOf(is(201), is(409)));
    }

    private String categoria(String nombre) {
        return given().when().get("/categorias?tipo=GASTO")
                .then().statusCode(200)
                .extract().path("find { it.nombre == '%s' }.id".formatted(nombre)).toString();
    }

    private String gastar(String monto, String nombreCategoria) {
        String id = given().contentType(ContentType.JSON)
                .body("""
                        {"tipo": "GASTO", "monto": %s, "fecha": "%s", "categoriaId": %s}
                        """.formatted(monto, HOY, categoria(nombreCategoria)))
                .when().post("/movimientos")
                .then().statusCode(201)
                .extract().path("id").toString();
        creados.add(id);
        return id;
    }

    @Test
    @DisplayName("Sin gastos en el mes no hay recomendaciones")
    void sinGastos() {
        usarCuentaConPresupuesto();

        given().when().get("/recomendaciones")
                .then().statusCode(200)
                .body("", empty());
    }

    @Test
    @DisplayName("Al 85 % del presupuesto avisa que se acerca al limite y nombra la categoria dominante")
    void alertaDel80() {
        usarCuentaConPresupuesto();
        gastar("600000", "Entretenimiento");
        gastar("250000", "Transporte");

        given().when().get("/recomendaciones")
                .then().statusCode(200)
                .body("tipo", contains("PRESUPUESTO_80", "CATEGORIA_CONCENTRADA"))
                .body("[1].categoria", is("Entretenimiento"))
                .body("[1].mensaje", containsString("Entretenimiento"));
    }

    @Test
    @DisplayName("Al llegar al 100 % cambia la alerta, y desaparece al eliminar el gasto")
    void alertaDel100YDesaparece() {
        usarCuentaConPresupuesto();
        gastar("500000", "Alimentación");
        String grande = gastar("500000", "Transporte");

        given().when().get("/recomendaciones")
                .then().statusCode(200)
                .body("tipo", contains("PRESUPUESTO_100",
                        "CATEGORIA_CONCENTRADA", "CATEGORIA_CONCENTRADA"));

        given().when().delete("/movimientos/" + grande).then().statusCode(204);
        creados.remove(grande);

        // Queda 50 % del presupuesto, todo en Alimentación
        given().when().get("/recomendaciones")
                .then().statusCode(200)
                .body("tipo", contains("CATEGORIA_CONCENTRADA"))
                .body("[0].categoria", is("Alimentación"));
    }

    @Test
    @DisplayName("Sin presupuesto solo se evalua la concentracion por categoria")
    void sinPresupuesto() {
        Sesiones.usar(SIN_PRESUPUESTO);
        gastar("2000000", "Entretenimiento");

        given().when().get("/recomendaciones")
                .then().statusCode(200)
                .body("tipo", contains("CATEGORIA_CONCENTRADA"))
                .body("[0].mensaje", is("El 100 % de tus gastos de este mes fueron en "
                        + "Entretenimiento, revisa si puedes reducirlos."));
    }
}
