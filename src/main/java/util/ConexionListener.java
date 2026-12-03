package util;

import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;
import javax.servlet.annotation.WebListener;

/** Libera el pool en cada redeploy para evitar conexiones o hilos huérfanos. */
@WebListener
public class ConexionListener implements ServletContextListener {
    @Override public void contextInitialized(ServletContextEvent event) { }
    @Override public void contextDestroyed(ServletContextEvent event) {
        try { Conexion.cerrar(); }
        catch (RuntimeException e) {
            event.getServletContext().log("No se pudo cerrar el pool PostgreSQL", e);
        }
    }
}
