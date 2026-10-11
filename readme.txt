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
├── docs/             -> Bitácora y análisis de resultados (pendiente de crear)
├── .gitignore
└── README.md         -> este archivo
```

### `backend/`

Código en Python (FastAPI) que recibe las peticiones del sitio y las traduce en llamadas a procedimientos almacenados. **Nada de SQL escrito a mano acá** — todo el código referido a base de datos debe ser un SP, según la regla del curso.

- `app/main.py` → arranca la aplicación y configura CORS.
- `app/db.py` → lógica de conexión (`pyodbc.connect(...)`), leída desde variables de entorno.
- `app/routers/auth.py` → rutas de autenticación implementadas actualmente.
- `.env.example` → plantilla de las variables de conexión. Cada quien copia esto a un `.env` real con sus propias credenciales — el `.env` real **nunca se sube a GitHub** (ya está en `.gitignore`).
- `requirements.txt` → dependencias (`pip freeze > requirements.txt`).

### `frontend/`

Sitio del cliente en React. Actualmente contiene las pantallas `Login` e `Inicio`; las pantallas de beneficiarios y estados de cuenta todavía están pendientes.

- `src/pages/` → pantallas existentes: `Login.tsx` e `Inicio.tsx`.
- `src/api.ts` → comunicación con el backend.

### `sql/`

Los scripts están separados: `00` crea la base, `01` crea las 12 tablas y cada archivo `02`–`09` crea un SP. En una instalación nueva se ejecutan una sola vez y en orden. La carga de datos XML se hace al final con `backend/cargar_xml.py`, después de crear el SP `sp_CargarDatosDesdeXML`.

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

1. Crear la base, tablas y SP ejecutando los archivos `sql/00`–`sql/09` en SSMS (detalle abajo).
2. Configurar una conexión válida desde el equipo que ejecutará el cargador; copiar `backend/.env.example` como `backend/.env` y poner los datos de conexión. No subir `.env` a GitHub.
3. Instalar en ese equipo Python, Microsoft ODBC Driver 18 for SQL Server y las dependencias del proyecto (`pip install -r requirements.txt`).
4. Ejecutar la carga de XML desde la carpeta `backend` (`python cargar_xml.py`). El cargador encuentra por defecto los XML de `Archivos_XML`; no los modifica.
5. Para levantar la aplicación después de la carga: backend con `uvicorn app.main:app --reload`; frontend con `npm install` y `npm run dev`.

**Conexión local:** `backend/app/db.py` se conecta a la instancia local indicada en `DB_SERVER`: `localhost` para la instancia por defecto o `localhost\SQLEXPRESS` para una instancia nombrada. Si `DB_USER` queda vacío se usa la autenticación de Windows (la misma con la que se entra a SSMS); si se llena, se usa usuario y contraseña de SQL Server. Se confía en el certificado autofirmado de la instancia local. Ver `backend/.env.example`. El usuario SQL del backend es distinto de los usuarios de aplicación de los XML.

## Estado actual

- [x] Esquema de la base integrado en `sql/01_crear_tablas.sql` para recreación local
- [x] XML de catálogos y no catálogos recibido y analizado
- [x] SPs de autenticación, beneficiarios, consulta de estados y carga XML
- [x] Parte 1: login y logout (backend + frontend, registrados en bitácora)
- [x] Parte 2: dashboard con las cuentas del usuario y consulta de los últimos 8 estados de cuenta
- [x] Parte 3: botón y página de listado de beneficiarios activos de cada cuenta
- [ ] Parte 4: agregar, editar y eliminar beneficiarios, con la alerta cuando los porcentajes no suman 100
- [ ] Parte 5: pulido final, manejo de errores y documentación

### Procedimientos almacenados y sus archivos

- `sql/02_sp_ConsultarEstadosCuenta.sql`: consulta los últimos ocho estados autorizados y registra la consulta.
- `sql/03_sp_GuardarBeneficiarios.sql`: valida y guarda beneficiarios; aplica baja lógica y registra datos antes/después como JSON.
- `sql/04_sp_CargarDatosDesdeXML.sql`: recibe ambos XML y carga catálogos y entidades.
- `sql/05_sp_Login.sql` y `sql/06_sp_Logout.sql`: registran inicio y cierre de sesión.
- `sql/07_sp_ListarBeneficiarios.sql`: devuelve beneficiarios activos para la pantalla de edición.
- `sql/08_sp_ListarCuentasUsuario.sql`: devuelve las cuentas que puede ver el usuario (todas si es administrador) para el dashboard.
- `sql/09_sp_ListarCatalogosBeneficiario.sql`: devuelve parentescos y tipos de documento para el formulario de beneficiarios.

### Instalación SQL y carga de XML desde cero

1. Abrir SSMS y conectarse a la instancia SQL Server del equipo que alojará la base. En el Explorador de objetos, abrir una **Nueva consulta**.
2. Abrir y ejecutar, uno por uno y en este orden, estos archivos. Esperar a que cada uno termine sin errores antes de ejecutar el siguiente:
   1. `sql/00_crear_base.sql` — crea `CuentaAhorrosDB` si no existe.
   2. `sql/01_crear_tablas.sql` — crea las 12 tablas; detiene la ejecución si la base ya contiene tablas.
   3. `sql/02_sp_ConsultarEstadosCuenta.sql`.
   4. `sql/03_sp_GuardarBeneficiarios.sql`.
   5. `sql/04_sp_CargarDatosDesdeXML.sql`.
   6. `sql/05_sp_Login.sql`.
   7. `sql/06_sp_Logout.sql`.
   8. `sql/07_sp_ListarBeneficiarios.sql`.
   9. `sql/08_sp_ListarCuentasUsuario.sql`.
   10. `sql/09_sp_ListarCatalogosBeneficiario.sql`.
3. Si `CuentaAhorrosDB` ya tenía tablas o falló la creación a mitad, no volver a lanzar el bloque sobre esas tablas. Para una instalación desde cero se necesita una base vacía; guardar cualquier dato que se quiera conservar antes de eliminar/recrear la base.
4. Copiar `backend/.env.example` como `backend/.env` y ajustar `DB_SERVER` a la instancia local. Con autenticación de Windows no hace falta usuario ni contraseña (ver la nota de conexión local).
5. Abrir PowerShell en `backend`. Crear y activar un entorno virtual si hace falta, instalar dependencias y ejecutar:

   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   python .\cargar_xml.py
   ```

   Si `python` no está en `PATH`, usar el lanzador `py -3` si está instalado. Si tampoco está disponible, usar la ruta completa del intérprete para crear el entorno y después:

   ```powershell
   & ".\.venv\Scripts\python.exe" -m pip install -r requirements.txt
   & ".\.venv\Scripts\python.exe" .\cargar_xml.py
   ```

6. El resultado esperado es `Carga XML completada.`. Para confirmar la carga en SSMS, seleccionar `CuentaAhorrosDB` y ejecutar:

   ```sql
   SELECT 'TipoDocuIdentidad' AS Tabla, COUNT(*) AS Filas FROM dbo.TipoDocuIdentidad
   UNION ALL SELECT 'TipoMoneda', COUNT(*) FROM dbo.TipoMoneda
   UNION ALL SELECT 'Parentezco', COUNT(*) FROM dbo.Parentezco
   UNION ALL SELECT 'TipoOperacion', COUNT(*) FROM dbo.TipoOperacion
   UNION ALL SELECT 'TipoCuentaAhorro', COUNT(*) FROM dbo.TipoCuentaAhorro
   UNION ALL SELECT 'Persona', COUNT(*) FROM dbo.Persona
   UNION ALL SELECT 'Cuenta', COUNT(*) FROM dbo.Cuenta
   UNION ALL SELECT 'Beneficiario', COUNT(*) FROM dbo.Beneficiario
   UNION ALL SELECT 'EstadoCuenta', COUNT(*) FROM dbo.EstadoCuenta
   UNION ALL SELECT 'Usuario', COUNT(*) FROM dbo.Usuario;
   ```

`cargar_xml.py` envía `Archivos_XML/catalogos.xml` y `Archivos_XML/no_catalogos.xml` al SP en una sola llamada. Lee y adapta el texto XML en memoria para enviarlo a SQL Server; los archivos originales no se alteran. Para otro directorio se pueden especificar `--catalogos` y `--no-catalogos`.

El XML `CargoAnual` se conserva sin conversión. Como el archivo no proporciona
un valor separado para `CargoServicioMensual`, ese campo queda como NULL. Los
límites y comisiones SINPE tampoco vienen en el XML y quedan como NULL hasta
obtener esos valores. El encabezado de `no_catalogos.xml` dice que los estados
terminan antes de 2026-10-05, pero una fila termina el 2026-10-08; se conservó
el archivo original sin editar. El PDF también
pide completar el portal y la documentación (Blogger e informe de análisis),
que siguen pendientes.
