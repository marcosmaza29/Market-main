package util;

/** Reglas del inventario inteligente, compartidas por las vistas y las pruebas. */
public final class Inventario {
    private Inventario() { }

    public static boolean agotado(int stock) {
        return stock <= 0;
    }

    /** Umbral inclusivo por producto. Con mínimo cero, solo se alerta si está agotado. */
    public static boolean bajo(int stock, int minimo) {
        return stock > 0 && minimo > 0 && stock <= minimo;
    }

    public static boolean requiereReposicion(int stock, int minimo) {
        return agotado(stock) || bajo(stock, minimo);
    }

    /**
     * Sugiere llegar a dos veces el stock mínimo (colchón de seguridad).
     * El umbral cero desactiva las alertas de stock bajo, pero no las de agotado.
     * Una sugerencia nunca modifica existencias ni hace pedidos automáticamente.
     */
    public static int cantidadSugerida(int stock, int minimo) {
        if (!requiereReposicion(stock, minimo)) return 0;
        if (minimo <= 0) return 1;
        long cantidad = Math.max(1L, 2L * minimo - stock);
        return (int) Math.min(Integer.MAX_VALUE, cantidad);
    }
}
