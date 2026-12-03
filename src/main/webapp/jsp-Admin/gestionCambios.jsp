<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="java.sql.*,java.util.*,util.Html,util.Tienda,util.GestionAdmin,util.CambioEstado" %>
<%@ include file="/WEB-INF/jspf/comun.jspf" %>
<%
 String tiendaId=(String)session.getAttribute("adminTiendaId");
 if(!Boolean.TRUE.equals(session.getAttribute("adminLogueado")) || !Tienda.valida(tiendaId) || !tiendaId.equals(contextoTienda)) {response.sendError(403);return;}
 String titulo="Gestión de cambios",seccion="cambios";
 String actor=(String)session.getAttribute("adminUsuario");if(actor==null||actor.trim().isEmpty())actor="Administrador";
 String csrf=(String)session.getAttribute("csrfCambios");if(csrf==null){csrf=UUID.randomUUID().toString();session.setAttribute("csrfCambios",csrf);}
 String urlCambios=ctx+"/jsp-Admin/gestionCambios.jsp?tienda="+tiendaId;
 GestionAdmin modulo=GestionAdmin.modulo("cambios");
 String error=null;
 boolean enviado="POST".equalsIgnoreCase(request.getMethod());
 String operacion=Html.param(request,"operacion");
 Map<String,String> valores=new LinkedHashMap<String,String>();
 if(enviado && ("crear".equals(operacion)||"editar".equals(operacion)))valores=modulo.leer(request);
 if(enviado){
  if(!csrf.equals(request.getParameter("csrf"))){response.sendError(403);return;}
  try(Connection con=util.Conexion.getConnection()){
   con.setAutoCommit(false);
   try{
    if("crear".equals(operacion)||"editar".equals(operacion)){
     modulo.validar(valores);
     Long id=null;
     String previo=null;
     if("editar".equals(operacion)){
      String raw=Html.param(request,"id");if(raw==null||!raw.matches("[0-9]{1,18}"))throw new IllegalArgumentException("RFC no válida.");
      id=Long.valueOf(raw);
      try(PreparedStatement ps=con.prepareStatement("SELECT estado FROM gestion_cambios WHERE tienda_id=? AND id=? FOR UPDATE")){
       ps.setString(1,tiendaId);ps.setLong(2,id);
       try(ResultSet rs=ps.executeQuery()){if(!rs.next())throw new IllegalArgumentException("RFC no pertenece a esta tienda.");previo=rs.getString(1);}
      }
      if(!"borrador".equals(previo)&&!"rechazado".equals(previo))throw new IllegalArgumentException("Solo puedes editar una RFC en borrador o rechazada.");
     }
     modulo.guardar(con,tiendaId,id,valores);
     if(id==null){
      try(Statement st=con.createStatement();ResultSet rs=st.executeQuery("SELECT currval(pg_get_serial_sequence('public.gestion_cambios', 'id'))")){
       if(!rs.next())throw new SQLException("No se obtuvo el ID de RFC.");id=rs.getLong(1);
      }
     }
     try(PreparedStatement ps=con.prepareStatement("INSERT INTO gestion_cambios_historial(cambio_id,tienda_id,accion,estado_anterior,estado_nuevo,actor,comentario) VALUES(?,?,?,?,?,?,?)")){
      ps.setLong(1,id);ps.setString(2,tiendaId);ps.setString(3,"crear".equals(operacion)?"creacion":"edicion");
      ps.setString(4,previo);ps.setString(5,previo==null?"borrador":previo);ps.setString(6,actor);
      ps.setString(7,"crear".equals(operacion)?"Solicitud de cambio registrada.":"Datos de la RFC actualizados.");ps.executeUpdate();
     }
    }else if("transicion".equals(operacion)){
     String raw=Html.param(request,"id"),nuevo=Html.param(request,"nuevo"),nota=Html.param(request,"nota");
     if(raw==null||!raw.matches("[0-9]{1,18}"))throw new IllegalArgumentException("RFC no válida.");
     if(nota==null)nota="";
     long id=Long.parseLong(raw);String previo;
     try(PreparedStatement ps=con.prepareStatement("SELECT estado FROM gestion_cambios WHERE tienda_id=? AND id=? FOR UPDATE")){
      ps.setString(1,tiendaId);ps.setLong(2,id);
      try(ResultSet rs=ps.executeQuery()){if(!rs.next())throw new IllegalArgumentException("RFC no pertenece a esta tienda.");previo=rs.getString(1);}
     }
     CambioEstado.validar(previo,nuevo,nota);
     try(PreparedStatement ps=con.prepareStatement("UPDATE gestion_cambios SET estado=?,fecha_actualizacion=NOW(),"+
      "aprobado_por=CASE WHEN ?='aprobado' THEN ? ELSE aprobado_por END,"+
      "fecha_aprobacion=CASE WHEN ?='aprobado' THEN NOW() ELSE fecha_aprobacion END,"+
      "fecha_implementacion=CASE WHEN ?='implementando' THEN NOW() ELSE fecha_implementacion END,"+
      "fecha_cierre=CASE WHEN ? IN ('completado','revertido') THEN NOW() ELSE fecha_cierre END,"+
      "evidencia_real=CASE WHEN ? IN ('completado','revertido') THEN ? ELSE evidencia_real END " +
      "WHERE tienda_id=? AND id=?")){
      int n=1;ps.setString(n++,nuevo);ps.setString(n++,nuevo);ps.setString(n++,actor);ps.setString(n++,nuevo);
      ps.setString(n++,nuevo);ps.setString(n++,nuevo);ps.setString(n++,nuevo);ps.setString(n++,nota);
      ps.setString(n++,tiendaId);ps.setLong(n++,id);if(ps.executeUpdate()!=1)throw new SQLException("No se pudo avanzar la RFC.");
     }
     try(PreparedStatement ps=con.prepareStatement("INSERT INTO gestion_cambios_historial(cambio_id,tienda_id,accion,estado_anterior,estado_nuevo,actor,comentario) VALUES(?,?,'transicion',?,?,?,?)")){
      ps.setLong(1,id);ps.setString(2,tiendaId);ps.setString(3,previo);ps.setString(4,nuevo);ps.setString(5,actor);ps.setString(6,nota.trim());ps.executeUpdate();
     }
    }else throw new IllegalArgumentException("Operación no válida.");
    con.commit();response.sendRedirect(urlCambios+"&ok=1");return;
   }catch(Exception e){con.rollback();throw e;}
  }catch(IllegalArgumentException e){error=e.getMessage();}
  catch(Exception e){log("Error de gestión de cambios",e);error="No se pudo guardar. Comprueba la migración 12 y la conexión a Supabase.";}
 }
 String estadoFiltro=Html.param(request,"estadoFiltro");
 if(estadoFiltro!=null && !Arrays.asList("borrador","pendiente","aprobado","implementando","validacion","completado","rechazado","revertido").contains(estadoFiltro))estadoFiltro=null;
 Long editarId=null;
 if(!enviado){
  String raw=Html.param(request,"editar");
  if(raw!=null){if(!raw.matches("[0-9]{1,18}")){response.sendError(400);return;}editarId=Long.valueOf(raw);}
 }else if("editar".equals(operacion) && error!=null){
  String raw=Html.param(request,"id");if(raw!=null && raw.matches("[0-9]{1,18}"))editarId=Long.valueOf(raw);
 }
 List<Map<String,String>> cambios=new ArrayList<Map<String,String>>();
 List<Map<String,String>> historial=new ArrayList<Map<String,String>>();
 int total=0,pendientes=0,enCurso=0,finalizados=0;
 boolean falloCarga=false;
 try(Connection con=util.Conexion.getConnection()){
  if(editarId!=null && !enviado){
   valores=modulo.obtener(con,tiendaId,editarId);
   if(valores==null){response.sendError(404);return;}
   try(PreparedStatement ps=con.prepareStatement("SELECT estado FROM gestion_cambios WHERE tienda_id=? AND id=?")){
    ps.setString(1,tiendaId);ps.setLong(2,editarId);
    try(ResultSet rs=ps.executeQuery()){
     if(rs.next() && !"borrador".equals(rs.getString(1)) && !"rechazado".equals(rs.getString(1)))error="Esta RFC ya avanzó en el flujo y no admite editar el contenido.";
    }
   }
  }
  try(PreparedStatement ps=con.prepareStatement("SELECT COUNT(*),COUNT(*) FILTER(WHERE estado='pendiente'),"+
    "COUNT(*) FILTER(WHERE estado IN ('aprobado','implementando','validacion')),"+
    "COUNT(*) FILTER(WHERE estado IN ('completado','revertido')) FROM gestion_cambios WHERE tienda_id=?")){
   ps.setString(1,tiendaId);try(ResultSet rs=ps.executeQuery()){if(rs.next()){total=rs.getInt(1);pendientes=rs.getInt(2);enCurso=rs.getInt(3);finalizados=rs.getInt(4);}}
  }
  String sql="SELECT id::text,nombre,tipo_cambio,responsable,riesgo,implementacion,plan_reversion,evidencias_esperadas,estado,aprobado_por,evidencia_real,fecha_creacion::text,fecha_actualizacion::text "+
   "FROM gestion_cambios WHERE tienda_id=?"+(estadoFiltro==null?"":" AND estado=?")+" ORDER BY fecha_actualizacion DESC LIMIT 80";
  try(PreparedStatement ps=con.prepareStatement(sql)){
   ps.setString(1,tiendaId);if(estadoFiltro!=null)ps.setString(2,estadoFiltro);
   try(ResultSet rs=ps.executeQuery()){
    while(rs.next()){
     Map<String,String> fila=new LinkedHashMap<String,String>();
     for(String key:new String[]{"id","nombre","tipo_cambio","responsable","riesgo","implementacion","plan_reversion","evidencias_esperadas","estado","aprobado_por","evidencia_real","fecha_creacion","fecha_actualizacion"})fila.put(key,rs.getString(key));
     cambios.add(fila);
    }
   }
  }
  try(PreparedStatement ps=con.prepareStatement("SELECT cambio_id::text,accion,estado_anterior,estado_nuevo,actor,comentario,creado_en::text FROM gestion_cambios_historial WHERE tienda_id=? ORDER BY creado_en DESC LIMIT 30")){
   ps.setString(1,tiendaId);try(ResultSet rs=ps.executeQuery()){
    while(rs.next()){
     Map<String,String> fila=new LinkedHashMap<String,String>();
     for(String key:new String[]{"cambio_id","accion","estado_anterior","estado_nuevo","actor","comentario","creado_en"})fila.put(key,rs.getString(key));
     historial.add(fila);
    }
   }
  }
 }catch(Exception e){log("Error cargando RFC",e);falloCarga=true;error="No se pudo cargar la gestión de cambios. Ejecuta db/12_gestion_ti_dinamica.sql en Supabase.";}
%>
<!DOCTYPE html><html lang="es"><head><%@ include file="/WEB-INF/jspf/head.jspf" %></head>
<%@ include file="/WEB-INF/jspf/admin-inicio.jspf" %>
<div class="flex flex-wrap items-center justify-between gap-3">
 <div><h1 class="text-2xl font-semibold">Gestión de cambios</h1><p class="mt-1 text-sm text-stone-600">Flujo real RFC: registro, aprobación, implementación, validación y cierre con historial por tienda.</p></div>
 <span class="etiqueta"><%= Html.esc(Tienda.nombre(tiendaId)) %></span>
</div>
<% if(error!=null){ %><div class="aviso aviso-error mt-4" role="alert"><%= Html.esc(error) %></div><% } %>
<% if("1".equals(request.getParameter("ok"))){ %><div class="tarjeta mt-4 border-emerald-300 bg-emerald-50 p-3" role="status">El cambio se guardó y quedó registrado en el historial.</div><% } %>
<div class="mt-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
 <div class="tarjeta p-4"><p class="text-sm text-stone-600">RFC registradas</p><strong class="text-2xl"><%= total %></strong></div>
 <div class="tarjeta p-4"><p class="text-sm text-stone-600">En aprobación</p><strong class="text-2xl"><%= pendientes %></strong></div>
 <div class="tarjeta p-4"><p class="text-sm text-stone-600">En proceso</p><strong class="text-2xl"><%= enCurso %></strong></div>
 <div class="tarjeta p-4"><p class="text-sm text-stone-600">Concluidas / revertidas</p><strong class="text-2xl"><%= finalizados %></strong></div>
</div>
<section class="tarjeta mt-5 p-4 sm:p-5" aria-labelledby="flujo-cambio"><h2 id="flujo-cambio" class="text-lg font-semibold">Flujo de aprobación</h2>
 <p class="mt-2 text-sm text-stone-600">Borrador → En aprobación → Aprobado → En implementación → En validación → Completado. El responsable puede rechazar antes de aprobar o registrar una reversión durante la ejecución.</p>
 <p class="mt-1 text-xs text-stone-500">Este módulo registra el proceso y sus evidencias; no ejecuta despliegues ni concede aprobaciones fuera de la sesión administrativa.</p>
</section>
<% if(!falloCarga){ %>
<section class="tarjeta mt-5 p-4 sm:p-6" id="nueva-rfc"><h2 class="text-lg font-semibold"><%= editarId==null?"Registrar solicitud de cambio (RFC)":"Editar RFC #"+editarId %></h2>
 <p class="mt-1 text-sm text-stone-600">Completa el riesgo, la implementación y la reversión antes de solicitar aprobación.</p>
 <form method="post" action="<%= urlCambios %>" class="mt-4 grid gap-4 sm:grid-cols-2" data-validar>
  <input type="hidden" name="csrf" value="<%= Html.esc(csrf) %>"><input type="hidden" name="operacion" value="<%= editarId==null?"crear":"editar" %>">
  <% if(editarId!=null){ %><input type="hidden" name="id" value="<%= editarId %>"><% } %>
  <% for(GestionAdmin.Campo c:modulo.campos){ %>
   <div class="campo <%= c.multilinea?"sm:col-span-2":"" %>"><label class="etiqueta" for="rfc-<%= c.columna %>"><%= Html.esc(c.etiqueta) %></label>
   <% if(c.multilinea){ %><textarea class="entrada" name="<%= c.columna %>" id="rfc-<%= c.columna %>" rows="3" maxlength="<%= c.maximo %>" required><%= Html.esc(valores.get(c.columna)) %></textarea>
   <% }else{ %><input class="entrada" name="<%= c.columna %>" id="rfc-<%= c.columna %>" maxlength="<%= c.maximo %>" value="<%= Html.esc(valores.get(c.columna)) %>" required><% } %>
   <% if(c.ayuda!=null&&!c.ayuda.isEmpty()){ %><p class="ayuda"><%= Html.esc(c.ayuda) %></p><% } %></div>
  <% } %>
  <div class="sm:col-span-2 flex flex-wrap gap-2"><button class="btn btn-primario" type="submit"><%= editarId==null?"Registrar RFC":"Guardar edición" %></button><% if(editarId!=null){ %><a class="btn btn-secundario" href="<%= urlCambios %>" >Cancelar</a><% } %></div>
 </form>
</section>
<section class="mt-8"><div class="flex flex-wrap items-end justify-between gap-3"><div><h2 class="text-lg font-semibold">Bandeja de cambios</h2><p class="text-sm text-stone-600">Hasta 80 RFC, aisladas por tienda.</p></div>
 <form method="get" action="<%= ctx %>/jsp-Admin/gestionCambios.jsp" class="flex flex-wrap items-end gap-2">
 <input type="hidden" name="tienda" value="<%= Html.esc(tiendaId) %>"><div><label for="f-rfc" class="text-xs">Filtrar por estado</label><select id="f-rfc" name="estadoFiltro" class="entrada"><option value="">Todos</option><% for(String e:new String[]{"borrador","pendiente","aprobado","implementando","validacion","completado","rechazado","revertido"}){ %><option value="<%= e %>" <%= e.equals(estadoFiltro)?"selected":"" %>><%= CambioEstado.etiqueta(e) %></option><% } %></select></div><button class="btn btn-secundario" type="submit">Aplicar</button></form></div>
 <% if(cambios.isEmpty()){ %><p class="tarjeta mt-4 p-5 text-sm text-stone-600">No hay RFC con este filtro. Registra una y solicita su aprobación.</p><% } %>
 <div class="mt-4 space-y-4">
 <% for(Map<String,String> item:cambios){String e=item.get("estado"); %>
 <article class="tarjeta p-4 sm:p-5"><div class="flex flex-wrap items-start justify-between gap-3"><div>
  <p class="text-xs text-stone-500">RFC-<%= Html.esc(item.get("id")) %> · <%= Html.esc(item.get("tipo_cambio")) %> · <%= Html.esc(item.get("fecha_actualizacion")) %></p>
  <h3 class="mt-1 text-lg font-semibold"><%= Html.esc(item.get("nombre")) %></h3><p class="text-sm text-stone-600">Responsable: <%= Html.esc(item.get("responsable")) %> · Aprobación: <%= Html.esc(item.get("aprobado_por").isEmpty()?"Pendiente":item.get("aprobado_por")) %></p>
 </div><span class="etiqueta"><%= Html.esc(CambioEstado.etiqueta(e)) %></span></div>
 <details class="mt-4"><summary class="cursor-pointer text-sm font-medium text-emerald-800">Ver riesgo, implementación, reversión y evidencias</summary>
 <div class="mt-3 grid gap-4 text-sm sm:grid-cols-2">
  <div><strong>Riesgo</strong><p class="mt-1 whitespace-pre-wrap break-words"><%= Html.esc(item.get("riesgo")) %></p></div>
  <div><strong>Plan de reversión</strong><p class="mt-1 whitespace-pre-wrap break-words"><%= Html.esc(item.get("plan_reversion")) %></p></div>
  <div><strong>Implementación</strong><p class="mt-1 whitespace-pre-wrap break-words"><%= Html.esc(item.get("implementacion")) %></p></div>
  <div><strong>Evidencias planificadas</strong><p class="mt-1 whitespace-pre-wrap break-words"><%= Html.esc(item.get("evidencias_esperadas")) %></p></div>
  <% if(!item.get("evidencia_real").isEmpty()){ %><div class="sm:col-span-2"><strong>Evidencia del cierre/reversión</strong><p class="mt-1 whitespace-pre-wrap break-words"><%= Html.esc(item.get("evidencia_real")) %></p></div><% } %>
 </div></details>
 <div class="mt-4 flex flex-wrap gap-2">
 <% if("borrador".equals(e)||"rechazado".equals(e)){ %><a class="btn btn-secundario btn-sm" href="<%= urlCambios %>&amp;editar=<%= item.get("id") %>#nueva-rfc">Editar RFC</a><% } %>
 <% if(CambioEstado.terminal(e)){ %><p class="text-sm text-stone-500">Proceso concluido; historial conservado.</p><% } %>
 </div>
 <% if(!CambioEstado.siguientes(e).isEmpty()){ %>
 <div class="mt-4 border-t border-stone-200 pt-3"><p class="mb-2 text-xs font-medium uppercase tracking-wide text-stone-600">Siguiente acción</p>
 <% for(String siguiente:CambioEstado.siguientes(e)){ %>
 <form method="post" action="<%= urlCambios %>" class="mb-3 flex flex-wrap items-end gap-2"><input type="hidden" name="csrf" value="<%= Html.esc(csrf) %>"><input type="hidden" name="operacion" value="transicion"><input type="hidden" name="id" value="<%= item.get("id") %>"><input type="hidden" name="nuevo" value="<%= siguiente %>">
 <div class="min-w-[12rem] flex-1"><label class="mb-1 block text-xs" for="rfc-nota-<%= item.get("id") %>-<%= siguiente %>">Nota o evidencia <%= CambioEstado.requiereJustificacion(siguiente)?"(obligatoria)":"(opcional)" %></label><textarea class="entrada w-full" rows="2" id="rfc-nota-<%= item.get("id") %>-<%= siguiente %>" name="nota" maxlength="2000" <%= CambioEstado.requiereJustificacion(siguiente)?"required minlength=\"10\"":"" %> placeholder="Resultado de pruebas, autorización o motivo de reversión"></textarea></div>
 <button class="btn <%= "rechazado".equals(siguiente)||"revertido".equals(siguiente)?"btn-secundario":"btn-primario" %> btn-sm" type="submit"><%= Html.esc(CambioEstado.etiqueta(siguiente)) %></button></form>
 <% } %></div><% } %></article>
 <% } %></div>
</section>
<section class="mt-8"><h2 class="text-lg font-semibold">Trazabilidad de cambios</h2><p class="text-sm text-stone-600">Últimas 30 acciones realizadas por los administradores de esta tienda.</p>
 <div class="mt-3 space-y-2"><% for(Map<String,String> h:historial){ %><div class="tarjeta p-3 text-sm"><strong>RFC-<%= Html.esc(h.get("cambio_id")) %> · <%= Html.esc(h.get("accion")) %></strong><span class="text-stone-500"> · <%= Html.esc(h.get("creado_en")) %></span><p><%= Html.esc(h.get("actor")) %>: <%= Html.esc(CambioEstado.etiqueta(h.get("estado_anterior"))) %> → <%= Html.esc(CambioEstado.etiqueta(h.get("estado_nuevo"))) %></p><p class="whitespace-pre-wrap break-words text-stone-600"><%= Html.esc(h.get("comentario")) %></p></div><% } %></div>
</section>
<% } %>
<%@ include file="/WEB-INF/jspf/admin-fin.jspf" %></html>
