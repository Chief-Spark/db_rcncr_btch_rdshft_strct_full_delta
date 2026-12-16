-- ============================================================
-- 29b_rollback_ddl_catalogo_hom_tipoubic_dir.sql
-- Reverso exacto de 29b_ddl_catalogo_hom_tipoubic_dir.sql.
-- UTF-8 sin BOM, sin acentos.
--
-- NO se tocan los esquemas: bdm_datos es compartido y un
-- DROP SCHEMA ... CASCADE desde strct es el incidente DEV #256.
-- ============================================================
DROP TABLE IF EXISTS bdm_datos.catalogo_hom_tipoubic_dir;
