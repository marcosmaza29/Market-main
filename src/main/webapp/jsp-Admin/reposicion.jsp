<%@ include file="/WEB-INF/jspf/comun.jspf" %>
<%@ page import="java.sql.*,java.util.*,util.Html,util.Inventario,util.Tienda" %>
<%!
    /** Escapa comillas y saltos de línea; las celdas se guardan como texto CSV. */
    private String csvCampo(Object valor) {
        String s = valor == null ? "" : String.valueOf(valor);
        // Impedir que Excel interprete nombres arbitrarios como fórmulas.
        if (!s.isEmpty() && "=+-@\t\r".indexOf(s.charAt(0)) >= 0) s = "'" + s;
        return "\"" + s.replace("\"", "\"\"").replace("\r", " ").replace("\n", " ") + "\"";
    }
%>
<%
    // Únicamente el administrador autenticado de la tienda ve su inventario.
    String tiendaId = (String) session.getAttribute("adminTiendaId");
    if (!Boolean.TRUE.equals(session.getAttribute("adminLogueado"))
            || !Tienda.valida(tiendaId) || !tiendaId.equals(contextoTienda)) {
        response.sendError(403);
        return;
    }
    response.setHeader("Cache-Control", "no-store");
    String titulo = "Alertas de stock";
    String seccion = "reposicion";
    String tipo = Html.param(request, "tipo");
    if (!"agotado".equals(tipo) && !"bajo".equals(tipo)) tipo = "todos";
    String buscar = Html.param(request, "buscar");
    if (buscar != null && buscar.length() > 100) buscar = buscar.substring(0, 100);

    int total = 0, bajos = 0, agotados = 0;
    boolean errorDatos = false;
    List<Map<String, Object>> alertas = new ArrayList<>();
    try (Connection con = util.Conexion.getConnection()) {
        try (PreparedStatement ps = con.prepareStatement(
                "SELECT COUNT(*), " +
                "COUNT(*) FILTER (WHERE stock > 0 AND stock_minimo > 0 AND stock <= stock_minimo), " +
                "COUNT(*) FILTER (WHERE stock <= 0) FROM productos WHERE tienda_id=?")) {
            ps.setString(1, tiendaId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) { total=rs.getInt(1); bajos=rs.getInt(2); agotados=rs.getInt(3); }
            }
        }
        StringBuilder sql = new StringBuilder(
            "SELECT id,nombre,categoria,stock,stock_minimo,unidad " +
            "FROM productos WHERE tienda_id=? AND " +
            "(stock<=0 OR (stock>0 AND stock_minimo>0 AND stock<=stock_minimo))");
        if ("agotado".equals(tipo)) sql.append(" AND stock<=0");
        if ("bajo".equals(tipo)) sql.append(" AND stock>0 AND stock_minimo>0 AND stock<=stock_minimo");
        if (buscar != null) sql.append(" AND nombre ILIKE ?");
        sql.append(" ORDER BY CASE WHEN stock<=0 THEN 0 ELSE 1 END, " +
                   "(stock_minimo-stock) DESC, nombre LIMIT 250");
        try (PreparedStatement ps = con.prepareStatement(sql.toString())) {
            ps.setString(1, tiendaId);
            if (buscar != null) ps.setString(2, "%" + buscar + "%");
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String,Object> f = new LinkedHashMap<>();
                    f.put("id", rs.getInt("id"));
                    f.put("nombre", rs.getString("nombre"));
                    f.put("categoria", rs.getString("categoria"));
                    f.put("stock", rs.getInt("stock"));
                    f.put("minimo", rs.getInt("stock_minimo"));
                    f.put("unidad", rs.getString("unidad"));
                    alertas.add(f);
                }
            }
        }
    } catch (Exception ex) {
        log("Error al consultar alertas de inventario de " + tiendaId, ex);
        errorDatos = true;
    }

    // Exportación en CSV de la misma lista filtrada, sin datos de otras tiendas.
    if ("csv".equals(request.getParameter("formato"))) {
        if (errorDatos) { response.sendError(503, "No se pudieron consultar las alertas."); return; }
        response.setContentType("text/csv; charset=UTF-8");
        response.setHeader("Content-Disposition", "attachment; filename=\"reposicion-" + tiendaId + ".csv\"");
        out.print("\uFEFFProducto;Categoria;Stock actual;Stock minimo;Cantidad sugerida;Estado\r\n");
        for (Map<String,Object> f : alertas) {
            int stock = (Integer)f.get("stock"), minimo = (Integer)f.get("minimo");
            out.print(csvCampo(f.get("nombre")) + ";" + csvCampo(f.get("categoria")) + ";" +
                      stock + ";" + minimo + ";" + Inventario.cantidadSugerida(stock,minimo) +
                      ";" + csvCampo(stock<=0 ? "Agotado" : "Bajo minimo") + "\r\n");
        }
        return;
    }
    String base = ctx + "/jsp-Admin/reposicion.jsp?tienda=" + tiendaId;
    String query = "&amp;tipo=" + tipo + (buscar == null ? "" : "&amp;buscar=" + java.net.URLEncoder.encode(buscar, "UTF-8"));
%>
<!DOCTYPE html>
<html lang="es">
<head><%@ include file="/WEB-INF/jspf/head.jspf" %></head>
<%@ include file="/WEB-INF/jspf/admin-inicio.jspf" %>
    <div class="flex flex-wrap items-start justify-between gap-3">
        <div>
            <h1 class="text-2xl font-semibold tracking-tight text-stone-900">Inventario inteligente</h1>
            <p class="mt-2 text-sm text-stone-600">Alertas automáticas y sugerencias de reposición de <%= Html.esc(Tienda.nombre(tiendaId)) %>.</p>
        </div>
        <div class="flex flex-wrap gap-2">
            <a href="<%= ctx %>/jsp-Productos/producto.jsp?tienda=<%= tiendaId %>" class="btn btn-secundario"><ui:icono n="inventory_2"/>Ver productos</a>
            <a href="<%= base %><%= query %>&amp;formato=csv" class="btn btn-primario"><ui:icono n="download"/>Exportar CSV</a>
        </div>
    </div>

    <div class="mt-6 grid gap-3 sm:grid-cols-3">
        <div class="tarjeta p-5"><p class="text-sm text-stone-600">Productos registrados</p><p class="mt-2 text-3xl font-semibold tabular-nums"><%= total %></p></div>
        <a class="tarjeta p-5 hover:ring-2 hover:ring-amber-500" href="<%= base %>&amp;tipo=bajo"><p class="text-sm text-amber-800">Bajo el mínimo</p><p class="mt-2 text-3xl font-semibold tabular-nums text-amber-800"><%= bajos %></p></a>
        <a class="tarjeta p-5 hover:ring-2 hover:ring-red-500" href="<%= base %>&amp;tipo=agotado"><p class="text-sm text-red-800">Agotados</p><p class="mt-2 text-3xl font-semibold tabular-nums text-red-800"><%= agotados %></p></a>
    </div>

    <section class="tarjeta mt-6" aria-labelledby="alertas-titulo">
        <div class="border-b border-stone-200 p-5">
            <h2 id="alertas-titulo" class="text-lg font-semibold">Productos que requieren atención</h2>
            <p class="mt-1 text-sm text-stone-600">Las cifras se calculan al consultar la base de datos; se actualizan tras ventas, compras o ediciones. No se realiza un pedido automáticamente.</p>
            <form method="get" action="<%= ctx %>/jsp-Admin/reposicion.jsp" class="mt-4 flex flex-wrap items-end gap-3">
                <input type="hidden" name="tienda" value="<%= tiendaId %>">
                <div><label for="tipo" class="mb-1 block text-xs font-medium">Estado</label>
                    <select id="tipo" name="tipo" class="entrada">
                        <option value="todos" <%= "todos".equals(tipo)?"selected":"" %>>Todos los alertados</option>
                        <option value="agotado" <%= "agotado".equals(tipo)?"selected":"" %>>Agotados</option>
                        <option value="bajo" <%= "bajo".equals(tipo)?"selected":"" %>>Bajo mínimo</option>
                    </select>
                </div>
                <div class="flex-1"><label for="buscar" class="mb-1 block text-xs font-medium">Buscar producto</label>
                    <input id="buscar" class="entrada w-full" type="search" name="buscar" maxlength="100" value="<%= Html.esc(buscar) %>" placeholder="Nombre del producto">
                </div>
                <button type="submit" class="btn btn-secundario"><ui:icono n="search"/>Filtrar</button>
                <a href="<%= base %>" class="btn btn-fantasma">Limpiar</a>
            </form>
        </div>
        <% if (errorDatos) { %>
            <div class="p-5" role="alert"><div class="aviso aviso-error"><ui:icono n="error"/><span>No se pudieron consultar alertas. Revisa la conexión o la migración 10 de inventario.</span></div></div>
        <% } else if (alertas.isEmpty()) { %>
            <div class="p-10 text-center">
                <ui:icono n="check_circle" clase="size-10 text-emerald-600"/>
                <p class="mt-2 font-semibold">No hay productos pendientes para este filtro.</p>
                <p class="mt-1 text-sm text-stone-600">Si un producto cae por debajo de su mínimo aparecerá aquí sin crear un registro manual.</p>
            </div>
        <% } else { %>
            <p class="px-5 pt-3 text-xs text-stone-500">Mostrando <%= alertas.size() %> productos (máximo 250).</p>
            <div class="overflow-x-auto"><table class="tabla tabla-responsiva">
                <thead><tr>
                    <th>Producto</th><th>Estado</th><th class="num">Stock</th>
                    <th class="num">Mínimo</th><th class="num">Sugerido</th><th>Acciones</th>
                </tr></thead>
                <tbody>
                <% for (Map<String,Object> f : alertas) {
                    int stock=(Integer)f.get("stock"), minimo=(Integer)f.get("minimo");
                    int sugerido=Inventario.cantidadSugerida(stock,minimo);
                    int id=(Integer)f.get("id");
                %>
                    <tr>
                        <td data-etiqueta="Producto"><p class="font-medium text-stone-900"><%= Html.esc(f.get("nombre")) %></p><p class="text-xs text-stone-500"><%= Html.esc(f.get("categoria")) %> · <%= Html.esc(f.get("unidad")) %></p></td>
                        <td data-etiqueta="Estado"><span class="estado <%= stock<=0?"estado-alerta":"estado-aviso" %>"><%= stock<=0?"Agotado":"Bajo mínimo" %></span></td>
                        <td class="num" data-etiqueta="Stock"><%= stock %></td>
                        <td class="num" data-etiqueta="Mínimo"><%= minimo %></td>
                        <td class="num font-semibold" data-etiqueta="Sugerido"><%= sugerido %></td>
                        <td data-etiqueta="Acciones">
                            <div class="flex flex-wrap gap-2">
                                <a class="btn btn-primario btn-sm" href="<%= ctx %>/jsp-Proveedores/comprasProveedor.jsp?tienda=<%= tiendaId %>&amp;producto=<%= id %>&amp;cantidad=<%= sugerido %>"><ui:icono n="local_shipping"/>Reponer</a>
                                <a class="btn btn-secundario btn-sm" href="<%= ctx %>/jsp-Productos/EditarProducto.jsp?tienda=<%= tiendaId %>&amp;id=<%= id %>"><ui:icono n="edit"/>Editar mínimo</a>
                            </div>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table></div>
        <% } %>
    </section>
    <p class="mt-5 text-xs text-stone-600">Criterio: agotado = stock 0; bajo mínimo = stock positivo y menor o igual que el mínimo configurado. Sugerencia de compra = unidades necesarias para alcanzar 2 × mínimo (o una unidad si el mínimo es 0 y está agotado). Confirmar con el proveedor antes de registrar una compra.</p>
<%@ include file="/WEB-INF/jspf/admin-fin.jspf" %>
</html>
