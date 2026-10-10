"""
Manejo simple de sesiones en memoria.

Al hacer login se genera un token aleatorio que el frontend envía en el
encabezado Authorization en cada petición. Si el servidor se reinicia las
sesiones se pierden y el usuario debe volver a ingresar.
"""
import secrets

from fastapi import Header, HTTPException

_sesiones: dict[str, dict] = {}

"""
Es la funcion que retorna un token 
"""
def crear_sesion(usuario: dict) -> str:
    token = secrets.token_urlsafe(32)
    _sesiones[token] = usuario
    return token

"""
Elimina el token y la sesion.
"""
def cerrar_sesion(token: str) -> None:
    _sesiones.pop(token, None)


def _extraer_token(authorization: str | None) -> str:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Debe iniciar sesión.")
    return authorization.removeprefix("Bearer ").strip()


"""
Dependencia de FastAPI: devuelve el token y el usuario de la sesión actual,
o responde 401 si no hay sesión válida.
"""
def sesion_actual(authorization: str | None = Header(default=None)) -> tuple[str, dict]:
    token = _extraer_token(authorization)
    usuario = _sesiones.get(token)
    if usuario is None:
        raise HTTPException(status_code=401, detail="La sesión expiró, ingrese de nuevo.")
    return token, usuario
