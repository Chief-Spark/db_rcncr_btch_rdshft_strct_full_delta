-- ============================================================
-- 02b_vistas_insumo_mock.sql
-- Insumo MOCK para SPs sp_unificacion_mock_*
-- Fuente: bdm_stage (seed / suite TC) - NO lee edf_views / DS real
-- Los SPs reales siguen en 02_vistas_insumo_edf_views.sql (v_xpm_*)
-- ============================================================

DROP VIEW IF EXISTS bdm_tempo.v_mock_contacto_canal;
DROP VIEW IF EXISTS bdm_tempo.v_mock_contacto_direccion;
DROP VIEW IF EXISTS bdm_tempo.v_mock_ciiu_persona;
DROP VIEW IF EXISTS bdm_tempo.v_mock_reporte_relacion_persona_ubica;
DROP VIEW IF EXISTS bdm_tempo.v_mock_direccion_fisica;
DROP VIEW IF EXISTS bdm_tempo.v_mock_ubicacion_estandarizada;
DROP VIEW IF EXISTS bdm_tempo.v_mock_relacion_persona_ubicacion;

-- SLCOPRBA-1354 (M2): UNION ALL con las RPU sinteticas que produce el motor,
-- espejo de lo que hace v_xpm_relacion_persona_ubicacion con rpu_generada.
-- CAMBIO DE COMPORTAMIENTO DELIBERADO: orden_prioridad deja de leerse de
-- bdm_stage y pasa a calcularse con ROW_NUMBER SOBRE LA UNION, igual que en la
-- vista real. Antes el mock honraba el valor sembrado y el real lo calculaba:
-- eran dos semanticas distintas. Ningun consumidor de la cadena depende de ese
-- valor (R1 calcula su propio ROW_NUMBER y el Ordenamiento toma el suyo de
-- rpu_orden_prioridad), de modo que el cambio alinea sin romper nada.
-- SLCOPRBA-1354 (M7): ind_unificacion se DERIVA de bdm_datos.unificacion_direccion_mock.
--
-- Antes la rama del datashare lo exponia como CAST(NULL AS INTEGER), es decir
-- "nada esta unificado nunca", y el filtro de estado del insumo
-- (ind_unificacion IS NULL, el del legado en V_Insumo_Unificacion_Regla1) no
-- filtraba nada: cada DELTA re-procesaba todo lo ya unificado.
--
-- El legado marca el estado con la quinta pasada del TPT
-- (P0020_UNIFICACION_DIRECCION_130.TPT, lineas 281-292):
--     UPDATE <RELACION_PERSONA_UBICACION> SET IND_UNIFICACION = 1
-- sobre las filas que acaba de unificar. En el consumidor no se puede escribir
-- la tabla del PRODUCTOR -- los objetos de un datashare son de solo lectura --
-- pero el estado no hace falta almacenarlo: una direccion esta unificada si y
-- solo si aparece como HIJA en bdm_datos.unificacion_direccion_mock, que es exactamente el
-- conjunto que el TPT marca. Se deriva, y asi no hay una segunda fuente de
-- verdad que se pueda desincronizar.
--
-- El reset del FULL sale gratis: el orquestador ya trunca bdm_datos.unificacion_direccion_mock
-- en su paso 6, antes de preparar el insumo, de modo que un FULL ve el estado
-- vacio y re-procesa todo.
--
-- Da 1 o NULL, no 1 o 0: el filtro del insumo es IS NULL, igual que el legado.
-- DISTINCT en el subquery: la Clave_Unificacion es el PAR
-- (cod_dw_persona_ubic, cod_dw_direccion_unificada), asi que una misma
-- direccion puede tener mas de una fila y un join directo DUPLICARIA el insumo.
CREATE OR REPLACE VIEW bdm_tempo.v_mock_relacion_persona_ubicacion AS
SELECT
  rpu_u.cod_dw_persona_ubic,
  rpu_u.id_buro_persona,
  rpu_u.cod_pin_persona,
  rpu_u.cod_dw_ubic,
  rpu_u.cod_dw_direccion_fisica,
  rpu_u.cod_dw_tipo_ubicacion_dir,
  -- Derivado O almacenado, en ese orden. El almacenado importa en las dos
  -- vias: en mock es el que siembra la matriz (la posicion YA_UNIF marca con
  -- 1 la ultima direccion del grupo y es lo que la hace funcionar), y en real
  -- es el de rpu_generada. La rama del datashare aporta NULL, asi que alli
  -- manda la derivacion.
  CASE WHEN est.cod_dw_persona_ubic IS NOT NULL THEN 1
       ELSE rpu_u.ind_unificacion END AS ind_unificacion,
  ROW_NUMBER() OVER (
    PARTITION BY rpu_u.id_buro_persona, rpu_u.cod_dw_ubic, rpu_u.cod_dw_tipo_ubicacion_dir
    ORDER BY rpu_u.fecha_relacion_persona_ubicaci DESC NULLS LAST, rpu_u.cod_dw_persona_ubic
  ) AS orden_prioridad,
  rpu_u.fecha_relacion_persona_ubicaci,
  rpu_u.lote,
  rpu_u.cod_tipo_ident_fte,
  rpu_u.bloqueado
FROM (
  -- SLCOPRBA-1354: CAST EXPLICITO EN LAS DOS RAMAS.
  -- Antes de M2 esta vista NO tenia UNION: leia una sola fuente, asi que
  -- ninguna columna estaba pareada contra nada y los tipos no importaban. Al
  -- introducir el UNION ALL hay que garantizar que cada par case, y el riesgo
  -- NO lo avisa el despliegue: la vista es WITH NO SCHEMA BINDING, de modo que
  -- Redshift la crea sin validar y el error aparece recien cuando alguien la
  -- CONSULTA ("UNION types integer and character varying cannot be matched",
  -- que es como se cayo el job #279 en 04_vistas_insumo_ordenamiento).
  -- Casteando ambas ramas la union no puede romperse por tipos, y los tipos de
  -- salida de la vista quedan fijos y documentados.
  -- Los VARCHAR no se castean a proposito: Redshift ensancha solo al unir dos
  -- VARCHAR de distinto largo, y castear a lo ancho fijo arriesgaria truncar.
  -- En mock cod_tipo_ident_fte es VARCHAR(20) en las DOS fuentes
  -- (bdm_stage.relacion_persona_ubicacion y rpu_generada_mock), al reves que en
  -- la via real donde el datashare lo expone como INTEGER. Por eso aqui NO se
  -- castea a INTEGER: los SP mock lo comparan como texto ( = '3' ).
  SELECT
    CAST(cod_dw_persona_ubic            AS BIGINT)   AS cod_dw_persona_ubic,
    CAST(id_buro_persona                AS BIGINT)   AS id_buro_persona,
    CAST(cod_pin_persona                AS BIGINT)   AS cod_pin_persona,
    CAST(cod_dw_ubic                    AS BIGINT)   AS cod_dw_ubic,
    CAST(cod_dw_direccion_fisica        AS BIGINT)   AS cod_dw_direccion_fisica,
    CAST(cod_dw_tipo_ubicacion_dir      AS INTEGER)  AS cod_dw_tipo_ubicacion_dir,
    CAST(ind_unificacion                AS INTEGER)  AS ind_unificacion,
    CAST(fecha_relacion_persona_ubicaci AS DATE)     AS fecha_relacion_persona_ubicaci,
    CAST(lote                           AS INTEGER)  AS lote,
    cod_tipo_ident_fte                               AS cod_tipo_ident_fte,
    -- SLCOPRBA-1355: bloqueado se PROPAGA desde la tabla base, ya no es la
    -- constante 0. Mientras fue constante, el filtro
    -- COALESCE(rpu.bloqueado, 0) = 0 de los insumos de R1 y R2 era siempre
    -- verdadero y los criterios R1-06 y G-04 no se podian afirmar: el codigo
    -- excluia bloqueadas pero el universo no tenia ninguna. Lo siembra el
    -- arquetipo ARQ 59.
    CAST(COALESCE(bloqueado, 0)         AS SMALLINT) AS bloqueado
  -- Fase 1 (incidente de PDN, query 2847210): se lee la BASE MATERIALIZADA, no
  -- la tabla de semillas. La construye una vez por lote
  -- bdm_datos.sp_preparar_base_contacto_mock, espejo del edf. Aqui no hay
  -- beneficio que medir -- el mock no tiene volumen --: lo que se prueba es la
  -- PLOMERIA, que es lo unico que la bateria puede probar. El UNION ALL de
  -- abajo NO se toca, por la misma razon que en la via real: el motor de la R2
  -- escribe rpu_generada_mock DURANTE la corrida.
  --
  -- SOLO SE CABLEA ESTA DE LAS TRES HERMANAS, y es una desviacion deliberada
  -- del plan. v_mock_ubicacion_estandarizada y v_mock_direccion_fisica leen
  -- bdm_stage.ubicacion_estandarizada y bdm_stage.direccion_fisica para sacar
  -- seis columnas que v_mock_contacto_direccion expone como NULL casteado:
  -- tipo_ubicacion, y las cuatro de via mas numero_puerta, que son EL CRITERIO
  -- DE LA REGLA 3 (SLCOPRBA-1355 las saco de constantes nulas justo para que
  -- R3 tuviera con que comparar). Cablearlas a la base las devolveria a NULL y
  -- tumbaria R3-01..R3-10 sin que falte una sola fila. En la via real no pasa:
  -- alli esas seis SI viajan en v_xpm_contacto_direccion.
  FROM bdm_tempo.stg_mock_base_contacto
  UNION ALL
  SELECT
    CAST(cod_dw_persona_ubic            AS BIGINT),
    CAST(id_buro_persona                AS BIGINT),
    CAST(cod_pin_persona                AS BIGINT),
    CAST(cod_dw_ubic                    AS BIGINT),
    CAST(cod_dw_direccion_fisica        AS BIGINT),
    CAST(cod_dw_tipo_ubicacion_dir      AS INTEGER),
    CAST(ind_unificacion                AS INTEGER),
    CAST(fecha_relacion_persona_ubicaci AS DATE),
    CAST(lote                           AS INTEGER),
    cod_tipo_ident_fte,
    -- La rama del motor se queda en 0: una direccion que el proceso acaba de
    -- crear no puede tener reclamacion del titular.
    CAST(0                              AS SMALLINT)
  FROM bdm_datos.rpu_generada_mock
  WHERE fecha_inactivacion IS NULL
) rpu_u
LEFT JOIN ( SELECT DISTINCT cod_dw_persona_ubic
              FROM bdm_datos.unificacion_direccion_mock ) est
       ON est.cod_dw_persona_ubic = rpu_u.cod_dw_persona_ubic
WITH NO SCHEMA BINDING;

-- SLCOPRBA-1355: dos cambios, los dos para que la Regla 3 pueda existir.
--
-- 1) tipo_ubicacion deja de ser CAST(NULL AS VARCHAR(50)) y sale de la tabla.
--    Es el criterio de ENTRADA de R3 ("aplica exclusivamente a direcciones de
--    tipo Via"); mientras fue una constante nula, el filtro era siempre falso
--    o siempre verdadero segun como se escribiera, y el criterio no se podia
--    afirmar con dato.
--
-- 2) latitud/longitud se COALESCEan contra bdm_datos.geo_atributos_mock.
--    Esto cierra el segundo de los dos defectos encadenados de CA-04: el Ciclo
--    GEO escribe las coordenadas en geo_atributos y NINGUNA vista de insumo las
--    leia, de modo que la Regla 3 no veia nunca lo que el Ciclo GEO produce. En
--    la via real el agujero es total: v_xpm_contacto_direccion expone
--    latitud/longitud como CAST(NULL AS DECIMAL(10,6)) -- el datashare no las
--    publica -- asi que geo_atributos es la UNICA fuente posible y sin este
--    COALESCE R3 no podria unificar jamas sobre datos reales.
--
--    GANA LA SEMBRADA, no la geocodificada: COALESCE(ubi.latitud, g.latitud).
--    La tabla mock es la fuente de verdad del fixture (el ARQ 56 siembra sus
--    propias coordenadas como control negativo del Exportador_GEO) y el Ciclo
--    GEO solo debe APORTAR lo que falta. En la via real el primer termino es
--    siempre NULL, de modo que alli el orden no cambia nada.
--
--    UNA FILA POR UBICACION: geo_atributos no tiene clave unica declarada --
--    Redshift no las impone -- y una ubicacion puede tener fila en varios
--    Lotes. Sin reducir, el LEFT JOIN multiplicaria el insumo de TODAS las
--    reglas, no solo de R3. Se toma la mas reciente por lote y solo si trae
--    las dos coordenadas.
CREATE OR REPLACE VIEW bdm_tempo.v_mock_ubicacion_estandarizada AS
SELECT
  ubi.cod_dw_ubic,
  ubi.texto_ubicacion,
  ubi.texto_ubicacion AS texto_ubicacion_normalizado,
  ubi.texto_ubicacion AS texto_ubicacion_original,
  CAST(NULL AS DECIMAL(5,4)) AS score_estandarizacion,
  -- 2026-10-20 (D-EDF-12): mismo nombre y tipo que la vista real. El mock no
  -- trae score, asi que la gestion es NULL y cuenta como valida: el tablero
  -- no se mueve.
  CAST(NULL AS VARCHAR(20)) AS descripcion_gestion_registro,
  ubi.cod_dw_ciudad,
  ubi.cod_dw_ciudad AS cod_dw_municipio,
  ubi.departamento,
  ubi.municipio,
  ubi.tipo_ubicacion,
  CAST(NULL AS INTEGER) AS cod_dw_tipo_ubicacion,
  -- 2026-12-13 (SLCOPRBA-1449): paridad de columnas con la vista real, que
  -- las expone desde el datashare con guarda de forma. El mock no las siembra
  -- -- el alcance de esta tanda es la via REAL --, pero la columna tiene que
  -- existir con el mismo nombre, tipo y orden: un espejo con una columna de
  -- menos revienta al EJECUTAR el SP, no al crearlo, y validar.sh no lo ve.
  CAST(NULL AS VARCHAR(100)) AS barrio,
  CAST(NULL AS VARCHAR(20))  AS codigo_postal,
  CAST(NULL AS VARCHAR(100)) AS localidad,
  CAST(NULL AS VARCHAR(10))  AS estrato,
  COALESCE(ubi.latitud,  CAST(g.latitud  AS DECIMAL(12,8))) AS latitud,
  COALESCE(ubi.longitud, CAST(g.longitud AS DECIMAL(12,8))) AS longitud
FROM bdm_stage.ubicacion_estandarizada ubi
LEFT JOIN (
  SELECT cod_dw_ubic, latitud, longitud
  FROM ( SELECT cod_dw_ubic, latitud, longitud,
                ROW_NUMBER() OVER (PARTITION BY cod_dw_ubic
                                   ORDER BY lote DESC NULLS LAST) AS rn
           FROM bdm_datos.geo_atributos_mock
          WHERE latitud IS NOT NULL AND longitud IS NOT NULL ) z
  WHERE rn = 1
) g ON g.cod_dw_ubic = ubi.cod_dw_ubic
WITH NO SCHEMA BINDING;

-- SLCOPRBA-1354 (M2): UNION ALL con las direcciones que produce el motor.
-- Las columnas de via siguen siendo NULL en la rama de semillas (bdm_stage no
-- las almacena) pero SI llegan con valor desde direccion_fisica_generada_mock,
-- que las hereda de la direccion de origen igual que el real.
CREATE OR REPLACE VIEW bdm_tempo.v_mock_direccion_fisica AS
SELECT
  cod_dw_direccion_fisica,
  complemento,
  tipo_via_principal,
  via_principal,
  via_generadora,
  numero_puerta,
  cod_dw_ubic,
  generada_enriquecida
FROM (
  -- SLCOPRBA-1354: CAST EXPLICITO de las columnas NUMERICAS en las dos ramas,
  -- por la misma razon que en la vista de relacion_persona_ubicacion: la vista
  -- es WITH NO SCHEMA BINDING y un desajuste de tipos en el UNION no se detecta
  -- al desplegar, solo al consultarla. Los VARCHAR se dejan sin castear: al unir
  -- dos VARCHAR Redshift ensancha solo, y fijar un ancho arriesgaria truncar.
  SELECT
    CAST(cod_dw_direccion_fisica AS BIGINT)    AS cod_dw_direccion_fisica,
    complemento,
    -- SLCOPRBA-1355: salen de la tabla, ya no son constantes nulas. Son el
    -- criterio de la Regla 3 (tipo de via, via principal, via generadora y
    -- numero de puerta); mientras fueron NULL, R3 no tenia con que comparar.
    -- Los CAST se mantienen por el UNION ALL con direccion_fisica_generada_mock
    -- y van a los MISMOS tipos que declara esa tabla.
    CAST(tipo_via_principal AS VARCHAR(50))    AS tipo_via_principal,
    CAST(via_principal      AS VARCHAR(100))   AS via_principal,
    CAST(via_generadora     AS VARCHAR(100))   AS via_generadora,
    CAST(numero_puerta      AS VARCHAR(50))    AS numero_puerta,
    CAST(cod_dw_ubic             AS BIGINT)    AS cod_dw_ubic,
    CAST(COALESCE(generada_enriquecida, 0) AS INTEGER) AS generada_enriquecida
  FROM bdm_stage.direccion_fisica
  UNION ALL
  SELECT
    CAST(cod_dw_direccion_fisica AS BIGINT),
    complemento,
    tipo_via_principal,
    via_principal,
    via_generadora,
    numero_puerta,
    CAST(cod_dw_ubic             AS BIGINT),
    CAST(COALESCE(generada_enriquecida, 1) AS INTEGER)
  FROM bdm_datos.direccion_fisica_generada_mock
  WHERE fecha_inactivacion IS NULL
) df_u
WITH NO SCHEMA BINDING;

CREATE OR REPLACE VIEW bdm_tempo.v_mock_reporte_relacion_persona_ubica AS
SELECT
  cod_dw_persona_ubic,
  id_buro_suscriptor,
  cod_suscriptor,
  fecha_reporte,
  -- 2026-10-21 (T5): la columna existe para que el espejo declare el mismo
  -- contrato que v_xpm_reporte_relacion_persona_ubica, y vale 'CAM' FIJO a
  -- proposito: el mock no siembra typeOfData, y un valor constante deja el
  -- grano de la etapa 2 como estaba. El tablero no se mueve, que es la
  -- condicion con la que se aprobo T5.
  CAST('CAM' AS VARCHAR(30)) AS fuente
FROM bdm_stage.reporte_relacion_persona_ubica
WITH NO SCHEMA BINDING;

-- Espejo de v_xpm_actividad_economica_persona (D-NOV-06). Lee la MISMA
-- semilla que v_mock_ciiu_persona a proposito: el mock siembra una actividad
-- por persona y no tiene segundarias ni camara de comercio, de modo que el
-- universo mock no cambia y el tablero no se mueve. El dia que se siembre un
-- arquetipo con varias actividades, esta vista es la que hay que ensanchar.
CREATE OR REPLACE VIEW bdm_tempo.v_mock_actividad_economica_persona AS
SELECT
  id_buro_persona,
  cod_act_econo_ciiu_fte
FROM bdm_stage.ciiu_persona
WITH NO SCHEMA BINDING;

CREATE OR REPLACE VIEW bdm_tempo.v_mock_ciiu_persona AS
SELECT
  id_buro_persona,
  cod_act_econo_ciiu_fte
FROM bdm_stage.ciiu_persona
WITH NO SCHEMA BINDING;

-- ============================================================
-- SLCOPRBA-1355: espejos mock de las dos vistas base que consume el
-- Ordenamiento (sp_ordenamiento_preparar_insumos_*). Exponen EXACTAMENTE los
-- mismos nombres de columna que v_xpm_contacto_direccion y v_xpm_contacto_canal
-- para que el preparar mock materialice las mismas tablas de staging y los SP
-- de scoring / consolidacion REALES corran sobre datos mock sin modificacion.
-- Las columnas que el stage mock no almacena se exponen como NULL casteado, de
-- modo que el SELECT cd.* de stg_contacto_direccion_rpu conserve la forma.
-- ============================================================

CREATE OR REPLACE VIEW bdm_tempo.v_mock_contacto_direccion AS
SELECT
  CAST(rpu.cod_pin_persona AS VARCHAR(50))   AS pin,
  CAST(NULL AS BIGINT)                       AS relationalizelastupdate,
  rpu.cod_dw_ubic,
  rpu.cod_dw_persona_ubic,
  rpu.cod_dw_direccion_fisica,
  rpu.id_buro_persona,
  rpu.cod_pin_persona,
  rpu.cod_dw_tipo_ubicacion_dir,
  ubi.texto_ubicacion,
  ubi.texto_ubicacion                        AS texto_ubicacion_normalizado,
  ubi.texto_ubicacion                        AS texto_ubicacion_original,
  CAST(NULL AS DECIMAL(5,4))                 AS score_estandarizacion,
  CAST(NULL AS VARCHAR(20))                  AS descripcion_gestion_registro,
  ubi.cod_dw_ciudad,
  ubi.departamento,
  ubi.municipio,
  CAST(NULL AS VARCHAR(50))                  AS tipo_ubicacion,
  df.complemento,
  CAST(NULL AS VARCHAR(50))                  AS tipo_via_principal,
  CAST(NULL AS VARCHAR(100))                 AS via_principal,
  CAST(NULL AS VARCHAR(100))                 AS via_generadora,
  CAST(NULL AS VARCHAR(50))                  AS numero_puerta,
  rpu.fecha_relacion_persona_ubicaci,
  rpu.fecha_relacion_persona_ubicaci         AS fecha_primera_relacion,
  ubi.latitud,
  ubi.longitud,
  rpu.cod_tipo_ident_fte,
  rpu.lote,
  -- Fase 1: el indicador viaja en la base, al contrario que en la via real,
  -- donde es NULL constante. Aqui esta SEMBRADO (arquetipo YA_UNIF,
  -- seed_mock_matriz.sql:63) y es el unico portador de ese caso: al arrancar
  -- un FULL, unificacion_direccion_mock esta truncada y el LEFT JOIN de
  -- v_mock_relacion_persona_ubicacion no aporta nada. Si esta columna no
  -- llegara a la base, YA_UNIF dejaria de certificar que "las direcciones ya
  -- unificadas no deben volver a tomarse", y lo haria EN SILENCIO: sin perder
  -- una fila y sin un error.
  CAST(rpu.ind_unificacion AS INTEGER)       AS ind_unificacion,
  -- Fase 1 (incidente de PDN, query 2847210): FALTABA, y no era deuda
  -- cosmetica. La vista real declara 29 columnas y esta declaraba 28: la que
  -- faltaba es justo la del filtro que la Fase 1 adelanta, de modo que
  -- sp_preparar_base_contacto_mock -- ya desplegado -- hacia
  -- WHERE COALESCE(bloqueado, 0) = 0 contra una vista que no la expone.
  -- No es codigo muerto que sobra: es un error semantico que validar.sh no ve
  -- (las comillas cuadran y la sintaxis es valida) y que solo revienta al
  -- EJECUTAR el SP. Misma clase que anadir una columna al insumo real y no al
  -- espejo (SLCOPRBA-1355).
  -- Sale de la tabla base, como en v_mock_relacion_persona_ubicacion: la
  -- siembra el ARQ 59. INTEGER porque la real es un CASE de 1/0; la vista de
  -- RPU la castea a SMALLINT despues, igual que en la via real.
  CAST(COALESCE(rpu.bloqueado, 0) AS INTEGER) AS bloqueado,
  -- 2026-12-13 (SLCOPRBA-1449): paridad de columnas con la vista real, que
  -- las expone desde el datashare con guarda de forma. El mock no las siembra
  -- -- el alcance de esta tanda es la via REAL --, pero la columna tiene que
  -- existir con el mismo nombre, tipo y orden: un espejo con una columna de
  -- menos revienta al EJECUTAR el SP, no al crearlo, y validar.sh no lo ve.
  CAST(NULL AS VARCHAR(100)) AS barrio,
  CAST(NULL AS VARCHAR(20))  AS codigo_postal,
  CAST(NULL AS VARCHAR(100)) AS localidad,
  CAST(NULL AS VARCHAR(10))  AS estrato
FROM bdm_stage.relacion_persona_ubicacion rpu
JOIN bdm_stage.ubicacion_estandarizada ubi
  ON rpu.cod_dw_ubic = ubi.cod_dw_ubic
LEFT JOIN bdm_stage.direccion_fisica df
  ON rpu.cod_dw_direccion_fisica = df.cod_dw_direccion_fisica
WITH NO SCHEMA BINDING;

CREATE OR REPLACE VIEW bdm_tempo.v_mock_contacto_canal AS
SELECT
  cod_dw_persona_ubic,
  -- SLCOPRBA-1449 (tanda B, D-ORD-10): espejo de cod_dw_contacto_propio.
  -- La fuente mock no tiene ci.id ni ci.index, de modo que la llave se deriva
  -- de lo que SI identifica un contacto en bdm_stage.contacto_canal: la
  -- direccion a la que se vincula, el tipo y el valor. El seed siembra un
  -- solo contacto por (direccion, tipo), asi que el par ya bastaria; el valor
  -- entra para que la llave siga siendo unica si algun dia se siembran dos.
  FNV_HASH(CAST(cod_dw_persona_ubic AS VARCHAR) || ':'
           || COALESCE(contact_type, '') || ':'
           || COALESCE(valor_contacto, ''))      AS cod_dw_contacto_propio,
  id_buro_persona,
  cod_pin_persona,
  contact_type,
  valor_contacto,
  -- SLCOPRBA-1449: EL CANAL FALTABA EN EL ESPEJO Y LA VISTA REAL SI LO TIENE
  -- (03_vistas_contacto_canal_edf_views.sql, columna canal). Era una
  -- divergencia de PARIDAD preexistente, invisible porque el unico lector del
  -- espejo -- sp_ordenamiento_preparar_insumos_mock.sql:375 -- filtra por
  -- contact_type y no por canal. La regla se copia literal de la real: el
  -- catalogo dice el USO del numero, no si es fijo o celular, de modo que un
  -- 4, 5, 6 o 13 con diez digitos que empieza por 3 es movil.
  CAST(CASE
    WHEN contact_type IN ('1', '2', '3', '7', '8')                  THEN 'DIR'
    WHEN contact_type = '9'                                         THEN 'CEL'
    WHEN contact_type IN ('10', '14')                               THEN 'EMA'
    WHEN contact_type IN ('4', '5', '6', '13')
     AND LEN(valor_contacto) = 10
     AND LEFT(valor_contacto, 1) = '3'                              THEN 'CEL'
    WHEN contact_type IN ('4', '5', '6', '13')                      THEN 'TEL'
  END AS VARCHAR(3))                                   AS canal,
  texto_ubicacion_vinculo,
  cod_dane_ciudad,
  fecha_contacto,
  id_buro_suscriptor,
  cod_tipo_cta_fte,
  cod_suscriptor
FROM bdm_stage.contacto_canal
WITH NO SCHEMA BINDING;


-- ============================================================
-- SLCOPRBA-1355 -- Espejos mock del contrato de la Fase 2.
-- Mismas columnas que v_xpm_cuenta y v_xpm_comportamiento_cta; la diferencia
-- es que estas SI tienen filas, las que siembra seed_mock_matriz_ord.sql.
-- ============================================================

CREATE OR REPLACE VIEW bdm_tempo.v_mock_cuenta AS
SELECT
  CAST(cod_dw_cta                  AS BIGINT)        AS cod_dw_cta,
  CAST(id_buro_persona             AS BIGINT)        AS id_buro_persona,
  CAST(cod_pin_persona             AS BIGINT)        AS cod_pin_persona,
  CAST(cod_suscriptor              AS CHAR(6))       AS cod_suscriptor,
  CAST(cod_tipo_cta_fte            AS VARCHAR(10))   AS cod_tipo_cta_fte,
  CAST(cod_tipo_obligacion_fte     AS VARCHAR(10))   AS cod_tipo_obligacion_fte,
  CAST(cod_tipo_rel_con_cta_fte    AS VARCHAR(10))   AS cod_tipo_rel_con_cta_fte,
  CAST(cod_clase_garantia_buro_fte AS VARCHAR(10))   AS cod_clase_garantia_buro_fte,
  CAST(num_cuotas_pactadas         AS INTEGER)       AS num_cuotas_pactadas,
  CAST(fecha_nov                   AS DATE)          AS fecha_nov,
  CAST(valor_saldo                 AS DECIMAL(18,2)) AS valor_saldo,
  CAST(valor_cuota_mensual         AS DECIMAL(18,2)) AS valor_cuota_mensual,
  CAST(numero_dias_mora            AS INTEGER)       AS numero_dias_mora,
  CAST(num_cuotas_pagadas          AS INTEGER)       AS num_cuotas_pagadas
FROM bdm_stage.mock_cuenta
WITH NO SCHEMA BINDING;

CREATE OR REPLACE VIEW bdm_tempo.v_mock_comportamiento_cta AS
SELECT
  CAST(cod_dw_cta  AS BIGINT)  AS cod_dw_cta,
  CAST(tipo        AS CHAR(1)) AS tipo,
  CAST(fecha_corte AS DATE)    AS fecha_corte
FROM bdm_stage.mock_comportamiento_cta
WITH NO SCHEMA BINDING;

-- ============================================================
-- v_mock_persona_basica (2026-10-21, dominio INFO BASICA / d4)
-- Espejo de v_xpm_persona_basica. MISMOS nombres y MISMOS tipos de columna,
-- para que sp_novedades_info_basica_mock sea el real con las fuentes
-- cambiadas y nada mas.
--
-- NO ES UNA SUSTITUCION DE TABLA: ES UNA DERIVACION, y conviene saber por
-- que. El mock no siembra atributos de persona -- no hay una
-- bdm_stage.persona_basica -- y sembrarla pedia tocar los tres
-- seed_mock_matriz*, que es justo donde un cambio mueve los tableros. Lo que
-- el mock tiene que probar aqui no son nombres realistas: es que el SP
-- compile, que el grano sea UNA FILA POR PERSONA y que las cuatro ramas del
-- genero se ejerciten. Eso se consigue derivando del id, que ademas lo hace
-- DETERMINISTA: el mismo arquetipo da el mismo valor en toda corrida.
--
--   El id del mock es 9000000 + ARQ * 10000 + i, de modo que MOD(id, 4)
--   reparte las cuatro ramas de D-EDF-14 por igual dentro de cada arquetipo:
--   codigo 1 -> 'M', 2 -> 'F', 3 -> 'O' y 0 -> vacio. Sin esto el mock
--   ejercitaria una sola rama y el mapeo que decidio el usuario quedaria sin
--   probar.
--
-- LO QUE SI ES DATO SEMBRADO: el ciiu, que sale de bdm_stage.ciiu_persona,
-- la misma semilla que leen v_mock_ciiu_persona y
-- v_mock_actividad_economica_persona.
--
-- LAS TRES COLUMNAS BLOQUEADAS SALEN NULL IGUAL QUE EN EL REAL
-- (tipo_identificacion por el catalogo C37, pagina_web porque no existe en
-- EDF, mosaic_id por la decision legal). El mock no las inventa: si las
-- rellenara, la bateria daria por probado algo que en real sale vacio.
-- ============================================================
CREATE OR REPLACE VIEW bdm_tempo.v_mock_persona_basica AS
SELECT
  p.id_buro_persona,
  p.cod_pin_persona,
  CAST('NOMBRE'   || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(100)) AS primer_nombre,
  CAST('SEGUNDO'  || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(100)) AS segundo_nombre,
  CAST('APELLIDO' || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(100)) AS primer_apellido,
  CAST('SEGAPE'   || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(100)) AS segundo_apellido,
  CAST('NOMBRE'   || CAST(p.id_buro_persona AS VARCHAR(20))
       || ' APELLIDO' || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(200)) AS nombre_completo,
  p.cod_tipo_ident_fte,
  -- 2026-10-21: YA NO ES NULL, igual que en el real. El catalogo llego.
  -- 2026-10-23: el ancho pasa de 100 a 30, que es el que declara
  -- 37_ddl_nov_info_basica.sql. Mismo arreglo que en el real: era una
  -- incoherencia nuestra entre la vista y la tabla, no un limite del mock.
  CAST(hti.descripcion AS VARCHAR(30))                        AS tipo_identificacion,
  p.cod_pin_persona                                           AS numero_identificacion,
  -- Dos estados, para que la columna no sea constante: 00 vigente y
  -- 21 cancelada por muerte, que son los dos que D-EDF-13 da por confirmados
  -- para CC. LPAD igual que en el real.
  LPAD(CASE WHEN MOD(p.id_buro_persona, 10) = 0 THEN '21' ELSE '0' END, 2, '0') AS estado_documento,
  CAST('36-45' AS VARCHAR(20))                                AS rango_edad,
  CAST('BOGOTA' AS VARCHAR(100))                              AS lugar_expedicion,
  CAST('2010-05-20' AS DATE)                                  AS fecha_expedicion,
  -- LA MISMA CASE DEL REAL, sobre un codigo derivado del id. Se repite la
  -- expresion entera a proposito en vez de precalcular el valor: asi el
  -- diff contra el real muestra que el mapeo es identico.
  CASE WHEN MOD(p.id_buro_persona, 4) = 1 THEN CAST('M' AS VARCHAR(1))
       WHEN MOD(p.id_buro_persona, 4) = 2 THEN CAST('F' AS VARCHAR(1))
       WHEN MOD(p.id_buro_persona, 4) = 3 THEN CAST('O' AS VARCHAR(1))
       ELSE CAST('' AS VARCHAR(1))
  END                                                         AS genero,
  cp.cod_act_econo_ciiu_fte                                   AS ciiu,
  CAST(NULL AS VARCHAR(500))                                  AS actividad_economica,
  CASE WHEN p.cod_tipo_ident_fte = '2'
       THEN CAST('RAZON SOCIAL ' || CAST(p.id_buro_persona AS VARCHAR(20)) AS VARCHAR(200))
       ELSE NULL
  END                                                         AS razon_social,
  -- No existe en EDF (Confluence CCBR 251264543), igual que en el real.
  CAST(NULL AS VARCHAR(100))                                  AS pagina_web,
  -- Mosaic fuera por decision legal (D-NOV-07), igual que en el real.
  CAST(NULL AS INTEGER)                                       AS mosaic_id,
  CAST('CUNDINAMARCA' AS VARCHAR(100))                        AS departamento_expedicion,
  CASE WHEN MOD(p.id_buro_persona, 3) = 0 THEN CAST('S' AS VARCHAR(1))
       ELSE CAST('N' AS VARCHAR(1))
  END                                                         AS rut
FROM (
  -- UNA FILA POR PERSONA, Y VA CON GROUP BY -- NO CON SELECT DISTINCT.
  -- La RPU mock tiene una fila por ubicacion, asi que hay que colapsar; el
  -- primer intento fue un DISTINCT sobre las tres columnas y DEJO FAN-OUT:
  -- 10.800 filas para 10.000 personas, medido en el banco. El motivo es que
  -- en algunos arquetipos -- el 51 entre ellos -- unas filas de la RPU traen
  -- cod_tipo_ident_fte con valor y otras en NULL, de modo que el DISTINCT las
  -- ve como dos combinaciones distintas de la MISMA persona.
  --   Se agrega por id_buro_persona con MAX() en las otras dos, y MAX() y no
  --   MIN() a proposito: MAX ignora los NULL, de modo que recupera el valor
  --   cuando existe en alguna fila en vez de propagar el nulo.
  -- La llave de mat_info_basica es ID SOLA, asi que una persona con dos filas
  -- no es una diferencia de matiz: son dos filas pisandose en la tabla final.
  SELECT rpu.id_buro_persona,
         MAX(rpu.cod_pin_persona)    AS cod_pin_persona,
         MAX(rpu.cod_tipo_ident_fte) AS cod_tipo_ident_fte
  FROM bdm_tempo.v_mock_relacion_persona_ubicacion rpu
  GROUP BY rpu.id_buro_persona
) p
LEFT JOIN bdm_stage.ciiu_persona cp
  ON cp.id_buro_persona = p.id_buro_persona
-- El catalogo es COMPARTIDO con la via real: es un catalogo de negocio, no
-- una fuente de datos, y sembrarlo dos veces lo dejaria derivar.
LEFT JOIN bdm_datos.catalogo_hom_tipo_ident hti
  ON hti.valor_fuente = p.cod_tipo_ident_fte
WITH NO SCHEMA BINDING;
