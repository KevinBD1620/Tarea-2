from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel

from app.db import ErrorBaseDatos, ejecutar_sp
from app.sesiones import cerrar_sesion, crear_sesion, sesion_actual

router = APIRouter(prefix="/api/auth", tags=["auth"])

"""
Clase de los datos que se reciben al iniciar sesion
"""
class DatosLogin(BaseModel):
    usuario: str
    clave: str

"""
Funcion que devuelve la IP de donde se inicia sesion
"""
def _ip_cliente(request: Request) -> str | None:
    return request.client.host if request.client else None

"""
End point que ejecuta el SP de login
Retorna un mensaje de error o bien un token (funcion importada de app.sesiones)
Retorna el usuario.
"""
@router.post("/login")
def login(datos: DatosLogin, request: Request):
    if not datos.usuario.strip() or not datos.clave:
        raise HTTPException(status_code=400, detail="Debe indicar usuario y contraseña.")

    try:
        filas = ejecutar_sp(
            "sp_Login",
            {
                "inNombreUsuario": datos.usuario.strip(),
                "inClave": datos.clave,
                "inIP": _ip_cliente(request),
            },
        )
    except ErrorBaseDatos as error:
        # 50300 = usuario o clave incorrectos
        estado = 401 if error.codigo == 50300 else 500
        raise HTTPException(status_code=estado, detail=error.mensaje)

    fila = filas[0]
    usuario = {
        "idUsuario": fila["IdUsuario"],
        "nombreUsuario": fila["NombreUsuario"],
        "esAdministrador": bool(fila["EsAdministrador"]),
    }
    token = crear_sesion(usuario)
    return {"token": token, "usuario": usuario}

"""
EndPoint que 
"""
@router.post("/logout")
def logout(request: Request, sesion: tuple[str, dict] = Depends(sesion_actual)):
    token, usuario = sesion
    try:
        ejecutar_sp(
            "sp_Logout",
            {"inIdUsuario": usuario["idUsuario"], "inIP": _ip_cliente(request)},
        )
    except ErrorBaseDatos as error:
        raise HTTPException(status_code=500, detail=error.mensaje)
    finally:
        cerrar_sesion(token)
    return {"ok": True}


@router.get("/yo")
def usuario_actual(sesion: tuple[str, dict] = Depends(sesion_actual)):
    return sesion[1]
