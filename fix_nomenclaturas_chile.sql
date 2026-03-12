-- =====================================================================
-- FIX: Corrección de nomenclaturas erróneas en campañas clonadas (CHILE)
-- =====================================================================
-- Contexto: Campañas Media On clonadas sin cache heredaron un cache
-- nuevo con mes incorrecto. Se corrigen:
--   1. strategy_nomenclature_cache (JSONB) en campaign_groups
--   2. nomenclature (TEXT) en service_strategies
-- =====================================================================

BEGIN;

-- =====================================================================
-- PASO 0: Diagnóstico previo - Verificar estado actual
-- =====================================================================
-- Ejecutar esto ANTES de las correcciones para validar que los datos
-- erróneos existen tal como se espera.

-- 0a. Verificar que los custom_ids existen
SELECT custom_id, id, nomenclature
FROM campaign_groups
WHERE custom_id IN (
  'FM000270','FM000271','FM000285','FM000292','FM000302','FM000326',
  'FM000332','FM000339','FM000340','FM000343','FM000358','FM000362',
  'FM000372','FM000373','FM000379','FM000383','FM000385','FM000386',
  'FM000398','FM000410','FM000411','FM000414','FM000418','FM000423',
  'FM000439','FM000443','FM000446','FM000467','FM000478','FM000491',
  'FM000501','FM000502','FM000505','FM000510','FM000516','FM000521',
  'FM000545'
)
AND deleted_at IS NULL
ORDER BY custom_id;

-- 0b. Verificar valores erróneos en el cache (muestra)
SELECT cg.custom_id, kv.key, kv.value
FROM campaign_groups cg,
     jsonb_each_text(cg.strategy_nomenclature_cache) kv
WHERE cg.custom_id IN ('FM000270','FM000285','FM000332','FM000505')
AND cg.deleted_at IS NULL
ORDER BY cg.custom_id;

-- 0c. Verificar nomenclaturas erróneas en service_strategies
SELECT cg.custom_id, ss.id AS strategy_id, ss.nomenclature
FROM service_strategies ss
JOIN services s ON ss.service_id = s.id
JOIN campaign_groups cg ON s.campaign_group_id = cg.id
WHERE cg.custom_id IN (
  'FM000270','FM000271','FM000285','FM000292','FM000302','FM000326',
  'FM000332','FM000339','FM000340','FM000343','FM000358','FM000362',
  'FM000372','FM000373','FM000379','FM000383','FM000385','FM000386',
  'FM000398','FM000410','FM000411','FM000414','FM000418','FM000423',
  'FM000439','FM000443','FM000446','FM000467','FM000478','FM000491',
  'FM000501','FM000502','FM000505','FM000510','FM000516','FM000521',
  'FM000545'
)
AND cg.deleted_at IS NULL
ORDER BY cg.custom_id, ss.nomenclature;


-- =====================================================================
-- PASO 1: Actualizar strategy_nomenclature_cache en campaign_groups
-- =====================================================================
-- Se usa replace() sobre la representación texto del JSONB para
-- reemplazar los valores erróneos por los correctos.
-- Para campañas con múltiples correcciones, se encadenan los replace().

-- FM000270 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0805-FM000270-LA_ROCHE_POSAY-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0805-FM000270-LA_ROCHE_POSAY-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000270' AND deleted_at IS NULL;

-- FM000271 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1600-FM000271-VICHY-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1600-FM000271-VICHY-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000271' AND deleted_at IS NULL;

-- FM000285 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FCCL-LAB-AO-J1109-FM000285-FDV-2026_03-FB-Facebook-Trafico-Mix',
  'FCCL-LAB-AO-J1109-FM000285-FDV-2026_02-FB-Facebook-Trafico-Mix'
),
  'FCCL-LAB-AO-J1109-FM000285-FDV-2026_03-GG-Pmax-Conversion-Smart',
  'FCCL-LAB-AO-J1109-FM000285-FDV-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000285' AND deleted_at IS NULL;

-- FM000292 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0802-FM000292-CHANEL-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0802-FM000292-CHANEL-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000292' AND deleted_at IS NULL;

-- FM000302 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1102-FM000302-BOSE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1102-FM000302-BOSE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000302' AND deleted_at IS NULL;

-- FM000326 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000326' AND deleted_at IS NULL;

-- FM000332 (2 correcciones - cambia departamento G1900->G1909 y mes 02->01)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000332-HUAWEI-2026_02-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-G1909-FM000332-HUAWEI-2026_01-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-G1900-FM000332-HUAWEI-2026_02-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1909-FM000332-HUAWEI-2026_01-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000332' AND deleted_at IS NULL;

-- FM000339 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0800-FM000339-JEAN_PAUL_GAULT-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0800-FM000339-JEAN_PAUL_GAULT-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000339' AND deleted_at IS NULL;

-- FM000340 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0802-FM000340-CAROLINA_HERRER-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0802-FM000340-CAROLINA_HERRER-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000340' AND deleted_at IS NULL;

-- FM000343 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1600-FM000343-RABANNE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1600-FM000343-RABANNE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000343' AND deleted_at IS NULL;

-- FM000358 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_03-FB-Facebook-Alcance-Intereses',
  'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_02-FB-Facebook-Alcance-Intereses'
),
  'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000358' AND deleted_at IS NULL;

-- FM000362 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1102-FM000362-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1102-FM000362-SAMSUNG-2026_01-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000362' AND deleted_at IS NULL;

-- FM000372 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000372' AND deleted_at IS NULL;

-- FM000373 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000373' AND deleted_at IS NULL;

-- FM000379 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0802-FM000379-ANTONIO_BANDERA-2026_03-GG-Shopping-Trafico-Generico',
  'FACL-LAB-AO-J0802-FM000379-ANTONIO_BANDERA-2026_02-GG-Shopping-Trafico-Generico'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000379' AND deleted_at IS NULL;

-- FM000383 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000383' AND deleted_at IS NULL;

-- FM000385 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1600-FM000385-GARNIER-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1600-FM000385-GARNIER-2026_01-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000385' AND deleted_at IS NULL;

-- FM000386 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1600-FM000386-GARNIER-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1600-FM000386-GARNIER-2026_01-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000386' AND deleted_at IS NULL;

-- FM000398 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1106-FM000398-MIDEA-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1106-FM000398-MIDEA-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000398' AND deleted_at IS NULL;

-- FM000410 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1600-FM000410-ISDIN-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1600-FM000410-ISDIN-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000410' AND deleted_at IS NULL;

-- FM000411 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000411-NINTENDO-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000411-NINTENDO-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000411' AND deleted_at IS NULL;

-- FM000414 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0301-FM000414-ADIDAS_ORIGINAL-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0301-FM000414-ADIDAS_ORIGINAL-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000414' AND deleted_at IS NULL;

-- FM000418 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_03-FB-Facebook-Trafico-Mix',
  'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_02-FB-Facebook-Trafico-Mix'
),
  'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_03-GG-Pmax-Conversion-Smart',
  'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000418' AND deleted_at IS NULL;

-- FM000423 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FCCL-LAB-AO-G2003-FM000423-STANLEY-2026_03-GG-Shopping-Trafico-Generico',
  'FCCL-LAB-AO-G2003-FM000423-STANLEY-2026_02-GG-Shopping-Trafico-Generico'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000423' AND deleted_at IS NULL;

-- FM000439 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000439-HP-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000439-HP-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000439' AND deleted_at IS NULL;

-- FM000443 (2 correcciones - cambia departamento J1106->J1100)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1106-FM000443-HISENSE-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-J1100-FM000443-HISENSE-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-J1106-FM000443-HISENSE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1100-FM000443-HISENSE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000443' AND deleted_at IS NULL;

-- FM000446 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000446-TCL-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000446-TCL-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000446' AND deleted_at IS NULL;

-- FM000467 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FCCL-LAB-AO-G0802-FM000467-ELLESSE-2026_03-FB-Facebook-Trafico-Mix',
  'FCCL-LAB-AO-G0802-FM000467-ELLESSE-2026_02-FB-Facebook-Trafico-Mix'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000467' AND deleted_at IS NULL;

-- FM000478 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FCCL-LAB-AO-J0301-FM000478-ADIDAS-2026_03-GG-Pmax-Conversion-Smart',
  'FCCL-LAB-AO-J0301-FM000478-ADIDAS-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000478' AND deleted_at IS NULL;

-- FM000491 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_03-FB-Facebook-Trafico-Mix',
  'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_02-FB-Facebook-Trafico-Mix'
),
  'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000491' AND deleted_at IS NULL;

-- FM000501 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000501-APPLE-2026_03-FB-Facebook-Alcance-Intereses',
  'FACL-LAB-AO-G1900-FM000501-APPLE-2026_02-FB-Facebook-Alcance-Intereses'
),
  'FACL-LAB-AO-G1900-FM000501-APPLE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000501-APPLE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000501' AND deleted_at IS NULL;

-- FM000502 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000502-APPLE-2026_03-FB-Facebook-Alcance-Intereses',
  'FACL-LAB-AO-G1900-FM000502-APPLE-2026_02-FB-Facebook-Alcance-Intereses'
),
  'FACL-LAB-AO-G1900-FM000502-APPLE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000502-APPLE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000502' AND deleted_at IS NULL;

-- FM000505 (2 correcciones - una cambia mes, otra cambia departamento G1400->J1109)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart'
),
  'FACL-LAB-AO-G1400-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000505' AND deleted_at IS NULL;

-- FM000510 (2 correcciones)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-G1900-FM000510-APPLE-2026_03-FB-Facebook-Alcance-Intereses',
  'FACL-LAB-AO-G1900-FM000510-APPLE-2026_02-FB-Facebook-Alcance-Intereses'
),
  'FACL-LAB-AO-G1900-FM000510-APPLE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-G1900-FM000510-APPLE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000510' AND deleted_at IS NULL;

-- FM000516 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0909-FM000516-HASBRO-2026_03-GG-Shopping-Trafico-Generico',
  'FACL-LAB-AO-J0909-FM000516-HASBRO-2026_02-GG-Shopping-Trafico-Generico'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000516' AND deleted_at IS NULL;

-- FM000521 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J0805-FM000521-CERAVE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J0805-FM000521-CERAVE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000521' AND deleted_at IS NULL;

-- FM000545 (1 corrección)
UPDATE campaign_groups
SET strategy_nomenclature_cache = replace(
  strategy_nomenclature_cache::text,
  'FACL-LAB-AO-J1100-FM000545-APPLE-2026_03-GG-Pmax-Conversion-Smart',
  'FACL-LAB-AO-J1100-FM000545-APPLE-2026_02-GG-Pmax-Conversion-Smart'
)::jsonb,
updated_at = NOW()
WHERE custom_id = 'FM000545' AND deleted_at IS NULL;


-- =====================================================================
-- PASO 2: Actualizar nomenclature en service_strategies
-- =====================================================================
-- Se actualiza la nomenclatura de cada estrategia vinculada a la
-- campaña a través de la tabla services.

UPDATE service_strategies ss
SET nomenclature = corrections.correct_nomenclature
FROM (
  VALUES
    ('FM000270', 'FACL-LAB-AO-J0805-FM000270-LA_ROCHE_POSAY-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0805-FM000270-LA_ROCHE_POSAY-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000271', 'FACL-LAB-AO-G1600-FM000271-VICHY-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1600-FM000271-VICHY-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000285', 'FCCL-LAB-AO-J1109-FM000285-FDV-2026_03-FB-Facebook-Trafico-Mix', 'FCCL-LAB-AO-J1109-FM000285-FDV-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000285', 'FCCL-LAB-AO-J1109-FM000285-FDV-2026_03-GG-Pmax-Conversion-Smart', 'FCCL-LAB-AO-J1109-FM000285-FDV-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000292', 'FACL-LAB-AO-J0802-FM000292-CHANEL-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0802-FM000292-CHANEL-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000302', 'FACL-LAB-AO-J1102-FM000302-BOSE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1102-FM000302-BOSE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000326', 'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000326', 'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1100-FM000326-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000332', 'FACL-LAB-AO-G1900-FM000332-HUAWEI-2026_02-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-G1909-FM000332-HUAWEI-2026_01-FB-Facebook-Trafico-Mix'),
    ('FM000332', 'FACL-LAB-AO-G1900-FM000332-HUAWEI-2026_02-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1909-FM000332-HUAWEI-2026_01-GG-Pmax-Conversion-Smart'),
    ('FM000339', 'FACL-LAB-AO-J0800-FM000339-JEAN_PAUL_GAULT-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0800-FM000339-JEAN_PAUL_GAULT-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000340', 'FACL-LAB-AO-J0802-FM000340-CAROLINA_HERRER-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0802-FM000340-CAROLINA_HERRER-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000343', 'FACL-LAB-AO-G1600-FM000343-RABANNE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1600-FM000343-RABANNE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000358', 'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_03-FB-Facebook-Alcance-Intereses', 'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_02-FB-Facebook-Alcance-Intereses'),
    ('FM000358', 'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1908-FM000358-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000362', 'FACL-LAB-AO-J1102-FM000362-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1102-FM000362-SAMSUNG-2026_01-GG-Pmax-Conversion-Smart'),
    ('FM000372', 'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000372', 'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1902-FM000372-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000373', 'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000373', 'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1104-FM000373-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000379', 'FACL-LAB-AO-J0802-FM000379-ANTONIO_BANDERA-2026_03-GG-Shopping-Trafico-Generico', 'FACL-LAB-AO-J0802-FM000379-ANTONIO_BANDERA-2026_02-GG-Shopping-Trafico-Generico'),
    ('FM000383', 'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000383', 'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1104-FM000383-SAMSUNG-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000385', 'FACL-LAB-AO-G1600-FM000385-GARNIER-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1600-FM000385-GARNIER-2026_01-GG-Pmax-Conversion-Smart'),
    ('FM000386', 'FACL-LAB-AO-G1600-FM000386-GARNIER-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1600-FM000386-GARNIER-2026_01-GG-Pmax-Conversion-Smart'),
    ('FM000398', 'FACL-LAB-AO-J1106-FM000398-MIDEA-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1106-FM000398-MIDEA-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000410', 'FACL-LAB-AO-G1600-FM000410-ISDIN-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1600-FM000410-ISDIN-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000411', 'FACL-LAB-AO-G1900-FM000411-NINTENDO-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000411-NINTENDO-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000414', 'FACL-LAB-AO-J0301-FM000414-ADIDAS_ORIGINAL-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0301-FM000414-ADIDAS_ORIGINAL-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000418', 'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_03-FB-Facebook-Trafico-Mix', 'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000418', 'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_03-GG-Pmax-Conversion-Smart', 'FCCL-LAB-AO-G1403-FM000418-KITCHEN_IT-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000423', 'FCCL-LAB-AO-G2003-FM000423-STANLEY-2026_03-GG-Shopping-Trafico-Generico', 'FCCL-LAB-AO-G2003-FM000423-STANLEY-2026_02-GG-Shopping-Trafico-Generico'),
    ('FM000439', 'FACL-LAB-AO-G1900-FM000439-HP-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000439-HP-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000443', 'FACL-LAB-AO-J1106-FM000443-HISENSE-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-J1100-FM000443-HISENSE-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000443', 'FACL-LAB-AO-J1106-FM000443-HISENSE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1100-FM000443-HISENSE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000446', 'FACL-LAB-AO-G1900-FM000446-TCL-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000446-TCL-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000467', 'FCCL-LAB-AO-G0802-FM000467-ELLESSE-2026_03-FB-Facebook-Trafico-Mix', 'FCCL-LAB-AO-G0802-FM000467-ELLESSE-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000478', 'FCCL-LAB-AO-J0301-FM000478-ADIDAS-2026_03-GG-Pmax-Conversion-Smart', 'FCCL-LAB-AO-J0301-FM000478-ADIDAS-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000491', 'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_03-FB-Facebook-Trafico-Mix', 'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_02-FB-Facebook-Trafico-Mix'),
    ('FM000491', 'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000491-HISENSE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000501', 'FACL-LAB-AO-G1900-FM000501-APPLE-2026_03-FB-Facebook-Alcance-Intereses', 'FACL-LAB-AO-G1900-FM000501-APPLE-2026_02-FB-Facebook-Alcance-Intereses'),
    ('FM000501', 'FACL-LAB-AO-G1900-FM000501-APPLE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000501-APPLE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000502', 'FACL-LAB-AO-G1900-FM000502-APPLE-2026_03-FB-Facebook-Alcance-Intereses', 'FACL-LAB-AO-G1900-FM000502-APPLE-2026_02-FB-Facebook-Alcance-Intereses'),
    ('FM000502', 'FACL-LAB-AO-G1900-FM000502-APPLE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000502-APPLE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000505', 'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000505', 'FACL-LAB-AO-G1400-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1109-FM000505-BROTHER-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000510', 'FACL-LAB-AO-G1900-FM000510-APPLE-2026_03-FB-Facebook-Alcance-Intereses', 'FACL-LAB-AO-G1900-FM000510-APPLE-2026_02-FB-Facebook-Alcance-Intereses'),
    ('FM000510', 'FACL-LAB-AO-G1900-FM000510-APPLE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-G1900-FM000510-APPLE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000516', 'FACL-LAB-AO-J0909-FM000516-HASBRO-2026_03-GG-Shopping-Trafico-Generico', 'FACL-LAB-AO-J0909-FM000516-HASBRO-2026_02-GG-Shopping-Trafico-Generico'),
    ('FM000521', 'FACL-LAB-AO-J0805-FM000521-CERAVE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J0805-FM000521-CERAVE-2026_02-GG-Pmax-Conversion-Smart'),
    ('FM000545', 'FACL-LAB-AO-J1100-FM000545-APPLE-2026_03-GG-Pmax-Conversion-Smart', 'FACL-LAB-AO-J1100-FM000545-APPLE-2026_02-GG-Pmax-Conversion-Smart')
) AS corrections(custom_id, wrong_nomenclature, correct_nomenclature)
JOIN campaign_groups cg ON cg.custom_id = corrections.custom_id AND cg.deleted_at IS NULL
JOIN services s ON s.campaign_group_id = cg.id
WHERE ss.service_id = s.id
AND ss.nomenclature = corrections.wrong_nomenclature;


-- =====================================================================
-- PASO 3: Verificación post-corrección
-- =====================================================================

-- 3a. Verificar que NO quedan valores erróneos en los caches
SELECT cg.custom_id, kv.key, kv.value
FROM campaign_groups cg,
     jsonb_each_text(cg.strategy_nomenclature_cache) kv
WHERE cg.custom_id IN (
  'FM000270','FM000271','FM000285','FM000292','FM000302','FM000326',
  'FM000332','FM000339','FM000340','FM000343','FM000358','FM000362',
  'FM000372','FM000373','FM000379','FM000383','FM000385','FM000386',
  'FM000398','FM000410','FM000411','FM000414','FM000418','FM000423',
  'FM000439','FM000443','FM000446','FM000467','FM000478','FM000491',
  'FM000501','FM000502','FM000505','FM000510','FM000516','FM000521',
  'FM000545'
)
AND cg.deleted_at IS NULL
ORDER BY cg.custom_id;

-- 3b. Verificar que las estrategias tienen los valores correctos
SELECT cg.custom_id, ss.nomenclature
FROM service_strategies ss
JOIN services s ON ss.service_id = s.id
JOIN campaign_groups cg ON s.campaign_group_id = cg.id
WHERE cg.custom_id IN (
  'FM000270','FM000271','FM000285','FM000292','FM000302','FM000326',
  'FM000332','FM000339','FM000340','FM000343','FM000358','FM000362',
  'FM000372','FM000373','FM000379','FM000383','FM000385','FM000386',
  'FM000398','FM000410','FM000411','FM000414','FM000418','FM000423',
  'FM000439','FM000443','FM000446','FM000467','FM000478','FM000491',
  'FM000501','FM000502','FM000505','FM000510','FM000516','FM000521',
  'FM000545'
)
AND cg.deleted_at IS NULL
ORDER BY cg.custom_id, ss.nomenclature;

-- 3c. Conteo de filas afectadas esperado:
--     campaign_groups: 37 campañas actualizadas
--     service_strategies: 51 estrategias actualizadas

-- =====================================================================
-- Si todo se ve correcto, ejecutar COMMIT. Si no, ejecutar ROLLBACK.
-- =====================================================================
-- COMMIT;
-- ROLLBACK;
