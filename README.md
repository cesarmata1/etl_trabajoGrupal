# etl_trabajoGrupal
Trabajo grupal de cesar mata y angel piedrola

## De qué va
Vamos a estudiar la contaminación del aire en Galicia en 2025, en concreto las partículas PM10 y PM2.5. La juntamos con el tiempo de cada día y con los festivos para ver si tienen relación.

Preguntas que queremos responder (las responderemos con SQL en el Trabajo 2):

1. ¿Cuando llueve hay menos partículas PM10 en el aire que cuando no llueve?
2. ¿Los festivos y los fines de semana se contamina menos que entre semana?
3. ¿Qué estaciones gallegas pasan de los límites diarios de la OMS (45 µg/m³ en PM10 y 15 µg/m³ en PM2.5) y cuántos días al año?
4. En Vigo, ¿hay más contaminación en las estaciones que están junto a la industria o en las que están junto a calles con mucho tráfico?
5. ¿Cómo cambia la PM2.5 a lo largo del año si miramos la media de cada 7 días?

## Fuentes

- Calidad del aire (MITECO): un ZIP con los datos diarios de 2025. Usamos los CSV de PM10 y PM2.5 y nos quedamos con las estaciones de Galicia.
  https://www.miteco.gob.es/content/dam/miteco/es/calidad-y-evaluacion-ambiental/sgalsi/atm%c3%b3sfera-y-calidad-del-aire/evaluaci%c3%b3n-2025/DD_2025.zip
- Estaciones (MITECO): un Excel con los datos de cada estación de medición.
  https://www.miteco.gob.es/content/dam/miteco/es/calidad-y-evaluacion-ambiental/sgalsi/atm%c3%b3sfera-y-calidad-del-aire/evaluaci%c3%b3n-2025/Metainformaci%c3%b3n_2025.xlsx
- Tiempo (API de Open-Meteo): temperatura máxima, mínima y lluvia de cada día, para una ciudad de cada provincia.
  https://open-meteo.com/en/docs/historical-weather-api
- Festivos (API de Nager.Date): los festivos de España en 2025, de los que nos quedamos con los nacionales y los de Galicia.
  https://date.nager.at/api/v3/PublicHolidays/2025/ES

Ninguna API necesita clave.

## Licencias

- Los datos del MITECO se pueden reutilizar citando la fuente, según su aviso legal: https://www.miteco.gob.es/es/atencion-al-ciudadano/aviso-legal.html
- Los datos de Open-Meteo tienen licencia CC BY 4.0: https://open-meteo.com/en/license
- Nager.Date es una API pública y gratis: https://date.nager.at

## Cómo ejecutarlo

1. En Databricks, crear una carpeta de Git con este repositorio (Workspace, Create, Git folder).
2. Abrir los notebooks de la carpeta notebooks y conectarlos a Serverless.
3. Ejecutarlos en orden con Run all: 00, 01, 02, 03 y 04.

Si alguna web no funciona, el 01 lo intenta 3 veces y, si sigue fallando, usa el fichero que ya haya en RAW o, si no hay, la copia de la carpeta muestras.

Si se ejecuta otra vez, las tablas se sobrescriben y no se duplican filas. La única que va acumulando es calidad_metricas, que guarda las métricas de cada ejecución con su fecha.

El Excel de estaciones no lo lee Spark, así que el 01 instala openpyxl al principio (%pip install openpyxl) y lo lee con pandas, con todo como texto para no perder los ceros de los códigos.

## Parámetros

Están en el notebook 00_config:

- CATALOG = "workspace"
- SCHEMA = "etl_trabajoGrupal"
- RAW = "/Volumes/workspace/etl_trabajoGrupal/raw": el volumen donde se guardan los ficheros descargados.

Y en el 01_extraccion_bronze:

- DESCARGAR = True. Si se pone a False no descarga nada y usa los ficheros que ya hay en RAW o, si no están, los de muestras.
- CIUDADES: diccionario con el código de cada provincia y su ciudad (A Coruña, Lugo, Ourense y Vigo) con la latitud y la longitud, que son las que usa la API de Open-Meteo para darnos el tiempo.

## Tablas que se crean

- Bronze: bronze_aire, bronze_estaciones, bronze_magnitudes, bronze_meteo y bronze_festivos.
- Silver: silver_aire, silver_estaciones, silver_meteo y silver_festivos.
- Cuarentena: silver_aire_cuarentena.
- Métricas: calidad_metricas.

## Estructura

```
etl_trabajoGrupal/
├── README.md
├── .gitignore
├── .databricks/
│   └── commit_outputs                   para guardar las salidas de los notebooks
├── notebooks/
│   ├── 00_config.ipynb                  configuración
│   ├── 01_extraccion_bronze.ipynb       descarga de las fuentes y tablas bronze
│   ├── 02_Perfilado.ipynb               perfilado de las tablas bronze
│   ├── 03_Transformación_Silver.ipynb   limpieza, cuarentena y tablas silver
│   └── 04_metricas_calidad.ipynb        métricas de calidad antes y después
├── docs/
│   └── t1_memoria.pdf                   memoria del trabajo
├── muestras/                            copia de los ficheros por si falla la descarga
└── prueba_inicial_IA/
    └── pruebaFuenteIA.ipynb             primera prueba de las fuentes
```
