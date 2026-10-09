"""Envía los XML de prueba al procedimiento almacenado de carga.

Ejecutar desde backend después de configurar backend/.env y crear
dbo.sp_CargarDatosDesdeXML en SQL Server.
"""

import argparse
import re
from pathlib import Path

from app.db import get_connection


PROJECT_ROOT = Path(__file__).resolve().parent.parent


def read_xml_parameter(path: Path) -> str:
    """Read UTF-8 XML and remove its encoding declaration for SQL Server.

    pyodbc sends Python strings as Unicode parameters; SQL Server rejects an
    XML declaration that says UTF-8 when parsing that Unicode input. The files
    themselves remain unchanged.
    """
    xml_text = path.read_text(encoding="utf-8-sig")
    return re.sub(
        r"^\s*<\?xml\b.*?\?>",
        "",
        xml_text,
        count=1,
        flags=re.IGNORECASE | re.DOTALL,
    ).lstrip()


def main() -> None:
    parser = argparse.ArgumentParser(description="Carga los XML de datos de prueba en SQL Server.")
    parser.add_argument(
        "--catalogos",
        type=Path,
        default=PROJECT_ROOT / "Archivos_XML" / "catalogos.xml",
        help="Ruta al XML de catálogos.",
    )
    parser.add_argument(
        "--no-catalogos",
        type=Path,
        default=PROJECT_ROOT / "Archivos_XML" / "no_catalogos.xml",
        help="Ruta al XML de entidades no catálogo.",
    )
    args = parser.parse_args()

    catalogos_xml = read_xml_parameter(args.catalogos)
    no_catalogos_xml = read_xml_parameter(args.no_catalogos)

    with get_connection() as connection:
        connection.cursor().execute(
            "EXEC dbo.sp_CargarDatosDesdeXML @inCatalogosXml=?, @inNoCatalogosXml=?",
            catalogos_xml,
            no_catalogos_xml,
        )
        connection.commit()

    print("Carga XML completada.")


if __name__ == "__main__":
    main()
