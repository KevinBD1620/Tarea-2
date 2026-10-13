from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "tmp" / "docx_qa"
OUT = ROOT / "output" / "docx" / "Analisis_de_Resultados_TP2.docx"
OUT.parent.mkdir(parents=True, exist_ok=True)

NAVY = "17324D"
BLUE = "DCE8F0"
PALE = "EFF4F7"
GRAY = "D9D9D9"
INK = "202020"
MUTED = "5D6B78"
GREEN = "2C6B4F"


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=90, start=95, bottom=90, end=95):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for m, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{m}"))
        if node is None:
            node = OxmlElement(f"w:{m}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_cell_borders(cell):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    borders = tc_pr.first_child_found_in("w:tcBorders")
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = f"w:{edge}"
        element = borders.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), "5")
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), GRAY)


def repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def prevent_row_split(row):
    tr_pr = row._tr.get_or_add_trPr()
    cant_split = OxmlElement("w:cantSplit")
    tr_pr.append(cant_split)


def set_run_font(run, name="Arial", size=9.5, bold=None, color=INK, italic=None):
    run.font.name = name
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), name)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), name)
    run.font.size = Pt(size)
    run.font.color.rgb = RGBColor.from_string(color)
    if bold is not None:
        run.bold = bold
    if italic is not None:
        run.italic = italic


def format_paragraph(p, size=9.5, color=INK, align=WD_ALIGN_PARAGRAPH.JUSTIFY,
                     before=0, after=6, line=1.12):
    p.alignment = align
    fmt = p.paragraph_format
    fmt.space_before = Pt(before)
    fmt.space_after = Pt(after)
    fmt.line_spacing = line
    for run in p.runs:
        set_run_font(run, size=size, color=color)
    return p


def add_text(text, style=None, align=WD_ALIGN_PARAGRAPH.JUSTIFY, size=9.5,
             after=6, before=0, color=INK, bold=False, italic=False):
    p = doc.add_paragraph(style=style)
    r = p.add_run(text)
    set_run_font(r, size=size, color=color, bold=bold, italic=italic)
    format_paragraph(p, size=size, color=color, align=align, before=before, after=after)
    return p


def add_heading(text, level=1):
    p = doc.add_paragraph(style=f"Heading {level}")
    p.add_run(text)
    fmt = p.paragraph_format
    fmt.keep_with_next = True
    fmt.space_before = Pt(3 if level == 1 else 7)
    fmt.space_after = Pt(8 if level == 1 else 4)
    return p


def add_bullet(text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.left_indent = Inches(0.24)
    p.paragraph_format.first_line_indent = Inches(-0.16)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.08
    r = p.add_run(text)
    set_run_font(r, size=9.2)
    return p


def set_table_widths(table, widths):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    for row in table.rows:
        for i, width in enumerate(widths):
            row.cells[i].width = Inches(width)


def add_table(headers, rows, widths, font=8.0, center_cols=()):
    table = doc.add_table(rows=1, cols=len(headers))
    table.style = "Table Grid"
    table.autofit = False
    set_table_widths(table, widths)
    repeat_table_header(table.rows[0])
    for j, head in enumerate(headers):
        cell = table.rows[0].cells[j]
        set_cell_shading(cell, NAVY)
        set_cell_margins(cell, top=100, bottom=100)
        set_cell_borders(cell)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER if j in center_cols else WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_after = Pt(0)
        r = p.add_run(head)
        set_run_font(r, size=8.1, bold=True, color="FFFFFF")
    for idx, data in enumerate(rows):
        row = table.add_row()
        prevent_row_split(row)
        for j, value in enumerate(data):
            cell = row.cells[j]
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            set_cell_margins(cell)
            set_cell_borders(cell)
            set_cell_shading(cell, "FFFFFF" if idx % 2 == 0 else PALE)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if j in center_cols else WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.04
            # Keep result status visible while leaving every cell editable.
            if isinstance(value, list):
                for part, options in value:
                    r = p.add_run(part)
                    set_run_font(r, size=font, **options)
            else:
                r = p.add_run(value)
                set_run_font(r, size=font)
    set_table_widths(table, widths)
    return table


def add_caption(text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(7)
    r = p.add_run(text)
    set_run_font(r, size=8.3, color=MUTED, italic=True)
    return p


def add_callout(text):
    t = doc.add_table(rows=1, cols=1)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    t.columns[0].width = Inches(6.95)
    cell = t.cell(0, 0)
    cell.width = Inches(6.95)
    set_cell_shading(cell, PALE)
    set_cell_margins(cell, top=115, start=140, bottom=115, end=140)
    set_cell_borders(cell)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.08
    r = p.add_run(text)
    set_run_font(r, size=8.8)
    return t


def add_page_field(paragraph):
    run = paragraph.add_run()
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = " PAGE "
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr)
    run._r.append(fld_char2)
    set_run_font(run, size=8, color=MUTED)


doc = Document()
section = doc.sections[0]
section.page_width = Inches(8.5)
section.page_height = Inches(11)
section.top_margin = Inches(0.72)
section.bottom_margin = Inches(0.68)
section.left_margin = Inches(0.78)
section.right_margin = Inches(0.78)
section.different_first_page_header_footer = True

normal = doc.styles["Normal"]
normal.font.name = "Arial"
normal._element.rPr.rFonts.set(qn("w:ascii"), "Arial")
normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Arial")
normal.font.size = Pt(9.5)
normal.font.color.rgb = RGBColor.from_string(INK)
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.12

for style_name, size in (("Heading 1", 17), ("Heading 2", 11.5)):
    s = doc.styles[style_name]
    s.font.name = "Arial"
    s._element.rPr.rFonts.set(qn("w:ascii"), "Arial")
    s._element.rPr.rFonts.set(qn("w:hAnsi"), "Arial")
    s.font.size = Pt(size)
    s.font.bold = True
    s.font.color.rgb = RGBColor(0, 0, 0)
    s.paragraph_format.keep_with_next = True

title_style = doc.styles["Title"]
title_style.font.name = "Arial"
title_style._element.rPr.rFonts.set(qn("w:ascii"), "Arial")
title_style._element.rPr.rFonts.set(qn("w:hAnsi"), "Arial")
title_style.font.size = Pt(28)
title_style.font.bold = True
title_style.font.color.rgb = RGBColor(0, 0, 0)

# Running header and page number. The first page remains clean.
header = section.header.paragraphs[0]
header.alignment = WD_ALIGN_PARAGRAPH.LEFT
header.paragraph_format.space_after = Pt(0)
r = header.add_run("BASE DE DATOS 1  |  TP2")
set_run_font(r, size=8, bold=True, color=INK)
footer = section.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.RIGHT
footer.paragraph_format.space_before = Pt(0)
r = footer.add_run("Kevin Barrantes  |  Daniel Solano     ·     ")
set_run_font(r, size=8, color=MUTED)
add_page_field(footer)

# Page 1: cover. Title uses the built-in Word Title style and stays black.
for _ in range(3):
    doc.add_paragraph()
p = doc.add_paragraph("INSTITUTO TECNOLÓGICO DE COSTA RICA", style="Subtitle")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(4)
for r in p.runs:
    set_run_font(r, size=11, bold=True, color=INK)
p = doc.add_paragraph("Escuela de Ingeniería en Computación")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(45)
for r in p.runs:
    set_run_font(r, size=10, color=INK)
p = doc.add_paragraph("Análisis de Resultados", style="Title")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(9)
p = doc.add_paragraph("Segunda Tarea Programada")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(7)
for r in p.runs:
    set_run_font(r, size=17, bold=True, color=INK)
p = doc.add_paragraph("Cuenta de Ahorros y Subcuenta Objetivo")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(47)
for r in p.runs:
    set_run_font(r, size=12, color=INK)
for line in ["Curso: Base de Datos 1", "Profesor: Franco Quirós Ramírez"]:
    p = doc.add_paragraph(line)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(5)
    for r in p.runs:
        set_run_font(r, size=10, color=INK)
doc.add_paragraph()
p = doc.add_paragraph("Estudiantes")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(5)
for r in p.runs:
    set_run_font(r, size=10, color=INK)
p = doc.add_paragraph("Kevin Barrantes  ·  Daniel Solano")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(34)
for r in p.runs:
    set_run_font(r, size=11, bold=True, color=INK)
p = doc.add_paragraph("12 de octubre de 2026")
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
for r in p.runs:
    set_run_font(r, size=9, color=MUTED)

doc.add_page_break()

# Page 2: editable static contents.
add_heading("Índice de contenido", 1)
for line in [
    "Capítulo 1. Introducción ............................................................ 3",
    "Capítulo 2. Ambiente de desarrollo y arquitectura ...................... 4",
    "   2.1 Ambiente de desarrollo .................................................... 4",
    "   2.2 Arquitectura de la aplicación ........................................... 5",
    "Capítulo 3. Resultados y cumplimiento ..................................... 6",
    "Capítulo 4. Métricas y conclusiones ............................................ 8",
]:
    add_text(line, align=WD_ALIGN_PARAGRAPH.LEFT, size=10, after=7)
add_heading("Índice de figuras y tablas", 1)
for line in [
    "Figura 1. Ambiente colaborativo con base local .......................... 4",
    "Figura 2. Arquitectura de tres capas .......................................... 5",
    "Tabla 1. Cumplimiento de los requerimientos ............................ 6-7",
    "Figura 3. Commits por fecha en Git ............................................. 8",
    "Tabla 2. Métricas del repositorio y datos XML ............................ 8",
]:
    add_text(line, align=WD_ALIGN_PARAGRAPH.LEFT, size=10, after=7)

doc.add_page_break()

# Page 3: introduction.
add_heading("Capítulo 1. Introducción", 1)
add_text("Este informe presenta los resultados de la segunda tarea programada del curso Base de Datos 1. El proyecto implementa una aplicación web para consultar cuentas de ahorro, consultar estados de cuenta y mantener los beneficiarios asociados a cada cuenta. El análisis se realizó sobre la revisión disponible en Git al 12 de octubre de 2026, cuyo último commit es 8f8932e (11 de octubre de 2026).")
add_text("La solución integra una base de datos física en SQL Server, procedimientos almacenados para las operaciones de datos, una API en FastAPI y una interfaz React. Los scripts y los XML de datos de prueba están versionados en el repositorio. La aplicación mantiene la regla del curso de concentrar las operaciones de base de datos en procedimientos almacenados invocados desde la capa lógica.")
add_heading("Alcance evaluado", 2)
for text in [
    "Inicio y cierre de sesión de usuarios, con registro de eventos exitosos en la bitácora.",
    "Visualización de cuentas accesibles por el usuario y consulta de los últimos ocho estados de cuenta.",
    "Listado, alta, edición y baja lógica de beneficiarios, con validaciones de campos y porcentajes.",
    "Carga repetible de catálogos y entidades desde los dos archivos XML entregados.",
]:
    add_bullet(text)
add_text("La evaluación distingue la existencia del código de la comprobación en ejecución. En esta copia del repositorio no se encontraron pruebas automatizadas, capturas de ejecución ni una bitácora de trabajo; por ello, los porcentajes de cumplimiento del capítulo 3 describen la implementación visible en el código y no certifican una prueba independiente contra SQL Server.")
add_callout("Criterio de lectura: “Implementado” significa que se localizaron el procedimiento, endpoint o componente correspondiente en el commit revisado. La ejecución real y la evidencia de pruebas requieren registros adicionales del equipo.")

doc.add_page_break()

# Page 4: development environment.
add_heading("Capítulo 2. Ambiente de desarrollo y arquitectura", 1)
add_heading("2.1 Ambiente de desarrollo", 2)
add_text("El historial muestra trabajo distribuido entre dos autores de Git, con el repositorio compartido como punto de integración. El último cambio revisado incorpora la pantalla de beneficiarios y su edición. El proyecto dejó de depender de Azure SQL y configura el acceso a SQL Server local mediante variables de entorno y ODBC Driver 18. Para que el segundo equipo se conecte a la instancia local, la máquina anfitriona debe estar accesible en la red y aceptar esa conexión; si ambos componentes corren en el mismo equipo, se usa la instancia local indicada en la configuración.")
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_before = Pt(4)
p.add_run().add_picture(str(ASSETS / "figure_environment.png"), width=Inches(6.75))
add_caption("Figura 1. Ambiente colaborativo y ubicación de la instancia local. El acceso de una estación remota a la base depende de la configuración de red del anfitrión.")
add_heading("Herramientas visibles en el repositorio", 2)
for text in [
    "Git y GitHub para control de versiones; 14 commits desde el primer commit identificado el 29 de setiembre hasta el 11 de octubre de 2026.",
    "SQL Server y scripts numerados de instalación, esquema y procedimientos almacenados.",
    "Python, FastAPI y pyodbc para el servicio; React, TypeScript y Vite para la interfaz.",
    "Archivos XML separados para catálogos y datos no catalogados.",
]:
    add_bullet(text)

doc.add_page_break()

# Page 5: architecture and responsibilities.
add_heading("2.2 Arquitectura de la aplicación", 1)
add_text("La aplicación está organizada en tres capas. React presenta las pantallas e intercambia JSON con la API. FastAPI autentica la sesión, valida la entrada de la solicitud y traduce las operaciones a llamadas de procedimientos almacenados. SQL Server conserva las reglas de datos, las relaciones, los datos de las cuentas y los eventos de auditoría.")
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_before = Pt(3)
p.add_run().add_picture(str(ASSETS / "figure_architecture.png"), width=Inches(6.72))
add_caption("Figura 2. Flujo principal de comunicación entre presentación, capa lógica y base de datos.")
add_heading("Responsabilidades por capa", 2)
add_table(
    ["Capa", "Componentes", "Responsabilidad"],
    [
        ["Presentación", "React, TypeScript, Vite", "Inicio de sesión; selección de cuentas; tablas de estados y beneficiarios; formularios; mensajes de validación y alerta de porcentajes."],
        ["Lógica", "FastAPI, routers, pyodbc", "Expone rutas HTTP, conserva tokens de sesión en memoria, pasa parámetros a los SP y convierte resultados a JSON."],
        ["Datos", "SQL Server, 12 tablas, 8 SP", "Almacena catálogos, personas, cuentas, beneficiarios, estados, usuarios y bitácora; valida acceso y reglas de persistencia."],
    ], [1.02, 1.55, 4.38], font=8.0)
doc.add_paragraph()
add_callout("La implementación visible usa sesiones en memoria: un reinicio del servidor invalida los tokens existentes. Este comportamiento es adecuado para la demostración local, pero debe tenerse presente al probar el flujo de login y logout.")

doc.add_page_break()

# Page 6: first half of compliance matrix.
add_heading("Capítulo 3. Resultados y cumplimiento", 1)
add_text("La tabla resume los requisitos funcionales de TP2 contrastados con el esquema SQL, los procedimientos almacenados, las rutas del backend y las pantallas del frontend presentes en el repositorio.")
status = [("100%\n", {"bold": True, "color": GREEN}), ("Implementado", {"color": GREEN})]
add_table(
    ["Requerimiento", "Resultado", "Implementación localizada"],
    [
        ["Base física y relaciones", status, "12 tablas con PK, FK y restricciones: 5 catálogos y 7 entidades/seguridad/bitácora. Las llaves de catálogos conservan sus IDs; las entidades usan IDENTITY."],
        ["Datos de prueba XML", status, "El SP sp_CargarDatosDesdeXML carga ambos documentos en orden de dependencias y evita duplicados mediante llaves alternativas. cargar_xml.py envía el contenido sin modificar los archivos."],
        ["Login y logout", status, "Rutas FastAPI de autenticación, token Bearer en memoria y SP sp_Login/sp_Logout. El login exitoso y el logout escriben en BitacoraEvento."],
        ["Cuentas accesibles", status, "El dashboard consume sp_ListarCuentasUsuario; las cuentas se filtran por permisos y el usuario administrador puede consultar cualquier cuenta."],
    ], [1.25, 1.02, 4.68], font=7.75, center_cols=(1,))
add_caption("Tabla 1. Estado de implementación de los requerimientos de la tarea (continuación en la página siguiente).")
add_callout("Los porcentajes reflejan presencia funcional en el código revisado. No equivalen a resultados de pruebas de integración, ya que la copia revisada no contiene reportes de ejecución.")

doc.add_page_break()

# Page 7: second half and observations.
add_heading("Capítulo 3. Resultados y cumplimiento (continuación)", 1)
add_table(
    ["Requerimiento", "Resultado", "Implementación localizada"],
    [
        ["Consulta de estados", status, "sp_ConsultarEstadosCuenta devuelve TOP 8 por fecha descendente, incluye los saldos y cantidades solicitadas y registra la consulta."],
        ["Listado de beneficiarios y catálogos", status, "Pantalla de listado por cuenta, con nombre, parentesco, porcentaje, documento, fecha, correo y teléfonos. El formulario obtiene parentescos y tipos de documento por sp_ListarCatalogosBeneficiario."],
        ["Edición de beneficiarios", status, "Alta, actualización y baja lógica en una operación de lista completa. El frontend y sp_GuardarBeneficiarios validan los datos; el SP limita a tres activos, exige suma 100 y registra JSON antes/después."],
        ["Documentación de entrega", "En proceso", "Este informe completa el análisis de resultados. No se encontró en el repositorio una carpeta de bitácora o la URL del Blogger; ese componente debe acompañar la entrega por separado."],
    ], [1.25, 1.02, 4.68], font=7.75, center_cols=(1,))
add_caption("Tabla 1. Estado de implementación de los requerimientos de la tarea (continuación).")
add_heading("Observaciones de consistencia", 2)
for text in [
    "La interfaz establece porcentaje mínimo de 1, mientras que el SP permite 0. El PDF fija el máximo en 100, pero no aclara el mínimo; conviene acordar una sola regla en ambas capas.",
    "El README del commit revisado aún marca algunas partes del frontend como pendientes aunque las pantallas ya están en el repositorio. Conviene sincronizar el estado documental con la implementación final.",
    "Las sesiones se guardan en memoria y la tabla Usuario conserva clave sin hashing visible. Son simplificaciones que deben limitarse al entorno académico/local y no presentarse como controles de producción.",
]:
    add_bullet(text)

doc.add_page_break()

# Page 8: metrics and conclusion.
add_heading("Capítulo 4. Métricas y conclusiones", 1)
add_text("Las métricas se calcularon directamente sobre los archivos versionados y los dos XML del commit revisado. Las horas se excluyen porque el repositorio no contiene la bitácora ni se proporcionó un conjunto completo de entradas para este corte.")
add_table(
    ["Métrica", "Valor", "Fuente / lectura"],
    [
        ["Commits en Git", "14", "Historial de la rama descargada; 7 commits por cada uno de los dos autores de Git."],
        ["Periodo del historial", "29 sep - 11 oct 2026", "Primera y última fecha de commit visibles en la revisión."],
        ["Archivos y líneas de código", "32 archivos\n3,095 líneas", "Archivos versionados .py, .ts, .tsx, .css y .sql; conteo literal de líneas."],
        ["Tablas / procedimientos", "12 / 8", "Conteo de DDL y CREATE OR ALTER PROCEDURE en los scripts SQL."],
        ["Datos incluidos en XML", "27 catálogo\n615 entidades y relaciones", "27 filas de catálogos. El archivo no-catálogos incluye 60 personas, 25 cuentas, 55 beneficiarios, 425 estados, 21 usuarios y 29 permisos usuario-cuenta."],
        ["Pruebas automatizadas", "No documentadas", "No hay archivos de pruebas ni reportes de ejecución en el repositorio. No se reporta un número de pruebas manuales."],
        ["Horas registradas", "No calculables", "Sin bitácora completa en la copia del proyecto; no se extrapolan horas desde los commits."],
    ], [1.48, 1.35, 4.12], font=7.6, center_cols=(1,))
add_caption("Tabla 2. Métricas verificables al corte del 12 de octubre de 2026.")
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_before = Pt(1)
p.add_run().add_picture(str(ASSETS / "figure_commits.png"), width=Inches(5.95))
add_caption("Figura 3. Commits por fecha, según el historial Git (14 commits en total).")
add_heading("Conclusión", 2)
add_text("El repositorio contiene una implementación integrada de las funciones solicitadas para TP2: acceso, cuentas, estados de cuenta, consulta de catálogos y edición de beneficiarios. La base se definió en 12 tablas; ocho SP realizan las operaciones SQL requeridas, incluida la carga de datos XML. El proyecto también incorpora una UI de React y una API FastAPI conectadas mediante llamadas a SP.", size=9.1, after=5)
add_text("El resultado está completo en términos de código visible, sujeto a confirmar su ejecución integrada con la instancia local y los datos cargados. Para cerrar la evidencia de la entrega se recomienda adjuntar el enlace y las entradas de Blogger, sincronizar el README y registrar las pruebas manuales de login, permisos, consulta de estados, validaciones, baja lógica y auditoría.", size=9.1, after=2)

doc.core_properties.title = "Análisis de Resultados - Segunda Tarea Programada"
doc.core_properties.subject = "Proyecto Cuenta de Ahorros y Subcuenta Objetivo"
doc.core_properties.author = "Kevin Barrantes; Daniel Solano"
doc.core_properties.keywords = "Base de Datos 1, TP2, SQL Server, FastAPI, React"
doc.save(OUT)
print(OUT)
