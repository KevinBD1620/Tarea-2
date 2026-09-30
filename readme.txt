# TP2 — Cuenta de Ahorros con Subcuenta Objetivo

Segunda tarea programada del curso Base de Datos 1 (TEC, prof. fquiros). Etapa 1: sitio web donde un cliente inicia sesión, administra sus beneficiarios y consulta sus estados de cuenta, todo pasando por procedimientos almacenados en SQL Server (Azure SQL).

**Entrega:** 5 de octubre de 2026
**Equipo:** Kevin Barrantes, Daniel Solano

## ¿Qué hay en cada carpeta?

```
tp2-cuenta-ahorros/
├── backend/          -> Capa lógica (Python + FastAPI)
├── frontend/         -> Sitio web del cliente (React)
├── sql/              -> Scripts de la base de datos
├── docs/             -> Bitácora y análisis de resultados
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

Todo lo que se ejecuta directamente en la base de datos: creación de tablas y procedimientos almacenados.

- `scripts/` → un archivo por pieza lógica, numerado, para que el historial de commits muestre la evolución del modelo:
  - `01_catalogos.sql` — TipoDocuIdentidad, TipoMoneda, Parentezco, TipoOperacion, TipoCuentaAhorro
  - `02_persona_cuenta.sql` — Persona, Cuenta
  - `03_beneficiario.sql` — Beneficiario (con eliminación lógica)
  - `04_estado_cuenta.sql` — EstadoCuenta
  - `05_usuario_seguridad.sql` — Usuario, UsuarioPuedeVer, BitacoraEvento
  - Los SPs de edición de beneficiarios y consulta de estados de cuenta se agregan acá conforme se van escribiendo, cada uno en su propio archivo numerado.

### `docs/`

Documentación que pide la tarea, no código.

- `bitacora/` → un `link.md` con la URL del blog en Blogger.
- `analisis-resultados/` → el documento formal (portada, índice, diagramas de ambiente/arquitectura, tabla de cumplimiento, métricas), igual que en la primera tarea.

## Reglas de llaves (importante para la carga de datos)

- **Catálogos:** la PK **no** es `identity` — se inserta tal cual viene en el XML que da el profe.
- **No-catálogos** (Persona, Cuenta, Beneficiario, EstadoCuenta, Usuario): la PK **sí** es `identity`.
- El mapeo entre tablas al cargar el XML se hace con **llaves alternas**: `Cuenta.NumeroCuenta` y `Persona.ValorDocumentoIdentidad`.

## Reglas de negocio a implementar en los SPs (no en la app)

- Un cliente no puede tener más de 3 beneficiarios por cuenta.
- La suma de los porcentajes de los beneficiarios de una cuenta debe ser 100 (se avisa con una alerta en el sitio si no cuadra, pero la validación real vive en la base).
- Eliminar un beneficiario es lógico: se cambia `Activo` a `false` y se guarda `FechaDesactivacion`, nunca se borra la fila.
- La bitácora registra: login, logout, altas/bajas/cambios de beneficiarios (con el JSON de antes y después) y cada consulta de estados de cuenta.

## Cómo levantar el proyecto

1. Cada quien copia `backend/.env.example` a `backend/.env` con sus propias credenciales de Azure SQL.
2. Backend: crear entorno virtual, `pip install -r requirements.txt`, `uvicorn app.main:app --reload`.
3. Frontend: `npm install`, `npm run dev`.
4. Ambos apuntan a la misma base compartida en Azure — no hace falta desplegar nada en la nube para desarrollar.

**Nota sobre Azure SQL:** la base tiene auto-pause (free tier). La primera conexión después de un rato sin uso puede tardar o dar timeout — reintentar a los pocos segundos resuelve.

## Estado actual

- [x] Tablas creadas (12 tablas, ver `sql/scripts/01` a `05`)
- [ ] Carga de catálogos desde XML (pendiente: el XML de la spec tiene errores de formato, hay que pedir la versión corregida)
- [ ] SP de edición de beneficiarios
- [ ] SP de consulta de estados de cuenta
- [ ] Backend conectado
- [ ] Frontend (login, beneficiarios, estados de cuenta)