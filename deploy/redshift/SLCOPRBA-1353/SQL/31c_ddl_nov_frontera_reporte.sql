-- ============================================================
-- 31c_ddl_nov_frontera_reporte.sql
-- Frontera de REPORTES de Novedades (repo strct / db_rcncr_btch_rdshft_strct)
-- Cluster consumidor: reconocerbatch / dba_rncr_batch
-- DDL idempotente (CREATE TABLE IF NOT EXISTS). Objetos permanentes en bdm_datos.
-- Codificacion: UTF-8 sin BOM. Nunca GRANT ... TO PUBLIC.
-- SLCOPRBA-1449 (2026-12-22).
-- ============================================================
-- POR QUE EXISTE. La guarda "sin novedad" de sp_novedades_ciclo_edf tenia una
-- rama fecha_reporte > watermark, pero el watermark de Novedades solo avanza
-- con fecha_relacion_persona_ubicaci. fecha_reporte es el cutoffdate de EDF,
-- un corte de FIN DE MES: en DEV (DELTA lote 20261230) 173 reportes del
-- 30-nov abrian la guarda en TODO DELTA contra un watermark del 31-oct, y en
-- PDN (lote 20261222) costo 2:10 h de Novedades sin nada nuevo.
--
-- POR QUE FECHA Y CONTEO, Y NO SOLO FECHA. Todas las entidades que reportan un
-- mes comparten la misma fecha de corte aunque EDF las publique en dias
-- distintos. Con solo la fecha, las que llegan despues del primer DELTA con
-- ese mismo corte saldrian "sin novedad" hasta el corte siguiente. Con el
-- conteo del corte, un reporte tardio con la misma fecha cambia el numero y
-- abre la guarda. Hueco que queda: un reporte que sale y otro que entra en el
-- mismo corte dejan el conteo igual; lo cubre el FULL periodico.
--
-- POR QUE TABLA APARTE Y NO COLUMNAS EN nov_control. Redshift no tiene
-- ALTER TABLE ... ADD COLUMN IF NOT EXISTS, de modo que una columna nueva no
-- es idempotente frente al doble DPLY de Jenkins, y en PDN se aplica sin
-- tocar ni vaciar nov_control.
--
-- Una fila por corrida COMPLETADA (FULL, DELTA o DELTA sin novedad). La
-- frontera vigente es la de MAX(corrida_id). Sin filas, la guarda usa la regla
-- anterior (fecha_reporte > watermark) y la primera corrida la siembra.
-- DISTSTYLE ALL: tabla minima que se lee una vez por corrida.
-- TRES columnas a proposito: el lote y la hora ya estan en nov_control por
-- corrida_id, y el snapshot DDL topa en 1.200 celdas (1 celda = 1 columna).
-- ============================================================

CREATE SCHEMA IF NOT EXISTS bdm_datos;

CREATE TABLE IF NOT EXISTS bdm_datos.nov_frontera_reporte (
  corrida_id     BIGINT     NOT NULL,   -- nov_control.corrida_id
  fecha_corte    DATE,                  -- MAX(fecha_reporte) < CURRENT_DATE visto al iniciar
  conteo_corte   BIGINT     NOT NULL    -- reportes con fecha_reporte = fecha_corte
)
DISTSTYLE ALL
SORTKEY (corrida_id);

-- Espejo mock: mismo contrato, lo escribe sp_novedades_mock_ciclo.
CREATE TABLE IF NOT EXISTS bdm_datos.nov_frontera_reporte_mock (
  corrida_id     BIGINT     NOT NULL,   -- nov_control_mock.corrida_id
  fecha_corte    DATE,
  conteo_corte   BIGINT     NOT NULL
)
DISTSTYLE ALL
SORTKEY (corrida_id);
