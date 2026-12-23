-- Rollback 1:1 de 31c_ddl_nov_frontera_reporte.sql
-- Orden inverso. No se elimina el schema: es compartido (incidente DEV #256).
DROP TABLE IF EXISTS bdm_datos.nov_frontera_reporte_mock;
DROP TABLE IF EXISTS bdm_datos.nov_frontera_reporte;
