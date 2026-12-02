package edu.ucentral.zenfi.perfil;

import edu.ucentral.zenfi.Sesiones;
import io.quarkus.test.junit.QuarkusTest;
import io.restassured.http.ContentType;
import io.restassured.response.ValidatableResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static io.restassured.RestAssured.given;
import static org.hamcrest.Matchers.anyOf;
import static org.hamcrest.Matchers.is;

/**
 * Pruebas de integracion de HU013 (actualizar perfil) contra H2.
 *
 * Usan cuentas propias: PerfilRecursoTest prueba la creacion con la cuenta
 * principal en un orden fijo, y estas pruebas no deben alterarlo.
 */
@QuarkusTest
class ActualizarPerfilRecursoTest {

    private static final String CUENTA = "perfil-hu013@zenfi.co";
    private static final String CUENTA_SIN_PERFIL = "perfil-hu013-sin-perfil@zenfi.co";

    /** Cada prueba parte de un perfil conocido, creado o restablecido. */
    @BeforeEach
    void perfilInicial() {
        Sesiones.usar(CUENTA);
        String inicial = """
                {"nombre": "Ana", "moneda": "COP", "nivel": "BASICO"}
                """;
        given().contentType(ContentType.JSON).body(inicial)
                .when().post("/perfil")
                .then().statusCode(anyOf(is(201), is(409)));
        actualizar(inicial).statusCode(200);
    }

    private ValidatableResponse actualizar(String cuerpo) {
        return given().contentType(ContentType.JSON).body(cuerpo)
                .when().put("/perfil")
                .then();
    }

    @Test
    @DisplayName("PUT /perfil cambia nombre, moneda y nivel, y GET devuelve los datos nuevos")
    void actualizarPerfil() {
        actualizar("""
                {"nombre": "  Ana Maria ", "moneda": "USD", "nivel": "AVANZADO"}
                """)
                .statusCode(200)
                .body("nombre", is("Ana Maria"))
                .body("moneda", is("USD"))
                .body("simboloMoneda", is("US$"))
                .body("nivel", is("AVANZADO"));

        given().when().get("/perfil")
                .then().statusCode(200)
                .body("nombre", is("Ana Maria"))
                .body("moneda", is("USD"))
                .body("nivel", is("AVANZADO"));
    }

    @Test
    @DisplayName("Con un campo vacio responde 400 y conserva los datos anteriores")
    void camposObligatorios() {
        actualizar("""
                {"nombre": " ", "moneda": "EUR", "nivel": "AVANZADO"}
                """)
                .statusCode(400)
                .body("error.codigo", is("VAL-400"));
        actualizar("""
                {"nombre": "Ana", "nivel": "AVANZADO"}
                """)
                .statusCode(400);

        given().when().get("/perfil")
                .then().statusCode(200)
                .body("nombre", is("Ana"))
                .body("moneda", is("COP"))
                .body("nivel", is("BASICO"));
    }

    @Test
    @DisplayName("Actualizar sin haber creado el perfil responde 404 (REC-404)")
    void sinPerfil() {
        Sesiones.usar(CUENTA_SIN_PERFIL);

        actualizar("""
                {"nombre": "Luis", "moneda": "COP", "nivel": "BASICO"}
                """)
                .statusCode(404)
                .body("error.codigo", is("REC-404"));
    }
}
