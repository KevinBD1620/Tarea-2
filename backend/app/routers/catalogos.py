from fastapi import APIRouter, Depends, HTTPException

from app.db import ErrorBaseDatos, ejecutar_sp
from app.sesiones import sesion_actual

router = APIRouter(prefix="/api/catalogos", tags=["catalogos"])


@router.get("/beneficiario")
def catalogos_beneficiario(sesion: tuple[str, dict] = Depends(sesion_actual)):
    """Parentescos y tipos de documento para el formulario de beneficiarios."""
    try:
        filas = ejecutar_sp("sp_ListarCatalogosBeneficiario")
    except ErrorBaseDatos as error:
        raise HTTPException(status_code=500, detail=error.mensaje)

    def opciones(catalogo: str) -> list[dict]:
        return [
            {"id": fila["Id"], "nombre": fila["Nombre"]}
            for fila in filas
            if fila["Catalogo"] == catalogo
        ]

    return {
        "parentescos": opciones("Parentezco"),
        "tiposDocumento": opciones("TipoDocumento"),
    }
