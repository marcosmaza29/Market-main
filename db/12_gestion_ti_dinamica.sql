-- Migración 12: ciclo de vida RFC y auditoría para gestión de cambios.
-- No borra RFC existentes. Ejecutar después de 07_gestion_administrativa.sql.
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS estado VARCHAR(24) NOT NULL DEFAULT 'borrador';
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS aprobado_por VARCHAR(120) NOT NULL DEFAULT '';
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS fecha_aprobacion TIMESTAMPTZ;
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS fecha_implementacion TIMESTAMPTZ;
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS fecha_cierre TIMESTAMPTZ;
ALTER TABLE public.gestion_cambios
  ADD COLUMN IF NOT EXISTS evidencia_real TEXT NOT NULL DEFAULT '';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.gestion_cambios'::regclass
      AND conname = 'ck_gestion_cambios_estado'
  ) THEN
    ALTER TABLE public.gestion_cambios
      ADD CONSTRAINT ck_gestion_cambios_estado
      CHECK (estado IN ('borrador','pendiente','aprobado','implementando','validacion','completado','rechazado','revertido'));
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.gestion_cambios_historial (
  id BIGSERIAL PRIMARY KEY,
  cambio_id BIGINT NOT NULL REFERENCES public.gestion_cambios(id) ON DELETE RESTRICT,
  tienda_id VARCHAR(30) NOT NULL REFERENCES public.tiendas(id),
  accion VARCHAR(30) NOT NULL CHECK (accion IN ('creacion','edicion','transicion')),
  estado_anterior VARCHAR(24),
  estado_nuevo VARCHAR(24) NOT NULL,
  actor VARCHAR(120) NOT NULL,
  comentario VARCHAR(2000) NOT NULL DEFAULT '',
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_rfc_historial_tienda_fecha
  ON public.gestion_cambios_historial (tienda_id,creado_en DESC);
CREATE INDEX IF NOT EXISTS idx_rfc_estado_tienda
  ON public.gestion_cambios (tienda_id,estado,fecha_actualizacion DESC);
ALTER TABLE public.gestion_cambios_historial ENABLE ROW LEVEL SECURITY;
-- Igual que el resto de Market: permisos JDBC y autorización por sesión/tienda.
