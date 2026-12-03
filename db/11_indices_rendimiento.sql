-- Optimización no destructiva de productos para Market-main.
-- Ejecutar UNA VEZ desde Supabase SQL Editor, tras el respaldo y en baja demanda.
-- Los índices aceleran filtros/ordenación al crecer el catálogo.
-- No elimina tablas, filas ni cambia datos comerciales.
CREATE INDEX IF NOT EXISTS idx_market_productos_tienda_categoria_nombre
    ON public.productos (tienda_id, categoria, nombre);
CREATE INDEX IF NOT EXISTS idx_market_productos_tienda_disponibilidad_nombre
    ON public.productos (tienda_id, (stock <= 0), nombre);
CREATE INDEX IF NOT EXISTS idx_market_carrusel_tienda_orden
    ON public.carrusel_publicidad (tienda_id, orden, id);
ANALYZE public.productos;
ANALYZE public.carrusel_publicidad;
