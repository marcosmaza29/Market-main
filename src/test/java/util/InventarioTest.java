package util;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class InventarioTest {
    @Test void bajoUsaElMinimoIndividual() {
        assertTrue(Inventario.bajo(7, 10));
        assertTrue(Inventario.bajo(10, 10));
        assertFalse(Inventario.bajo(11, 10));
        assertFalse(Inventario.bajo(7, 5));
    }
    @Test void agotadoEsIndependienteDelMinimo() {
        assertTrue(Inventario.agotado(0));
        assertTrue(Inventario.requiereReposicion(0, 0));
        assertFalse(Inventario.bajo(0, 10));
    }
    @Test void minimoCeroDesactivaSoloAlertaBaja() {
        assertFalse(Inventario.bajo(1, 0));
        assertFalse(Inventario.requiereReposicion(1, 0));
        assertEquals(1, Inventario.cantidadSugerida(0, 0));
    }
    @Test void sugiereReposicionSinCambiarElStock() {
        assertEquals(17, Inventario.cantidadSugerida(3, 10));
        assertEquals(10, Inventario.cantidadSugerida(10, 10));
        assertEquals(0, Inventario.cantidadSugerida(11, 10));
    }
    @Test void sugerenciaNoDesbordaEnteros() {
        assertEquals(Integer.MAX_VALUE, Inventario.cantidadSugerida(1, Integer.MAX_VALUE));
    }
}
