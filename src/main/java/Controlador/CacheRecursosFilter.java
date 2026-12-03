package Controlador;

import java.io.IOException;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.HttpServletResponse;

/** Cabeceras de caché para archivos versionados; no almacena páginas privadas. */
@WebFilter(urlPatterns={"/assets/*"})
public class CacheRecursosFilter implements Filter {
    @Override public void init(FilterConfig config) { }
    @Override public void destroy() { }
    @Override public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        ((HttpServletResponse) response).setHeader("Cache-Control", "public, max-age=604800");
        chain.doFilter(request, response);
    }
}
