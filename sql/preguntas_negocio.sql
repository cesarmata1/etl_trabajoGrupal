-- Calidad del aire en Galicia 2025 · Trabajo 2 ETL
-- Las 5 preguntas de negocio sobre la capa gold (esquema workspace.etl_trabajoGrupal).
-- Son las mismas consultas del notebook 07_preguntas_negocio, donde están los resultados y su interpretación.

USE CATALOG workspace;
USE SCHEMA etl_trabajoGrupal;

-- ======================================================================
-- 1. ¿Hay menos PM10 los días que llueve?
-- ======================================================================
WITH pm10_dia AS (
  SELECT f.sk_fecha, f.sk_provincia,
         SUM(f.valor_ugm3) AS suma_valor, SUM(f.con_dato) AS dias_con_dato
  FROM fact_medicion f
  JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
  WHERE c.contaminante = 'PM10'
  GROUP BY f.sk_fecha, f.sk_provincia
)
SELECT CASE WHEN t.dia_lluvia = 1 THEN 'Con lluvia' ELSE 'Sin lluvia' END AS tiempo,
       COUNT(*)                                          AS dias_provincia,
       ROUND(SUM(p.suma_valor) / SUM(p.dias_con_dato), 1) AS pm10_medio_ugm3
FROM pm10_dia p
JOIN fact_tiempo t ON p.sk_fecha = t.sk_fecha AND p.sk_provincia = t.sk_provincia
GROUP BY tiempo
ORDER BY tiempo;

-- ======================================================================
-- 2. ¿Se contamina menos los fines de semana y los festivos?
-- ======================================================================
SELECT c.contaminante, d.tipo_dia,
       COUNT(DISTINCT d.fecha)                            AS dias,
       ROUND(SUM(f.valor_ugm3) / SUM(f.con_dato), 1)      AS media_ugm3
FROM fact_medicion f
JOIN dim_fecha d        ON f.sk_fecha = d.sk_fecha
JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
GROUP BY c.contaminante, d.tipo_dia
ORDER BY c.contaminante, media_ugm3 DESC;

-- ======================================================================
-- 3. ¿Qué estaciones pasan más días el límite diario de la OMS?
-- ======================================================================
SELECT e.nombre AS estacion, e.municipio, c.contaminante, c.limite_oms_diario,
       SUM(f.supera_oms)                                   AS dias_por_encima,
       SUM(f.con_dato)                                     AS dias_medidos,
       ROUND(100 * SUM(f.supera_oms) / SUM(f.con_dato), 1) AS pct_dias
FROM fact_medicion f
JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
JOIN dim_estacion e     ON f.codigo_estacion = e.codigo_estacion AND e.es_actual
GROUP BY e.nombre, e.municipio, c.contaminante, c.limite_oms_diario
HAVING SUM(f.supera_oms) > 0
ORDER BY dias_por_encima DESC
LIMIT 15;

-- ======================================================================
-- 4. En Vigo, ¿contaminan más las estaciones de tráfico o las industriales? (usa la SCD2)
-- ======================================================================
SELECT 'En la fecha de la medición' AS criterio, c.contaminante, e.tipo_estacion,
       COUNT(DISTINCT e.codigo_estacion)                AS estaciones,
       SUM(f.con_dato)                                  AS dias_medidos,
       ROUND(SUM(f.valor_ugm3) / SUM(f.con_dato), 1)    AS media_ugm3
FROM fact_medicion f
JOIN dim_estacion e     ON f.sk_estacion = e.sk_estacion
JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
WHERE e.municipio = 'Vigo'
GROUP BY c.contaminante, e.tipo_estacion
UNION ALL
SELECT 'Tipo actual' AS criterio, c.contaminante, a.tipo_estacion,
       COUNT(DISTINCT a.codigo_estacion), SUM(f.con_dato),
       ROUND(SUM(f.valor_ugm3) / SUM(f.con_dato), 1)
FROM fact_medicion f
JOIN dim_estacion a     ON f.codigo_estacion = a.codigo_estacion AND a.es_actual
JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
WHERE a.municipio = 'Vigo'
GROUP BY c.contaminante, a.tipo_estacion
ORDER BY contaminante, criterio, tipo_estacion;

-- ======================================================================
-- 5. ¿Cómo cambia la PM2.5 con la media de los últimos 7 días? (función de ventana)
-- ======================================================================
WITH diario AS (
  SELECT d.fecha, SUM(f.valor_ugm3) / SUM(f.con_dato) AS pm25_dia
  FROM fact_medicion f
  JOIN dim_fecha d        ON f.sk_fecha = d.sk_fecha
  JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
  WHERE c.contaminante = 'PM2.5'
  GROUP BY d.fecha
)
SELECT fecha, ROUND(pm25_dia, 1) AS pm25_dia,
       ROUND(AVG(pm25_dia) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS media_7_dias
FROM diario
ORDER BY fecha;

-- ======================================================================
-- 5b. Resumen mensual de la media de 7 días
-- ======================================================================
WITH diario AS (
  SELECT d.fecha, d.mes, SUM(f.valor_ugm3) / SUM(f.con_dato) AS pm25_dia
  FROM fact_medicion f
  JOIN dim_fecha d        ON f.sk_fecha = d.sk_fecha
  JOIN dim_contaminante c ON f.sk_contaminante = c.sk_contaminante
  WHERE c.contaminante = 'PM2.5'
  GROUP BY d.fecha, d.mes
), movil AS (
  SELECT fecha, mes, AVG(pm25_dia) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS media_7_dias
  FROM diario
)
SELECT mes, ROUND(MIN(media_7_dias), 1) AS minimo_7_dias, ROUND(MAX(media_7_dias), 1) AS maximo_7_dias
FROM movil
GROUP BY mes
ORDER BY mes;
