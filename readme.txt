# TP2 — Cuenta de Ahorros con Subcuenta Objetivo

Proyecto de Cuenta de Ahorros personal y subcuenta objetivo para Base de Datos 1 (TEC, prof. fquiros). Este readme resume el estado del repositorio; los requisitos y el alcance oficial son los del PDF del proyecto.

**Entrega indicada en el PDF:** 12 de octubre de 2026
**Equipo:** Kevin Barrantes, Daniel Solano

## ¿Qué hay en cada carpeta?

```
tp2-cuenta-ahorros/
├── backend/          -> Capa lógica (Python + FastAPI)
├── frontend/         -> Sitio web del cliente (React)
├── sql/              -> Scripts de la base de datos
├── Archivos_XML/     -> Datos de prueba recibidos (catálogos y entidades)
├── docs/             -> Bitácora y análisis de resultados (por crear)
├── .gitignore
└── README.md         -> este archivo
```

### `backend/`

Código en Python (FastAPI) que recibe las peticiones del sitio y las traduce en llamadas a procedimientos almacenados. **Nada de SQL escrito a mano acá** — todo el código referido a base de datos debe ser un SP, según la regla del curso.

- `app/main.py` → arranca la aplicación y configura CORS.
- `app/db/` → lógica de conexión (`pyodbc.connect(...)`), leída desde variables de entorno.
- `app/routers/` → rutas separadas por entidad (ej. `beneficiarios.py`, `estados_cuenta.py`, `auth.py`).
- `.env.example` → plantilla de las variables de conexión. Cada quien copia esto a un `.env` real con sus propias credenciales — el `.env` real **nunca se sube a GitHub** (ya está en `.gitignore`).
- `requirements.txt` → dependencias (`pip freeze > requirements.txt`).

### `frontend/`

Sitio del cliente en React: login, edición de beneficiarios y consulta de estados de cuenta.

- `src/pages/` → las pantallas: `Login`, `Beneficiarios`, `EstadosCuenta`.
- `src/components/` → piezas reutilizables (tabla de estados de cuenta, formulario de beneficiario, alerta de porcentaje).

### `sql/`

Scripts existentes en la carpeta `sql/` (los nombres indicados aquí son los nombres actuales):

- `01Catalogos.sql` — catálogos y configuración de tipos de cuenta.
- `02persona cuenta.sql` — Persona y Cuenta.
- `03_beneficiario.sql` — Beneficiario con baja lógica.
- `04_estado_cuenta.sql` — encabezados de EstadoCuenta.
- `05_usuario_seguridad.sql` — Usuario, UsuarioPuedeVer y BitacoraEvento.
- `06sp_consultar_estados_cuenta.sql` — SP de consulta de los últimos ocho estados.
- `07_sp_guardar_beneficiarios.sql` — guardado transaccional de la lista activa de beneficiarios.
- `08_migracion_para_tp2.sql` — migraciones para una base que ya tenga tablas creadas.

### `docs/`

Documentación que pide la tarea, no código.

- `bitacora/` → un `link.md` con la URL del blog en Blogger.
- `analisis-resultados/` → el documento formal (portada, índice, diagramas de ambiente/arquitectura, tabla de cumplimiento, métricas), igual que en la primera tarea.

## Reglas de llaves (importante para la carga de datos)

- **Catálogos:** la PK **no** es `identity` — se inserta tal cual viene en el XML que da el profe.
- **No-catálogos** (Persona, Cuenta, Beneficiario, EstadoCuenta, Usuario): la PK **sí** es `identity`.
- El mapeo entre tablas al cargar el XML se hace con **llaves alternas**: `Cuenta.NumeroCuenta` y `Persona.ValorDocumentoIdentidad`.

## Reglas y alcance según el PDF

- Una cuenta tiene un único dueño y puede tener hasta tres beneficiarios activos; el total de porcentajes debe ser 100.
- El portal debe permitir agregar, actualizar y eliminar beneficiarios. La baja es lógica mediante `Activo` y `FechaDesactivacion`.
- Los campos editables incluyen nombre (hasta 64), parentesco, porcentaje (entero hasta 100), fecha de nacimiento, tipo y valor del documento (hasta 32), email y dos teléfonos.
- Si la suma de porcentajes no es 100, la página debe mostrar el texto de alerta especificado en el PDF y cancelar la edición.
- La bitácora debe registrar login exitoso, logout, operaciones de alta/baja/cambio de beneficiarios con JSON antes/después, y consultas de estados de cuenta.
- La consulta muestra los últimos ocho estados por fecha de emisión descendente, con saldo inicial/final/mínimo, intereses acumulados, retiros, depósitos, transferencias SINPE entrantes/salientes y otros campos disponibles.
- Para esta entrega no se procesan movimientos ni se editan cuentas objetivo. El resto de movimientos y la subcuenta objetivo pertenecen al alcance general del proyecto y etapas posteriores.

## Cómo levantar el proyecto

1. Cada quien copia `backend/.env.example` a `backend/.env` con sus propias credenciales de Azure SQL.
2. Backend: crear entorno virtual, `pip install -r requirements.txt`, `uvicorn app.main:app --reload`.
3. Frontend: `npm install`, `npm run dev`.
4. Ambos apuntan a la misma base compartida en Azure — no hace falta desplegar nada en la nube para desarrollar.

**Nota sobre Azure SQL:** la base tiene auto-pause (free tier). La primera conexión después de un rato sin uso puede tardar o dar timeout — reintentar a los pocos segundos resuelve.

## Estado actual

- [x] Tablas creadas (12 tablas, scripts `sql/01` a `05`)
- [x] XML de catálogos y no catálogos recibido y analizado
- [x] SPs de autenticación, beneficiarios, consulta de estados y carga XML
- [x] Parte 1: login y logout (backend + frontend, registrados en bitácora)
- [ ] Parte 2: consulta de los últimos 8 estados de cuenta
- [ ] Parte 3: listado de beneficiarios y alerta de porcentajes
- [ ] Parte 4: agregar, editar y eliminar beneficiarios
- [ ] Parte 5: pulido final, manejo de errores y documentación

### Procedimientos almacenados disponibles

- `sql/06sp_consultar_estados_cuenta.sql`: consulta los últimos ocho estados
  para un usuario autorizado (o administrador), devuelve los campos del listado
  y registra la consulta en `BitacoraEvento`. Acepta IP opcional.
- `sql/07_sp_guardar_beneficiarios.sql`: guarda la lista activa completa de una
  cuenta mediante el parámetro XML `@inBeneficiariosXml`. Valida acceso, máximo
  tres filas, campos, porcentajes y catálogos; actualiza personas, desactiva
  lógicamente las filas omitidas y registra JSON anterior/posterior en la
  bitácora. Envía la lista completa en una llamada y los porcentajes deben sumar
  100. El XML es la entrada del SP; el JSON se usa únicamente para la auditoría.
- `sql/08_migracion_para_tp2.sql`: agrega las columnas requeridas a una base
  existente o nueva con `ALTER TABLE`, respetando los scripts iniciales.
- `sql/09_sp_cargar_datos_xml.sql`: carga catálogos y entidades usando ambos XML.
- `sql/10_sp_login_logout.sql`: autentica usuarios y registra login/logout.
- `backend/cargar_xml.py`: lee los archivos XML y los envía como parámetros al SP.

En una base nueva, ejecutar 01–05 en orden. En una base ya creada, no volver a
ejecutar esos scripts. En ambos casos ejecutar 08, 06, 07, 09 y 10 (en ese
orden), luego desde `backend/` ejecutar `python cargar_xml.py`. El cargador
envía los dos XML locales al procedimiento, por lo que funciona con Azure SQL
sin que el servidor tenga acceso a las rutas locales del equipo.

El XML `CargoAnual` se conserva sin conversión. Como el archivo no proporciona
un valor separado para `CargoServicioMensual`, ese campo queda como NULL. Los
límites y comisiones SINPE tampoco vienen en el XML y quedan como NULL hasta
obtener esos valores. El encabezado de `no_catalogos.xml` dice que los estados
terminan antes de 2026-10-05, pero una fila termina el 2026-10-08; se conservó
el archivo original sin editar. El PDF también
pide completar el portal y la documentación (Blogger e informe de análisis),
que siguen pendientes.
