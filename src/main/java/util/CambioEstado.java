package util;

import java.util.*;

/** Reglas de flujo para una solicitud de cambio (RFC). No ejecuta despliegues. */
public final class CambioEstado {
    private static final Map<String, List<String>> REGLAS;
    static {
        Map<String, List<String>> r = new LinkedHashMap<>();
        r.put("borrador", Arrays.asList("pendiente"));
        r.put("pendiente", Arrays.asList("aprobado", "rechazado"));
        r.put("aprobado", Arrays.asList("implementando"));
        r.put("implementando", Arrays.asList("validacion", "revertido"));
        r.put("validacion", Arrays.asList("completado", "revertido"));
        r.put("rechazado", Arrays.asList("borrador"));
        r.put("completado", Collections.<String>emptyList());
        r.put("revertido", Collections.<String>emptyList());
        REGLAS = Collections.unmodifiableMap(r);
    }
    private CambioEstado() {}
    public static List<String> siguientes(String estado) {
        List<String> s = REGLAS.get(estado);
        return s == null ? Collections.<String>emptyList() : s;
    }
    public static boolean terminal(String estado) {
        return "completado".equals(estado) || "revertido".equals(estado);
    }
    public static String etiqueta(String estado) {
        if (estado == null) return "Desconocido";
        switch (estado) {
            case "borrador": return "Borrador";
            case "pendiente": return "En aprobación";
            case "aprobado": return "Aprobado";
            case "implementando": return "En implementación";
            case "validacion": return "En validación";
            case "completado": return "Completado";
            case "rechazado": return "Rechazado";
            case "revertido": return "Revertido";
            default: return estado;
        }
    }
    public static boolean requiereJustificacion(String siguiente) {
        return "rechazado".equals(siguiente) || "revertido".equals(siguiente) || "completado".equals(siguiente);
    }
    public static void validar(String estadoActual, String siguiente, String nota) {
        if (!siguientes(estadoActual).contains(siguiente))
            throw new IllegalArgumentException("Transición no permitida: " + etiqueta(estadoActual) + " → " + etiqueta(siguiente) + ".");
        if (nota == null || nota.length() > 2000)
            throw new IllegalArgumentException("La evidencia o nota no puede superar los 2000 caracteres.");
        if (requiereJustificacion(siguiente) && nota.trim().length() < 10)
            throw new IllegalArgumentException("Documenta una justificación o evidencia de al menos 10 caracteres.");
    }
}
