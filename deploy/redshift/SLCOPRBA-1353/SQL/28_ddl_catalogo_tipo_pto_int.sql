-- ============================================================
-- 28_ddl_catalogo_tipo_pto_int.sql
-- 2026-12-12. Catalogo V_TIPO_PUNTO_INTERES del Teradata de origen.
-- (repo strct / db_rcncr_btch_rdshft_strct)
-- UTF-8 sin BOM. ASCII sin acentos a proposito.
--
-- ORIGEN: volcado de REC_VISTA.V_TIPO_PUNTO_INTERES entregado por el usuario
-- el 2026-12-12. SETENTA Y CINCO filas, sin un Cod_Tipo_Punto_Interes_Host
-- repetido: el join no multiplica.
--
-- ------------------------------------------------------------
-- ESTE CATALOGO CIERRA UNA HIPOTESIS QUE LLEVABA ABIERTA DESDE EL
-- 2026-10-22, Y LA CONFIRMA. El encabezado de
-- 27_ddl_catalogo_hom_tipo_pto_int.sql decia que la llave del join de
-- homologacion era una suposicion, porque Cod_Tipo_Punto_Interes_Host es
-- columna de V_TIPO_PUNTO_INTERES y ese catalogo no se habia entregado.
-- Ya esta entregado, y la cadena del legado es exactamente la que se
-- supuso (Novedad.sql:4811, :4891):
--
--   V_PUNTO_DE_INTERES_GEO.Cod_DW_Tipo_Punto_Interes
--     -> V_TIPO_PUNTO_INTERES      (61344 = Cajeros, Host 3578)
--        -> V_Hom_Tipo_Pto_Int_Linea  ON Host = Valor_Fuente
--           -> TIPO
--
-- Los 34 Valor_Fuente del catalogo de homologacion son un subconjunto de
-- estos 75 Host, y son codigos SIC de cuatro digitos.
--
-- LO QUE SIGUE SIN PROBARSE, y conviene no darlo por cerrado: que la col07
-- del contrato Salida_Distancias traiga ese Host y no otra cosa. Nuestra
-- fuente no es V_PUNTO_DE_INTERES_GEO sino ArcGIS directo, de modo que lo
-- unico que lo cierra es un archivo de distancias REAL. El simulador de
-- dt/docs/geo escribe el Host a proposito, pero el contenido lo elegimos
-- nosotros y por tanto no prueba nada sobre el proveedor.
--
-- QUE SE PERSISTE Y QUE NO. Cod_DW_Pais vale 1 en las setenta y cinco y no
-- lo lee nadie: fuera, igual que en el catalogo de homologacion. Las otras
-- tres se quedan -- el Cod_DW porque es la llave del legado hacia
-- V_PUNTO_DE_INTERES_GEO el dia que esa vista llegue.
--
-- EL VOLCADO TRAIA MOJIBAKE Y SE TRANSLITERO A ASCII, que es lo que el
-- chequeo 2 de validar.sh exige. Cuatro descripciones llegaron con el
-- acento roto y aqui van sin el: Artes Escenicas, Servicios Medicos, Cafe
-- y Banos Publicos.
--
-- NO se tocan los esquemas: bdm_datos es compartido y un
-- DROP SCHEMA ... CASCADE desde strct es el incidente DEV #256.
-- ============================================================

CREATE TABLE IF NOT EXISTS bdm_datos.catalogo_tipo_pto_int (
  cod_dw_tipo_punto_interes      INTEGER,       -- llave del legado hacia V_PUNTO_DE_INTERES_GEO
  cod_tipo_punto_interes_host    VARCHAR(60),   -- el SIC: llave contra catalogo_hom_tipo_pto_int
  descripcion_tipo_punto_interes VARCHAR(200)   -- cabe en mat_info_punto_interes (VARCHAR(1000))
)
DISTSTYLE ALL;   -- 75 filas: replicarlo cuesta menos que redistribuirlo

TRUNCATE TABLE bdm_datos.catalogo_tipo_pto_int;

-- VALUES como constructor de tabla NO existe en Redshift: UNION ALL, con el
-- CAST explicito en la PRIMERA rama, que es la que fija el tipo del nodo.
INSERT INTO bdm_datos.catalogo_tipo_pto_int
  (cod_dw_tipo_punto_interes, cod_tipo_punto_interes_host, descripcion_tipo_punto_interes)
  SELECT CAST(61343 AS INTEGER), CAST('2084' AS VARCHAR(60)), CAST('Bodega de Vinos' AS VARCHAR(200)) UNION ALL
  SELECT 61344, '3578', 'Cajeros' UNION ALL
  SELECT 61345, '4013', 'Estacion Ferroviaria' UNION ALL
  SELECT 61346, '4100', 'Estacion Central Ferroviaria' UNION ALL
  SELECT 61347, '4170', 'Terminal de Buses' UNION ALL
  SELECT 61348, '4493', 'Centro de Deporte Acuaticos' UNION ALL
  SELECT 61349, '4581', 'Aeropuerto' UNION ALL
  SELECT 61350, '5000', 'Negocios' UNION ALL
  SELECT 61351, '5400', 'Supermercado' UNION ALL
  SELECT 61352, '5511', 'Concesionario Automoviles' UNION ALL
  SELECT 61353, '5512', 'Concesionario Autos - Autos Usados' UNION ALL
  SELECT 61354, '5540', 'Estacion de Gasolina' UNION ALL
  SELECT 61355, '5571', 'Concesionario Motos' UNION ALL
  SELECT 61356, '5800', 'Restaurante' UNION ALL
  SELECT 61357, '5813', 'Vida Nocturna' UNION ALL
  SELECT 61358, '5999', 'Monumento Historico' UNION ALL
  SELECT 61359, '6000', 'Bancos' UNION ALL
  SELECT 61360, '6512', 'Centro Comercial' UNION ALL
  SELECT 61361, '7011', 'Hotel' UNION ALL
  SELECT 61362, '7013', 'Hostal' UNION ALL
  SELECT 61363, '7389', 'Informacion Turistica' UNION ALL
  SELECT 61364, '7510', 'Agencia de Renta de Autos' UNION ALL
  SELECT 61365, '7520', 'Parqueadero' UNION ALL
  SELECT 61366, '7521', 'Parqueadero Cubierto' UNION ALL
  SELECT 61367, '7522', 'Parqueadero Bahia' UNION ALL
  SELECT 61368, '7538', 'Mantenimiento Automotriz' UNION ALL
  SELECT 61369, '7832', 'Cines' UNION ALL
  SELECT 61370, '7929', 'Artes Escenicas' UNION ALL
  SELECT 61371, '7933', 'Bolera' UNION ALL
  SELECT 61372, '7940', 'Complejo Deportivo' UNION ALL
  SELECT 61373, '7947', 'Parque/Area Recreativa' UNION ALL
  SELECT 61374, '7985', 'Casino' UNION ALL
  SELECT 61375, '7990', 'Centro de Convenciones' UNION ALL
  SELECT 61376, '7992', 'Campo de Golf' UNION ALL
  SELECT 61377, '7994', 'Centro Comunitario' UNION ALL
  SELECT 61378, '7996', 'Parque de Atracciones' UNION ALL
  SELECT 61379, '7997', 'Centro Deportivo' UNION ALL
  SELECT 61380, '7998', 'Pista de Hielo' UNION ALL
  SELECT 61381, '7999', 'Atraccion Turistica' UNION ALL
  SELECT 61382, '8060', 'Hospitales' UNION ALL
  SELECT 61383, '8200', 'Educacion Superior' UNION ALL
  SELECT 61384, '8211', 'Colegios - Escuelas' UNION ALL
  SELECT 61385, '8231', 'Biblioteca' UNION ALL
  SELECT 61386, '8410', 'Museo' UNION ALL
  SELECT 61387, '9121', 'Alcaldia - Gobernacion' UNION ALL
  SELECT 61388, '9211', 'Corte - Tribunal' UNION ALL
  SELECT 61389, '9221', 'Estacion de Policia' UNION ALL
  SELECT 61390, '9517', 'Zona de Camping' UNION ALL
  SELECT 61391, '9525', 'Oficinas de Gobierno' UNION ALL
  SELECT 61392, '9535', 'Tienda' UNION ALL
  SELECT 61393, '9537', 'Almacen de Ropa' UNION ALL
  SELECT 61394, '9545', 'Almacen por Departamentos' UNION ALL
  SELECT 61395, '9560', 'Almacen Hogar' UNION ALL
  SELECT 61396, '9565', 'Droguerias - Farmacia' UNION ALL
  SELECT 61397, '9567', 'Almacen por Especialidades' UNION ALL
  SELECT 61398, '9568', 'Tienda Articulos Deportivos' UNION ALL
  SELECT 61399, '9583', 'Servicios Medicos' UNION ALL
  SELECT 61400, '9589', 'Banos Publicos' UNION ALL
  SELECT 61401, '9590', 'Zona Residencial/Edificio' UNION ALL
  SELECT 61402, '9591', 'Cementerio' UNION ALL
  SELECT 61403, '9593', 'Servicios de Transporte' UNION ALL
  SELECT 61404, '9707', 'Abordaje Estacion' UNION ALL
  SELECT 61405, '9708', 'Entrada - Salida Estacion' UNION ALL
  SELECT 61406, '9714', 'Centro de Carga' UNION ALL
  SELECT 61407, '9715', 'Base Militar' UNION ALL
  SELECT 61408, '9986', 'Tienda Informatica' UNION ALL
  SELECT 61409, '9987', 'Almacen Articulos Electronicos' UNION ALL
  SELECT 61410, '9988', 'Tienda Suministros Oficina' UNION ALL
  SELECT 61411, '9989', 'Parada de Taxi' UNION ALL
  SELECT 61412, '9991', 'Zona Industrial' UNION ALL
  SELECT 61413, '9992', 'Centro de Culto' UNION ALL
  SELECT 61414, '9993', 'Embajada - Consulado' UNION ALL
  SELECT 61415, '9994', 'Consulado' UNION ALL
  SELECT 61416, '9995', 'Libreria' UNION ALL
  SELECT 61417, '9996', 'Cafe';
