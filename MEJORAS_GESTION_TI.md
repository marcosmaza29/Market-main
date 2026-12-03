# Market-main — Gestión de servicios TI dinámica

## Alcance

Actualiza los módulos administrativos **Gestión de cambios**, **Pipeline de CI** y **Gestor de incidentes** sin eliminar las funcionalidades anteriores de ventas, inventario, proveedores y monitoreo.

### Gestión de cambios (RFC)

- Nuevo flujo: `borrador` → `pendiente` → `aprobado` → `implementando` → `validacion` → `completado`.
- Una RFC en aprobación puede ser `rechazada`; una RFC en implementación o validación puede ser `revertida`.
- Antes de cerrar o revertir se exige una justificación/evidencia de al menos 10 caracteres.
- Aprobador, fecha de aprobación, actualización, cierre y evidencia real quedan registrados.
- Se conserva un historial con fecha, actor, estados anterior/nuevo y comentario.
- No se elimina la RFC una vez creada, para conservar la trazabilidad. La edición del contenido se permite en borrador o tras rechazo.

### Pipeline de CI

- La sección **Estado real de GitHub Actions** consulta la API pública de `marcosmaza29/Market-main` desde el navegador.
- Presenta últimos resultados de compilación y respaldo, tasa de éxito de ejecuciones completadas, fecha y enlaces a los registros reales.
- Filtro por CI o respaldos y actualización manual.
- Botón para completar el formulario documental con la configuración verificada del workflow.
- **No** ejecuta, cancela ni reintenta workflows: para eso debes entrar en GitHub Actions y contar con permisos. No contiene tokens en el frontend.
- La vista no acredita automáticamente el estado de Render; el enlace a GitHub Actions permite revisar el resultado real.
- Si la API pública limita consultas o no hay conexión, muestra error y conserva el formulario documental.
- Los workflows son compartidos por las tres tiendas, mientras que los registros del formulario siguen separados por tienda.

### Incidentes

- Contador de incidentes cuyo SLA de solución vencerá en las próximas cuatro horas.
- Tiempo restante o vencido en cada incidente, actualizado cada 30 segundos sin consultar Supabase.
- Búsqueda dentro de los 100 incidentes cargados y exportación CSV de la vista filtrada.
- Botón **Preparar desde monitor de rendimiento**: obtiene las métricas reales de `/monitor/estado` y rellena un borrador de incidente para que el administrador lo revise y lo registre conscientemente. No crea incidentes automáticamente.
- Se solucionó la validación de responsable opcional y notas vacías durante las actualizaciones.
- Persiste el seguimiento original: estados, responsable, escalamiento, notas e historial con SLA.

## 1. Copias de respaldo

Antes de aplicar en Supabase, verifica que exista un respaldo RAR previo en Google Drive. No modifiques ni borres las tablas existentes.

## 2. Migración necesaria para Supabase

Ejecutar **solo si no se aplica automáticamente**:

`db/12_gestion_ti_dinamica.sql`

Se añade al empaquetado WAR y a `ActualizarEsquema.java` para que intente ejecutarse durante el arranque. El SQL es idempotente y no elimina RFC existentes. La ejecución automática requiere permisos para modificar el esquema.

## 3. Instalar en el código

1. Descarga `Market-modulos-TI-archivos-modificados.zip`.
2. Extrae su contenido directamente en la **raíz** del proyecto local `C:\UTP-2026\Integrador 2\Market-main`.
3. Comprueba en Git que solo se modificaron los archivos enumerados abajo.
4. Ejecuta `mvn clean verify` con Java/Maven configurados; alternativamente valida con Docker y revisa el workflow de GitHub Actions.
5. Sube los cambios a una rama de prueba y despliega primero allí si la app de producción atiende usuarios.
6. Comprueba que `12_gestion_ti_dinamica.sql` se haya aplicado en Supabase antes de intentar registrar una RFC.

Los archivos principales son:

- `src/main/webapp/jsp-Admin/gestionCambios.jsp`
- `src/main/webapp/WEB-INF/jspf/pipeline-vivo.jspf`
- `src/main/webapp/WEB-INF/jspf/gestion-panel.jspf`
- `src/main/webapp/jsp-Admin/incidentes.jsp`
- `src/main/java/util/CambioEstado.java`
- `src/main/java/Controlador/ActualizarEsquema.java`
- `db/12_gestion_ti_dinamica.sql`
- `pom.xml` y `src/test/java/util/CambioEstadoTest.java`

## 4. Demostración para el docente

**Cambios:** registrar «Optimización del rendimiento de Render» → solicitar aprobación → aprobar → comenzar implementación → enviar a validación → concluir con evidencia → mostrar trazabilidad de la RFC.

**Pipeline de CI:** acceder a la página → actualizar ejecuciones → observar resultado real de GitHub Actions → abrir registros y comprobar último commit → documentar la configuración con el botón de autocompletar.

**Incidentes:** abrir monitoreo → preparar borrador desde las métricas → revisar, registrar y asignar → cambiar a «en proceso» → escribir evidencia de solución → resolver y cerrar → revisar los SLA y exportar CSV.

## 5. Seguridad y límites

- Todas las operaciones de escritura mantienen autenticación administrativa, CSRF y filtro por tienda.
- Los cambios de estado se realizan en transacción PostgreSQL y con bloqueo `FOR UPDATE` para evitar colisiones.
- La consulta CI usa la API **pública** de GitHub, sin credenciales. No abre permisos nuevos de GitHub ni despliega de forma autónoma.
- Este módulo no envía correos, notificaciones push ni inicia incidentes de forma automática en segundo plano.
- La aprobación la puede registrar un administrador existente; una segregación estricta entre solicitante y aprobador requeriría nuevos roles/permisos.
- No se realizaron aquí pruebas conectadas a tu base real de Supabase, ni una compilación completa Maven/Tomcat desplegada; las pruebas ejecutadas incluyen sintaxis JSP/JavaScript, reglas de transición y revisión XML.
