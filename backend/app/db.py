import os
import re
import pyodbc
from dotenv import load_dotenv

load_dotenv()

DB_SERVER = os.getenv("DB_SERVER")
DB_NAME = os.getenv("DB_NAME")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")

"""
Se llama cada vez que se necesite hablar con la base de datos (no es permanente).
Se llama con las variables definidas arriba que se extraen en .env
"""
def get_connection():
    connection_chain = (
        "Driver={ODBC Driver 18 for SQL Server};"
        f"Server=tcp:{DB_SERVER},1433;"
        f"Database={DB_NAME};"
        f"Uid={DB_USER};"
        f"Pwd={DB_PASSWORD};"
        "Encrypt=yes;"
        "TrustServerCertificate=no;"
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
    pyodbc devuelve algo como:
    [Microsoft][ODBC Driver 18 for SQL Server][SQL Server]Mensaje del THROW. (50300) (SQLExecDirectW)
    De ahí se saca solo el mensaje y el número de error.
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
como lista de diccionarios (vacía si el SP no devuelve nada).
Toda llamada a la base pasa por aquí: el backend no escribe SQL propio.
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
