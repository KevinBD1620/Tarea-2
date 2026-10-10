import os
import re
import pyodbc
from dotenv import load_dotenv

load_dotenv()

DB_DRIVER = os.getenv("DB_DRIVER", "ODBC Driver 18 for SQL Server")
DB_SERVER = os.getenv("DB_SERVER", "localhost")
DB_NAME = os.getenv("DB_NAME", "CuentaAhorrosDB")
DB_USER = os.getenv("DB_USER", "")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

"""
Se llama cada vez que se necesite hablar con la base de datos (no es permanente).
Se llama con las variables definidas arriba que se extraen en .env
"""
def get_connection():
    if DB_USER:
        autenticacion = f"Uid={DB_USER};Pwd={DB_PASSWORD};"
    else:
        autenticacion = "Trusted_Connection=yes;"

    connection_chain = (
        f"Driver={{{DB_DRIVER}}};"
        f"Server={DB_SERVER};"
        f"Database={DB_NAME};"
        f"{autenticacion}"
        "Encrypt=yes;"
        "TrustServerCertificate=yes;"
        "Connection Timeout=30;"
    )
    return pyodbc.connect(connection_chain)


class ErrorBaseDatos(Exception):
    """Error lanzado por un SP (THROW) con el mensaje ya limpio para mostrar."""

    def __init__(self, mensaje: str, codigo: int | None = None):
        super().__init__(mensaje)
        self.mensaje = mensaje
        self.codigo = codigo


def _limpiar_error(error: pyodbc.Error) -> ErrorBaseDatos:
    """
    Limpia el mansaje de error que nos devuelve la base de datos y deja los argumentos que nos interesan
    """
    texto = str(error.args[1]) if len(error.args) > 1 else str(error)
    coincidencia = re.search(r"\[SQL Server\](.*?)\s*\((\d+)\)", texto)
    # Los THROW propios de los SP usan códigos >= 50000; esos sí se muestran al usuario.
    if coincidencia and int(coincidencia.group(2)) >= 50000:
        return ErrorBaseDatos(coincidencia.group(1).strip(), int(coincidencia.group(2)))
    print(f"Error de base de datos: {texto}")
    return ErrorBaseDatos("Error al comunicarse con la base de datos. Intente de nuevo.")


"""
Ejecuta un procedimiento almacenado y devuelve la primera tabla de resultados
"""
def ejecutar_sp(nombre_sp: str, parametros: dict | None = None) -> list[dict]:
    parametros = parametros or {}
    asignaciones = ", ".join(f"@{nombre}=?" for nombre in parametros)
    comando = f"EXEC dbo.{nombre_sp} {asignaciones}".strip()

    try:
        with get_connection() as conexion:
            conexion.autocommit = True
            cursor = conexion.cursor()
            cursor.execute(comando, *parametros.values())

            filas = []
            if cursor.description is not None:
                columnas = [columna[0] for columna in cursor.description]
                filas = [dict(zip(columnas, fila)) for fila in cursor.fetchall()]
            return filas
    except pyodbc.Error as error:
        raise _limpiar_error(error) from error
