-- Migración 10: inventario inteligente (PostgreSQL / Supabase).
-- Seguro para instalaciones existentes: no elimina productos, ventas ni proveedores.
-- Umbral por defecto: 5 unidades; cada producto puede personalizarlo en el administrador.
ALTER TABLE public.productos ADD COLUMN IF NOT EXISTS stock_minimo INTEGER;
UPDATE public.productos SET stock_minimo = 5 WHERE stock_minimo IS NULL;
ALTER TABLE public.productos ALTER COLUMN stock_minimo SET DEFAULT 5;
ALTER TABLE public.productos ALTER COLUMN stock_minimo SET NOT NULL;
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'ck_productos_stock_minimo_no_negativo'
          AND conrelid = 'public.productos'::regclass
    ) THEN
        ALTER TABLE public.productos
            ADD CONSTRAINT ck_productos_stock_minimo_no_negativo
            CHECK (stock_minimo >= 0);
    END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_productos_tienda_alertas
  ON public.productos (tienda_id, stock, stock_minimo);
