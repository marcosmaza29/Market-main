<%@ include file="/WEB-INF/jspf/comun.jspf" %>
<%@ page import="util.Html,util.Tienda" %>
<%
 String tiendaId = (String) session.getAttribute("adminTiendaId");
 if(!Boolean.TRUE.equals(session.getAttribute("adminLogueado")) || !Tienda.valida(tiendaId)
    || !tiendaId.equals(contextoTienda)) { response.sendError(403); return; }
 String titulo = "Gestor de rendimiento";
 String seccion = "capacidad";
%>
<!DOCTYPE html><html lang="es"><head><%@ include file="/WEB-INF/jspf/head.jspf" %></head>
<%@ include file="/WEB-INF/jspf/admin-inicio.jspf" %>
<div class="flex flex-wrap items-center justify-between gap-3">
 <div><h1 class="text-2xl font-semibold">Gestor de rendimiento</h1><p class="mt-2 text-sm text-stone-600">Monitoreo automático de solicitudes, errores y recursos de la aplicación.</p></div>
 <div class="flex flex-wrap items-center gap-2">
  <span class="etiqueta"><%= Html.esc(Tienda.nombre(tiendaId)) %></span>
  <a class="btn btn-primario" href="<%= ctx %>/monitor/informe?tienda=<%= Html.esc(tiendaId) %>" download="Informe_rendimiento_<%= Html.esc(tiendaId) %>.pdf">Descargar informe PDF</a>
 </div>
</div>
<div class="tarjeta mt-5 p-4 text-sm"><strong id="estado-monitor" role="status">Conectando al monitor...</strong><p class="mt-2 text-stone-600">Actualización cada 5 segundos. Las solicitudes pertenecen a esta tienda; RAM, CPU y disco pertenecen al servidor compartido por todas las tiendas.</p></div>
<section class="mt-6" aria-label="Actividad de esta tienda">
 <h2 class="text-lg font-semibold">Actividad de <%= Html.esc(Tienda.nombre(tiendaId)) %></h2>
 <div class="mt-3 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
  <div class="tarjeta p-5"><p class="text-sm text-stone-600">Solicitudes registradas</p><p id="m-total" class="mt-2 text-2xl font-semibold">—</p></div>
  <div class="tarjeta p-5"><p class="text-sm text-stone-600">Últimos 5 minutos</p><p id="m-cinco" class="mt-2 text-2xl font-semibold">—</p></div>
  <div class="tarjeta p-5"><p class="text-sm text-stone-600">Tiempo medio de respuesta</p><p id="m-latencia" class="mt-2 text-2xl font-semibold">—</p></div>
  <div class="tarjeta p-5"><p class="text-sm text-stone-600">Errores del servidor (HTTP 5xx)</p><p id="m-errores" class="mt-2 text-2xl font-semibold">—</p></div>
 </div>
 <div class="tarjeta mt-4 p-5"><div class="flex items-center justify-between"><h3 class="font-semibold">Solicitudes en los últimos 5 minutos</h3><span class="text-xs text-stone-600">Muestras cada 5 s (esta sesión)</span></div>
 <canvas id="trafico" height="165" style="width:100%;height:165px" role="img" aria-label="Gráfico de solicitudes en los últimos cinco minutos, actualizado cada cinco segundos"></canvas>
 <p id="estado-trafico" class="mt-2 text-sm text-stone-600" aria-live="polite">Esperando la primera lectura del monitor...</p></div>
</section>
<section class="mt-7" aria-label="Recursos del servidor compartido">
 <h2 class="text-lg font-semibold">Recursos del servidor (compartidos)</h2>
 <div class="mt-3 grid gap-4 md:grid-cols-3">
  <div class="tarjeta p-5"><h3 class="font-semibold">Memoria RAM de Java (heap)</h3><p id="m-ram" class="mt-2 text-xl font-semibold">—</p><div class="mt-3 h-3 overflow-hidden rounded-full bg-stone-200"><div id="bar-ram" class="h-full bg-emerald-600" style="width:0%"></div></div><p class="mt-2 text-xs text-stone-600">Memoria heap usada / máximo asignable a la JVM; no es toda la RAM física.</p></div>
  <div class="tarjeta p-5"><h3 class="font-semibold">CPU del proceso Java</h3><p id="m-cpu" class="mt-2 text-xl font-semibold">—</p><div class="mt-3 h-3 overflow-hidden rounded-full bg-stone-200"><div id="bar-cpu" class="h-full bg-blue-600" style="width:0%"></div></div><p class="mt-2 text-xs text-stone-600">Carga aproximada del proceso JVM, no de una tienda individual.</p></div>
  <div class="tarjeta p-5"><h3 class="font-semibold">Disco del contenedor</h3><p id="m-disco" class="mt-2 text-xl font-semibold">—</p><div class="mt-3 h-3 overflow-hidden rounded-full bg-stone-200"><div id="bar-disco" class="h-full bg-amber-600" style="width:0%"></div></div><p class="mt-2 text-xs text-stone-600">Espacio del sistema de archivos de Tomcat, compartido; no mide la base Supabase.</p></div>
 </div>
</section>
<div class="tarjeta mt-7 p-5"><h2 class="font-semibold">Diagnóstico rápido</h2><p class="mt-1 text-sm text-stone-600">Alertas orientativas calculadas con las métricas actuales.</p><ul id="alertas-monitor" class="mt-3 list-disc pl-5 text-sm text-stone-700"><li>Esperando datos...</li></ul></div>
<div class="tarjeta mt-7 p-5"><h2 class="font-semibold">Informe de rendimiento y detección de fallas</h2><p class="mt-2 text-sm text-stone-600">Descarga un PDF con las métricas actuales, alertas por umbrales y recomendaciones. Los contadores son acumulados desde el arranque de Market; no es un informe histórico de 24 horas. La RAM, CPU y disco pertenecen al servidor compartido.</p></div>
<div class="tarjeta mt-7 p-5"><h2 class="font-semibold">Historial y Grafana</h2><p class="mt-2 text-sm text-stone-600">La gráfica superior funciona dentro de Market, tanto en Docker local como en Render, siempre que /monitor/estado responda correctamente. En Render solo se despliega la aplicación web; los servicios Prometheus y Grafana del docker-compose local no se despliegan automáticamente. El historial completo requiere un servicio de monitoreo independiente.</p></div>
<script>
(function(){
 const tienda=<%= "\"" + tiendaId + "\"" %>;
 const endpoint=<%= "\"" + ctx + "/monitor/estado?tienda=" + tiendaId + "\"" %>;
 const $=id=>document.getElementById(id);
 const num=v=>new Intl.NumberFormat('es-PE').format(v);
 const bytes=v=>(v/1048576).toFixed(1)+' MiB';
 const pct=(v,max)=>max>0?Math.min(100,Math.max(0,100*v/max)):0;
 const hist=[];
 const MAX_MUESTRAS=60; // 5 minutos a intervalos de 5 segundos
 let solicitando=false;
 function diagnosticar(d){
  const avisos=[];
  const ram=pct(d.heapUsado,d.heapMaximo),disco=pct(d.discoUsado,d.discoTotal);
  if(ram>=85)avisos.push('RAM JVM elevada ('+ram.toFixed(1)+'%). Revisar consumo de memoria.');
  if(d.cpuProceso>=85)avisos.push('CPU del proceso elevada ('+d.cpuProceso.toFixed(1)+'%). Revisar procesos costosos.');
  if(d.cpuProceso<0)avisos.push('Medición de CPU no disponible en este servidor.');
  if(disco>=90)avisos.push('Uso de disco elevado ('+disco.toFixed(1)+'%). Revisar archivos temporales.');
  if(d.solicitudes>0&&d.promedioMs>=1500)avisos.push('Tiempo medio de respuesta alto ('+d.promedioMs+' ms).');
  if(d.errores>0)avisos.push('Se registraron '+d.errores+' errores HTTP 5xx desde el arranque. Revisar logs de Tomcat.');
  if(d.solicitudes===0)avisos.push('Todavía no hay solicitudes medidas para esta tienda. Abre el catálogo desde otra pestaña para generar tráfico.');
  if(!avisos.length)avisos.push('Sin umbrales superados en las métricas disponibles; no descarta fallas no monitoreadas.');
  const ul=$('alertas-monitor');ul.replaceChildren();
  for(const texto of avisos){const li=document.createElement('li');li.textContent=texto;ul.appendChild(li);}
 }
 function dibujar(){
  const c=$('trafico'),dpr=Math.max(1,window.devicePixelRatio||1),w=Math.max(200,Math.floor(c.clientWidth||600)),h=165;
  c.width=Math.round(w*dpr);c.height=Math.round(h*dpr);
  const x=c.getContext('2d');
  if(!x){$('estado-trafico').textContent='No se pudo iniciar el gráfico en este navegador.';return;}
  x.scale(dpr,dpr);x.clearRect(0,0,w,h);
  const izquierda=22,derecha=w-18,arriba=23,abajo=h-29;
  x.strokeStyle='#d6d3d1';x.lineWidth=1;x.beginPath();x.moveTo(izquierda,arriba);x.lineTo(izquierda,abajo);x.lineTo(derecha,abajo);x.stroke();
  x.fillStyle='#57534e';x.font='11px sans-serif';
  if(!hist.length){x.fillText('Esperando datos del monitor...',izquierda+8,arriba+20);return;}
  const max=Math.max(1,...hist.map(a=>a.v));
  x.fillText('Solicitudes (máx. '+max+')',izquierda+7,14);
  x.fillText('Ahora',Math.max(izquierda,derecha-31),h-8);
  // Usar posiciones temporales para no esconder la primera muestra.
  const px=i=>hist.length===1?(izquierda+derecha)/2:izquierda+i*(derecha-izquierda)/(hist.length-1);
  const py=v=>abajo-10-(abajo-arriba-22)*v/max;
  x.strokeStyle='#047857';x.lineWidth=2.5;x.beginPath();
  hist.forEach((a,i)=>{i?x.lineTo(px(i),py(a.v)):x.moveTo(px(i),py(a.v));});
  x.stroke();
  // Mostrar punto incluso con una sola muestra, y el último de la serie.
  const ultimo=hist.length-1;
  x.beginPath();x.fillStyle='#047857';x.arc(px(ultimo),py(hist[ultimo].v),4,0,Math.PI*2);x.fill();
  if(hist.length===1){x.fillText('Primera muestra: '+hist[0].v+' solicitudes',izquierda+8,arriba+35);}
 }
 function mostrarError(err){
  let mensaje='No se pudieron obtener métricas.';
  if(err.status===401||err.status===403)mensaje='Sin autorización (HTTP '+err.status+'). Cierra sesión y vuelve a entrar como administrador de esta tienda.';
  else if(err.status===404)mensaje='Monitor no desplegado (HTTP 404). Actualiza el código de GitHub y vuelve a desplegar en Render.';
  else if(err.status>=500)mensaje='Error del servidor (HTTP '+err.status+'). Revisa los registros del servicio en Render.';
  else if(err.message==='NetworkError')mensaje='No hay conexión con el monitor. Verifica que Render esté activo.';
  $('estado-monitor').textContent='● '+mensaje;
  $('estado-trafico').textContent='Gráfica sin actualizar: '+mensaje;
 }
 async function actualizar(){
  if(solicitando)return;
  solicitando=true;
  try{
   let r;
   try{r=await fetch(endpoint,{credentials:'same-origin',cache:'no-store'});}catch(e){throw Error('NetworkError');}
   if(!r.ok){const e=Error('HTTP '+r.status);e.status=r.status;throw e;}
   const d=await r.json();
   const campos=['solicitudes','ultimos5min','promedioMs','errores','heapUsado','heapMaximo','cpuProceso','discoUsado','discoTotal'];
   if(campos.some(k=>typeof d[k]!=='number'||!Number.isFinite(d[k])))throw Error('JSON inválido del monitor');
   $('estado-monitor').textContent='● Monitor activo · Actualizado '+new Date(d.timestamp).toLocaleTimeString('es-PE');
   $('m-total').textContent=num(d.solicitudes);
   $('m-cinco').textContent=num(d.ultimos5min);
   $('m-latencia').textContent=num(d.promedioMs)+' ms';
   $('m-errores').textContent=num(d.errores);
   $('m-ram').textContent=bytes(d.heapUsado)+' / '+bytes(d.heapMaximo);
   $('bar-ram').style.width=pct(d.heapUsado,d.heapMaximo)+'%';
   $('m-cpu').textContent=d.cpuProceso>=0?d.cpuProceso.toFixed(1)+' %':'No disponible';
   $('bar-cpu').style.width=(d.cpuProceso>=0?Math.min(100,d.cpuProceso):0)+'%';
   $('m-disco').textContent=bytes(d.discoUsado)+' / '+bytes(d.discoTotal);
   $('bar-disco').style.width=pct(d.discoUsado,d.discoTotal)+'%';
   hist.push({t:Date.now(),v:d.ultimos5min});
   if(hist.length>MAX_MUESTRAS)hist.shift();
   diagnosticar(d);
   dibujar();
   $('estado-trafico').textContent=d.solicitudes===0?'Gráfica activa. Aún no hay solicitudes registradas para '+tienda+'.':
      'Gráfica activa: '+num(d.ultimos5min)+' solicitudes en los últimos 5 minutos. '+hist.length+' muestras recogidas.';
  }catch(err){mostrarError(err);}finally{solicitando=false;}
 }
 actualizar();
 setInterval(()=>{if(!document.hidden)actualizar();},5000);
 window.addEventListener('resize',dibujar);
})();
</script>
<%@ include file="/WEB-INF/jspf/admin-fin.jspf" %></html>
