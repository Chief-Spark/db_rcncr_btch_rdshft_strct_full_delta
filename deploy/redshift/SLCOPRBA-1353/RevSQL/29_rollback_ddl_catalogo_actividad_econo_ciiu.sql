-- ============================================================
-- 29_rollback_ddl_catalogo_actividad_econo_ciiu.sql
-- Reverso exacto de 29_ddl_catalogo_actividad_econo_ciiu.sql.
-- UTF-8 sin BOM, sin acentos.
--
-- NO se tocan los esquemas: bdm_datos es compartido y un
-- DROP SCHEMA ... CASCADE desde strct es el incidente DEV #256.
-- ============================================================
DROP TABLE IF EXISTS bdm_datos.catalogo_actividad_econo_ciiu;
