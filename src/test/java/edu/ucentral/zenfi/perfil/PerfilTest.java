package edu.ucentral.zenfi.perfil;

import edu.ucentral.zenfi.common.excepcion.ReglaNegocioException;
import edu.ucentral.zenfi.perfil.dominio.modelo.Moneda;
import edu.ucentral.zenfi.perfil.dominio.modelo.NivelConocimiento;
import edu.ucentral.zenfi.perfil.dominio.modelo.Perfil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

/** Pruebas unitarias del dominio: sin Quarkus ni base de datos. */
class PerfilTest {

    @Test
    @DisplayName("Crea el perfil con los datos de HU001 y quita espacios al nombre")
    void crearPerfilValido() {
        Perfil perfil = Perfil.crear(1L, "  Ana Gomez  ", Moneda.COP, NivelConocimiento.BASICO);

        assertEquals(1L, perfil.getId());
        assertEquals("Ana Gomez", perfil.getNombre());
        assertEquals(Moneda.COP, perfil.getMoneda());
        assertEquals(NivelConocimiento.BASICO, perfil.getNivel());
        assertNotNull(perfil.getFechaCreacion());
    }

    @Test
    @DisplayName("Rechaza un nombre vacio o con solo espacios")
    void nombreVacio() {
        assertThrows(ReglaNegocioException.class,
                () -> Perfil.crear(1L, "   ", Moneda.COP, NivelConocimiento.BASICO));
        assertThrows(ReglaNegocioException.class,
                () -> Perfil.crear(1L, null, Moneda.COP, NivelConocimiento.BASICO));
    }

    @Test
    @DisplayName("Rechaza un nombre de mas de 80 caracteres")
    void nombreMuyLargo() {
        String largo = "a".repeat(81);
        assertThrows(ReglaNegocioException.class,
                () -> Perfil.crear(1L, largo, Moneda.COP, NivelConocimiento.BASICO));
    }

    @Test
    @DisplayName("Exige seleccionar moneda y nivel")
    void monedaYNivelObligatorios() {
        assertThrows(ReglaNegocioException.class,
                () -> Perfil.crear(1L, "Ana", null, NivelConocimiento.BASICO));
        assertThrows(ReglaNegocioException.class,
                () -> Perfil.crear(1L, "Ana", Moneda.USD, null));
    }

    @Test
    @DisplayName("Cada moneda expone su simbolo")
    void simbolosDeMoneda() {
        assertEquals("$", Moneda.COP.getSimbolo());
        assertEquals("US$", Moneda.USD.getSimbolo());
        assertEquals("€", Moneda.EUR.getSimbolo());
    }

    @Test
    @DisplayName("HU013: modificar devuelve un perfil nuevo con el mismo id y fecha de creacion")
    void modificarPerfil() {
        Perfil original = Perfil.crear(1L, "Ana", Moneda.COP, NivelConocimiento.BASICO);

        Perfil modificado = original.modificar("  Ana Maria ", Moneda.USD, NivelConocimiento.AVANZADO);

        assertEquals(1L, modificado.getId());
        assertEquals(original.getFechaCreacion(), modificado.getFechaCreacion());
        assertEquals("Ana Maria", modificado.getNombre());
        assertEquals(Moneda.USD, modificado.getMoneda());
        assertEquals(NivelConocimiento.AVANZADO, modificado.getNivel());
        // El original no cambia: el perfil es inmutable
        assertEquals("Ana", original.getNombre());
    }

    @Test
    @DisplayName("HU013: modificar aplica las mismas reglas que crear")
    void modificarInvalido() {
        Perfil original = Perfil.crear(1L, "Ana", Moneda.COP, NivelConocimiento.BASICO);

        assertThrows(ReglaNegocioException.class,
                () -> original.modificar(" ", Moneda.COP, NivelConocimiento.BASICO));
        assertThrows(ReglaNegocioException.class,
                () -> original.modificar("Ana", null, NivelConocimiento.BASICO));
        assertThrows(ReglaNegocioException.class,
                () -> original.modificar("Ana", Moneda.COP, null));
    }
}