# etl_trabajoGrupal
Trabajo grupal de cesar mata y angel piedrola

## De qué va
Vamos a estudiar la contaminación del aire en Galicia en 2025, en concreto las partículas PM10 y PM2.5. La juntamos con el tiempo de cada día y con los festivos para ver si tienen relación.

En el Trabajo 1 hicimos las capas bronze y silver. En el Trabajo 2 hemos hecho la capa gold, un modelo en estrella, y un Job que ejecuta todo el proceso. Antes corregimos en bronze y silver lo que nos faltó en el Trabajo 1: formato y tipo de dato de cada fuente, carga incremental, particionado, transformaciones explicadas y gobierno del dato.

Preguntas que respondemos con SQL en el notebook 07 y en sql/preguntas_negocio.sql:

1. ¿Hay menos PM10 los días con 1 mm de lluvia o más que los días secos?
2. ¿Se contamina menos los fines de semana y los festivos que los días laborables?
3. ¿Qué estaciones pasan más días el límite diario de la OMS (45 µg/m³ en PM10 y 15 µg/m³ en PM2.5) y cuántos?
4. En Vigo, ¿contaminan más las estaciones de tráfico o las industriales, contando el tipo que tenía cada estación el día de la medición?
5. ¿Cómo cambia la PM2.5 a lo largo del año con la media de los últimos 7 días, y cuándo fueron los peores episodios?

Las respuestas también están en un dashboard de Databricks SQL, con un gráfico por pregunta (capturas en docs/capturas/dashboard_1.png, dashboard_2.png y dashboard_3.png).

## Fuentes

- Calidad del aire (MITECO): un ZIP con los datos diarios de 2025. Usamos los CSV de PM10 y PM2.5 y nos quedamos con las estaciones de Galicia. Datos estructurados.
  https://www.miteco.gob.es/content/dam/miteco/es/calidad-y-evaluacion-ambiental/sgalsi/atm%c3%b3sfera-y-calidad-del-aire/evaluaci%c3%b3n-2025/DD_2025.zip
- Estaciones (MITECO): un Excel con los datos de cada estación de medición y la lista de contaminantes. Datos estructurados.
  https://www.miteco.gob.es/content/dam/miteco/es/calidad-y-evaluacion-ambiental/sgalsi/atm%c3%b3sfera-y-calidad-del-aire/evaluaci%c3%b3n-2025/Metainformaci%c3%b3n_2025.xlsx
- Tiempo (API de Open-Meteo): temperatura máxima, mínima y lluvia de cada día, para una ciudad de cada provincia. JSON, datos semiestructurados.
  https://open-meteo.com/en/docs/historical-weather-api
- Festivos (API de Nager.Date): los festivos de España en 2025, de los que nos quedamos con los nacionales y los de Galicia. JSON, datos semiestructurados.
  https://date.nager.at/api/v3/PublicHolidays/2025/ES
- Cambios de estaciones: muestras/estaciones_cambios_2025.csv. Lo hemos hecho nosotros para tener cambios en la dimensión histórica de estaciones (SCD2), porque en los datos de 2025 no cambia ninguna. Los cambios son simulados: Lope de Vega (Vigo) pasa de tráfico a fondo el 1 de julio, Corlab 1 (A Coruña) se mueve unos 100 metros el 1 de octubre, se corrige la tilde del nombre de Estación 1 (Este) y Arenal viene sin cambios.

Ninguna API necesita clave.

## Licencias

- Los datos del MITECO se pueden reutilizar citando la fuente, según su aviso legal: https://www.miteco.gob.es/es/atencion-al-ciudadano/aviso-legal.html
- Los datos de Open-Meteo tienen licencia CC BY 4.0: https://open-meteo.com/en/license
- Nager.Date es una API pública y gratis: https://date.nager.at
- Los límites diarios de PM10 y PM2.5 son los de las guías de calidad del aire de la OMS de 2021.

## Cómo ejecutarlo

Con el Job (lo normal):

1. En Databricks, crear una carpeta de Git con este repositorio (Workspace, Create, Git folder).
2. En Jobs & Pipelines, crear el Job calidad_aire_galicia con las tareas de jobs/job_calidad_aire.yml (la definición exportada del Job).
3. Run now. La primera vez con modo = full.

A mano: abrir los notebooks, conectarlos a Serverless y ejecutarlos en orden con Run all: 01, 03, 04, 05, 06 y 07. El 02 es el perfilado y no hace falta para el resto. Todos cargan el 00_config con %run.

Si alguna web no funciona, el 01 lo intenta 3 veces y, si sigue fallando, usa el fichero que ya haya en el volumen o, si no hay, la copia de la carpeta muestras.

Se puede ejecutar las veces que haga falta sin duplicar filas: bronze y silver se reemplazan y gold se carga con MERGE. Las que van acumulando son calidad_metricas y calidad_gold, que guardan los resultados de cada ejecución con su fecha.

El Excel de estaciones no lo lee Spark, así que el 01 instala openpyxl al principio (%pip install openpyxl) y lo lee con pandas, con todo como texto para no perder los ceros de los códigos.

## Parámetros

Son widgets del notebook 00_config, así que se cambian desde el Job sin tocar el código:

- catalog = "workspace" y schema = "etl_trabajoGrupal": dónde se crean las tablas.
- fecha_proceso = "2025-12-31": el último día que se carga. Su mes es el lote incremental.
- modo = "full" o "incremental". full vuelve a cargar todo; incremental solo trae el mes de fecha_proceso (el aire con replaceWhere y el tiempo con una marca de agua desde el último día cargado) y lo añade a gold con MERGE.

En el 01 también está CIUDADES: diccionario con el código de cada provincia y su ciudad (A Coruña, Lugo, Ourense y Vigo) con la latitud y la longitud, que son las que usa la API de Open-Meteo para darnos el tiempo.

## Tablas que se crean

- Bronze: bronze_aire, bronze_estaciones, bronze_magnitudes, bronze_estaciones_cambios, bronze_meteo y bronze_festivos.
- Silver: silver_aire, silver_estaciones, silver_estaciones_cambios, silver_contaminantes, silver_meteo y silver_festivos.
- Cuarentena: silver_aire_cuarentena.
- Gold, dimensiones: dim_fecha, dim_estacion (SCD2), dim_contaminante y dim_provincia.
- Gold, hechos: fact_medicion (una fila por estación, contaminante y día) y fact_tiempo (una fila por provincia y día).
- Gold, consumo: gold_media_mensual.
- Calidad: calidad_metricas (silver) y calidad_gold (gold).

## Estructura

```
etl_trabajoGrupal/
├── README.md
├── .gitignore
├── .databricks/
│   └── commit_outputs                     para guardar las salidas de los notebooks
├── notebooks/
│   ├── 00_config.ipynb                    configuración y parámetros
│   ├── 01_extraccion_bronze.ipynb         descarga de las fuentes y tablas bronze
│   ├── 02_Perfilado.ipynb                 perfilado de las tablas bronze
│   ├── 03_transformacion_silver.ipynb     limpieza, cuarentena y tablas silver
│   ├── 04_metricas_calidad.ipynb          métricas de calidad antes y después
│   ├── 05_gold.ipynb                      capa gold: dimensiones (SCD2 de estaciones), hechos con MERGE y agregado
│   ├── 06_calidad_gold.ipynb              comprobaciones de gold, para el Job si algo falla
│   └── 07_preguntas_negocio.ipynb         las 5 preguntas con SQL
├── sql/
│   └── preguntas_negocio.sql              las consultas de las 5 preguntas
├── jobs/
│   └── job_calidad_aire.yml               la definición del Job exportada desde Databricks (View as code)
├── docs/
│   ├── t1_memoria.pdf                     memoria del Trabajo 1
│   ├── t2_memoria.pdf                     memoria del Trabajo 2
│   ├── arquitectura.png                   diagrama de la arquitectura
│   ├── modelo_estrella.png                esquema en estrella y matriz bus
│   └── capturas/                          grafo del Job, ejecución correcta, DESCRIBE HISTORY y dashboard
├── muestras/                              copia de los ficheros por si falla la descarga y cambios de estaciones
└── prueba_inicial_IA/
    └── pruebaFuenteIA.ipynb               primera prueba de las fuentes
```
