import datetime
import xml.etree.ElementTree as ET

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, Field

from app.db import ErrorBaseDatos, ejecutar_sp
from app.sesiones import sesion_actual

router = APIRouter(prefix="/api/cuentas", tags=["cuentas"])

# Códigos de THROW que significan "no tiene permiso" o "no existe".
# 50004/50002: sp_ConsultarEstadosCuenta; 50203/50201: sp_ListarBeneficiarios;
# 50110/50108: sp_GuardarBeneficiarios.
ERRORES_ACCESO = {50004, 50203, 50110}
ERRORES_NO_ENCONTRADO = {50002, 50201, 50108}


def _ip_cliente(request: Request) -> str | None:
    return request.client.host if request.client else None


def _error_http(error: ErrorBaseDatos) -> HTTPException:
    if error.codigo in ERRORES_ACCESO:
        return HTTPException(status_code=403, detail=error.mensaje)
    if error.codigo in ERRORES_NO_ENCONTRADO:
        return HTTPException(status_code=404, detail=error.mensaje)
    if error.codigo is not None:
        return HTTPException(status_code=400, detail=error.mensaje)
    return HTTPException(status_code=500, detail=error.mensaje)


@router.get("")
def listar_cuentas(sesion: tuple[str, dict] = Depends(sesion_actual)):
    _, usuario = sesion
    try:
        filas = ejecutar_sp("sp_ListarCuentasUsuario", {"inIdUsuario": usuario["idUsuario"]})
    except ErrorBaseDatos as error:
        raise _error_http(error)

    return [
        {
            "numeroCuenta": fila["NumeroCuenta"],
            "tipoCuenta": fila["TipoCuenta"],
            "moneda": fila["Moneda"],
            "simboloMoneda": fila["SimboloMoneda"],
            "saldo": float(fila["Saldo"]),
            "fechaCreacion": fila["FechaCreacion"].isoformat(),
            "nombreDueno": fila["NombreDueno"],
        }
        for fila in filas
    ]


@router.get("/{numero_cuenta}/estados")
def consultar_estados(
    numero_cuenta: str,
    request: Request,
    sesion: tuple[str, dict] = Depends(sesion_actual),
):
    _, usuario = sesion
    try:
        filas = ejecutar_sp(
            "sp_ConsultarEstadosCuenta",
            {
                "inNumeroCuenta": numero_cuenta,
                "inIdUsuario": usuario["idUsuario"],
                "inIP": _ip_cliente(request),
            },
        )
    except ErrorBaseDatos as error:
        raise _error_http(error)

    return [
        {
            "id": fila["Id"],
            "fechaEmision": fila["FechaEmision"].isoformat(),
            "saldoInicial": float(fila["SaldoInicial"]),
            "saldoFinal": float(fila["SaldoFinal"]),
            "saldoMinimo": float(fila["SaldoMinimo"]),
            "interesesAcumulados": float(fila["InteresesAcumulados"]),
            "cantRetiros": fila["CantRetiros"],
            "cantDepositos": fila["CantDepositos"],
            "cantSinpeEntrantes": fila["CantSinpeEntrantes"],
            "cantSinpeSalientes": fila["CantSinpeSalientes"],
        }
        for fila in filas
    ]


@router.get("/{numero_cuenta}/beneficiarios")
def listar_beneficiarios(
    numero_cuenta: str,
    sesion: tuple[str, dict] = Depends(sesion_actual),
):
    _, usuario = sesion
    try:
        filas = ejecutar_sp(
            "sp_ListarBeneficiarios",
            {"inNumeroCuenta": numero_cuenta, "inIdUsuario": usuario["idUsuario"]},
        )
    except ErrorBaseDatos as error:
        raise _error_http(error)

    return [
        {
            "idBeneficiario": fila["IdBeneficiario"],
            "nombre": fila["Nombre"],
            "idParentezco": fila["IdParentezco"],
            "parentesco": fila["Parentesco"],
            "porcentaje": fila["Porcentaje"],
            "fechaNacimiento": fila["FechaNacimiento"].isoformat(),
            "idTipoDocumento": fila["IdTipoDocuIdentidad"],
            "tipoDocumento": fila["TipoDocumento"],
            "valorDocumento": fila["ValorDocumentoIdentidad"],
            "email": fila["Email"],
            "telefono1": fila["Telefono1"],
            "telefono2": fila["Telefono2"],
        }
        for fila in filas
    ]


class BeneficiarioEntrada(BaseModel):
    # Sin IdBeneficiario es un beneficiario nuevo.
    idBeneficiario: int | None = None
    nombre: str
    idParentezco: int
    porcentaje: int
    fechaNacimiento: datetime.date
    idTipoDocumento: int
    valorDocumento: str
    email: str
    telefono1: str
    telefono2: str


class ListaBeneficiarios(BaseModel):
    beneficiarios: list[BeneficiarioEntrada] = Field(default_factory=list)


def _beneficiarios_a_xml(beneficiarios: list[BeneficiarioEntrada]) -> str:
    """Arma el XML <Beneficiarios> que recibe sp_GuardarBeneficiarios."""
    raiz = ET.Element("Beneficiarios")
    for beneficiario in beneficiarios:
        atributos = {
            "TipoDocuIdentidad": str(beneficiario.idTipoDocumento),
            "ValorDocumentoIdentidad": beneficiario.valorDocumento.strip(),
            "Nombre": beneficiario.nombre.strip(),
            "FechaNacimiento": beneficiario.fechaNacimiento.isoformat(),
            "Email": beneficiario.email.strip(),
            "telefono1": beneficiario.telefono1.strip(),
            "telefono2": beneficiario.telefono2.strip(),
            "IdParentezco": str(beneficiario.idParentezco),
            "Porcentaje": str(beneficiario.porcentaje),
        }
        if beneficiario.idBeneficiario is not None:
            atributos["IdBeneficiario"] = str(beneficiario.idBeneficiario)
        ET.SubElement(raiz, "Beneficiario", atributos)
    return ET.tostring(raiz, encoding="unicode")


"""
Guarda la lista completa de beneficiarios activos de la cuenta. El SP crea los
nuevos, actualiza los existentes, desactiva (baja lógica) los que ya no vienen
en la lista y registra el antes/después en la bitácora.
"""
@router.put("/{numero_cuenta}/beneficiarios")
def guardar_beneficiarios(
    numero_cuenta: str,
    datos: ListaBeneficiarios,
    request: Request,
    sesion: tuple[str, dict] = Depends(sesion_actual),
):
    _, usuario = sesion
    try:
        ejecutar_sp(
            "sp_GuardarBeneficiarios",
            {
                "inNumeroCuenta": numero_cuenta,
                "inIdUsuario": usuario["idUsuario"],
                "inBeneficiariosXml": _beneficiarios_a_xml(datos.beneficiarios),
                "inIP": _ip_cliente(request),
            },
        )
    except ErrorBaseDatos as error:
        raise _error_http(error)

    return listar_beneficiarios(numero_cuenta, sesion)
