package util;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class CambioEstadoTest {
    @Test void elCambioDebeSeguirUnFlujoAprobado() {
        assertEquals(java.util.Arrays.asList("pendiente"), CambioEstado.siguientes("borrador"));
        assertThrows(IllegalArgumentException.class,
                () -> CambioEstado.validar("borrador", "completado", "invalido"));
        assertDoesNotThrow(() -> CambioEstado.validar("pendiente", "aprobado", "Aprobado por el responsable"));
    }
    @Test void cerrarYRevertirExigeEvidencia() {
        assertThrows(IllegalArgumentException.class,
                () -> CambioEstado.validar("validacion", "completado", "sin prueba"));
        assertDoesNotThrow(() -> CambioEstado.validar("validacion", "completado", "Pruebas funcionales satisfactorias"));
        assertTrue(CambioEstado.terminal("completado"));
    }
}
