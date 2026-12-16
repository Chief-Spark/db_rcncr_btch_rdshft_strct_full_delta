-- ============================================================
-- 29b_ddl_catalogo_hom_tipoubic_dir.sql
-- 2026-12-16. Catalogo de homologacion del TIPO DE UBICACION DE DIRECCION a
-- Linea. (repo strct / db_rcncr_btch_rdshft_strct)
-- UTF-8 sin BOM. ASCII sin acentos a proposito.
--
-- ORIGEN: volcado de V_Hom_TipoUbic_Dir_Linea del Teradata de origen,
-- entregado en CSV por John Bueno el 2026-12-16 (columnas
-- Cod_Dw_Hom_TipoUbic_D_Linea, Descripcion_Hom_TipoUbic_D_Linea, Valor_Fuente,
-- Cod_DW_Pais). CUATRO filas.
--
-- SE PERSISTEN LAS DOS QUE EL LEGADO USA, igual que en
-- 25_ddl_catalogo_hom_tipo_ident.sql:
--   Novedad.sql:8279 -- "LEFT JOIN V_Hom_TipoUbic_Dir_Linea h3
--     ON UTP7.Descripcion_Tipo_Ubicacion_Dir = h3.Valor_Fuente"
--   Novedad.sql:8274 -- "CASE WHEN DESCRIPCION_TIPO_UBICACION IN
--     ('Celular','Mail') THEN '' ELSE h3.Descripcion_Hom_TipoUbic_D_Linea
--     END AS TIPO"
-- El codigo DW no lo usa nadie y Cod_DW_Pais vale 1 en las cuatro.
--
-- LA LLAVE ES TEXTO Y YA LA TENEMOS: bdm_datos.tipo_ubicacion_dir
-- (01_ddl_unificacion_direccion.sql) trae RES, LAB, CRR, JUD, CCL y DIR.
-- JUD y DIR no tienen fila aqui y caen por LEFT JOIN a NULL, que es lo que
-- hace el legado.
--
-- UNICO CONSUMIDOR: stg_nov_ubica_etapa_9.tipo -> mat_info_ubicacion.tipo
-- (NOV-UB-16).
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_datos;

CREATE TABLE IF NOT EXISTS bdm_datos.catalogo_hom_tipoubic_dir (
  valor_fuente VARCHAR(20),
  descripcion  VARCHAR(30)
)
DISTSTYLE ALL;   -- 4 filas: replicarlo cuesta menos que redistribuirlo

TRUNCATE TABLE bdm_datos.catalogo_hom_tipoubic_dir;

-- El CAST de la primera rama fija el tipo del nodo UNION ALL.
INSERT INTO bdm_datos.catalogo_hom_tipoubic_dir (valor_fuente, descripcion)
  SELECT CAST('CRR' AS VARCHAR(20)), CAST('C' AS VARCHAR(30)) UNION ALL
  SELECT 'RES', 'R'  UNION ALL
  SELECT 'CCL', 'CO' UNION ALL
  SELECT 'LAB', 'L';
