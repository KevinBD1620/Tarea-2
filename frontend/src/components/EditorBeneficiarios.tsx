import { useState } from "react";
import type { Beneficiario, BeneficiarioEdicion, CatalogosBeneficiario } from "../api";

// Una cuenta puede tener como máximo 3 beneficiarios activos.
export const MAXIMO_BENEFICIARIOS = 3;

// Texto que pide el enunciado cuando los porcentajes no suman 100.
const ALERTA_PORCENTAJES =
  "La suma de los porcentajes de sus beneficiarios no suma 100, favor corregir y cancelar la edición.";

// En el formulario todo se maneja como texto; se convierte al guardar.
type Fila = {
  clave: number;
  idBeneficiario: number | null;
  nombre: string;
  idParentezco: string;
  porcentaje: string;
  fechaNacimiento: string;
  idTipoDocumento: string;
  valorDocumento: string;
  email: string;
  telefono1: string;
  telefono2: string;
};

type Errores = Partial<Record<keyof Fila, string>>;

type Props = {
  beneficiarios: Beneficiario[];
  catalogos: CatalogosBeneficiario;
  guardando: boolean;
  alGuardar: (beneficiarios: BeneficiarioEdicion[]) => void;
  alCancelar: () => void;
};

let siguienteClave = 1;

function filaDesdeBeneficiario(b: Beneficiario): Fila {
  return {
    clave: siguienteClave++,
    idBeneficiario: b.idBeneficiario,
    nombre: b.nombre,
    idParentezco: String(b.idParentezco),
    porcentaje: String(b.porcentaje),
    fechaNacimiento: b.fechaNacimiento,
    idTipoDocumento: String(b.idTipoDocumento),
    valorDocumento: b.valorDocumento,
    email: b.email,
    telefono1: b.telefono1,
    telefono2: b.telefono2,
  };
}

function filaVacia(): Fila {
  return {
    clave: siguienteClave++,
    idBeneficiario: null,
    nombre: "",
    idParentezco: "",
    porcentaje: "",
    fechaNacimiento: "",
    idTipoDocumento: "",
    valorDocumento: "",
    email: "",
    telefono1: "",
    telefono2: "",
  };
}

function hoyIso(): string {
  const hoy = new Date();
  const mes = String(hoy.getMonth() + 1).padStart(2, "0");
  const dia = String(hoy.getDate()).padStart(2, "0");
  return `${hoy.getFullYear()}-${mes}-${dia}`;
}

function porcentajeDe(fila: Fila): number {
  const valor = Number(fila.porcentaje);
  return Number.isInteger(valor) ? valor : 0;
}

// Mismas reglas que valida sp_GuardarBeneficiarios, para avisar antes de enviar.
function validarFila(fila: Fila, documentosRepetidos: Set<string>): Errores {
  const errores: Errores = {};
  const nombre = fila.nombre.trim();
  const documento = fila.valorDocumento.trim();
  const email = fila.email.trim();
  const porcentaje = Number(fila.porcentaje);

  if (!nombre) errores.nombre = "El nombre es obligatorio.";
  else if (nombre.length > 64) errores.nombre = "Máximo 64 caracteres.";

  if (!fila.idParentezco) errores.idParentezco = "Seleccione un parentesco.";

  if (fila.porcentaje.trim() === "" || !Number.isInteger(porcentaje))
    errores.porcentaje = "Debe ser un número entero.";
  else if (porcentaje < 1 || porcentaje > 100) errores.porcentaje = "Debe estar entre 1 y 100.";

  if (!fila.fechaNacimiento) errores.fechaNacimiento = "La fecha es obligatoria.";
  else if (fila.fechaNacimiento > hoyIso()) errores.fechaNacimiento = "No puede ser una fecha futura.";

  if (!fila.idTipoDocumento) errores.idTipoDocumento = "Seleccione un tipo de documento.";

  if (!documento) errores.valorDocumento = "El documento es obligatorio.";
  else if (!/^\d+$/.test(documento)) errores.valorDocumento = "Solo puede contener dígitos.";
  else if (documento.length > 32) errores.valorDocumento = "Máximo 32 dígitos.";
  else if (documentosRepetidos.has(documento))
    errores.valorDocumento = "Este documento ya está en otro beneficiario.";

  if (!email) errores.email = "El email es obligatorio.";
  else if (email.length > 100) errores.email = "Máximo 100 caracteres.";
  else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) errores.email = "El email no es válido.";

  for (const campo of ["telefono1", "telefono2"] as const) {
    const telefono = fila[campo].trim();
    if (!telefono) errores[campo] = "El teléfono es obligatorio.";
    else if (!/^\d+$/.test(telefono)) errores[campo] = "Solo puede contener dígitos.";
    else if (telefono.length > 20) errores[campo] = "Máximo 20 dígitos.";
  }

  return errores;
}

function EditorBeneficiarios({ beneficiarios, catalogos, guardando, alGuardar, alCancelar }: Props) {
  const [filas, setFilas] = useState<Fila[]>(() => beneficiarios.map(filaDesdeBeneficiario));
  // Los errores de cada campo se muestran después del primer intento de guardar.
  const [intentoGuardar, setIntentoGuardar] = useState(false);

  const suma = filas.reduce((total, fila) => total + porcentajeDe(fila), 0);
  const sumaCorrecta = filas.length > 0 && suma === 100;

  const conteoDocumentos = new Map<string, number>();
  for (const fila of filas) {
    const documento = fila.valorDocumento.trim();
    if (documento) conteoDocumentos.set(documento, (conteoDocumentos.get(documento) ?? 0) + 1);
  }
  const documentosRepetidos = new Set(
    [...conteoDocumentos].filter(([, cantidad]) => cantidad > 1).map(([documento]) => documento),
  );

  const errores = filas.map((fila) => validarFila(fila, documentosRepetidos));
  const hayErrores = errores.some((e) => Object.keys(e).length > 0);

  function cambiar(clave: number, campo: keyof Fila, valor: string) {
    setFilas((actuales) =>
      actuales.map((fila) => (fila.clave === clave ? { ...fila, [campo]: valor } : fila)),
    );
  }

  function agregar() {
    setFilas((actuales) => [...actuales, filaVacia()]);
  }

  function eliminar(clave: number) {
    setFilas((actuales) => actuales.filter((fila) => fila.clave !== clave));
  }

  function guardar() {
    setIntentoGuardar(true);
    if (hayErrores || !sumaCorrecta) return;

    alGuardar(
      filas.map((fila) => ({
        idBeneficiario: fila.idBeneficiario,
        nombre: fila.nombre.trim(),
        idParentezco: Number(fila.idParentezco),
        porcentaje: Number(fila.porcentaje),
        fechaNacimiento: fila.fechaNacimiento,
        idTipoDocumento: Number(fila.idTipoDocumento),
        valorDocumento: fila.valorDocumento.trim(),
        email: fila.email.trim(),
        telefono1: fila.telefono1.trim(),
        telefono2: fila.telefono2.trim(),
      })),
    );
  }

  function error(indice: number, campo: keyof Fila) {
    const mensaje = intentoGuardar ? errores[indice][campo] : undefined;
    return mensaje ? <span className="error-campo">{mensaje}</span> : null;
  }

  return (
    <div className="editor">
      {!sumaCorrecta && (
        <div className="alerta" role="alert">
          <strong>¡Atención!</strong> {ALERTA_PORCENTAJES}
        </div>
      )}

      <div className="editor-resumen">
        <span className={sumaCorrecta ? "suma correcta" : "suma incorrecta"}>
          Suma de porcentajes: {suma}%
        </span>
        <span className="conteo">
          {filas.length} de {MAXIMO_BENEFICIARIOS} beneficiarios
        </span>
      </div>

      {filas.length === 0 && (
        <p>No hay beneficiarios en la lista. Agregue al menos uno para poder guardar.</p>
      )}

      {filas.map((fila, indice) => (
        <fieldset className="beneficiario-form" key={fila.clave}>
          <legend>
            {fila.idBeneficiario === null ? "Nuevo beneficiario" : `Beneficiario ${indice + 1}`}
          </legend>

          <div className="campos">
            <label className="campo-ancho">
              Nombre
              <input
                value={fila.nombre}
                maxLength={64}
                onChange={(e) => cambiar(fila.clave, "nombre", e.target.value)}
              />
              {error(indice, "nombre")}
            </label>

            <label>
              Parentesco
              <select
                value={fila.idParentezco}
                onChange={(e) => cambiar(fila.clave, "idParentezco", e.target.value)}
              >
                <option value="">Seleccione...</option>
                {catalogos.parentescos.map((opcion) => (
                  <option key={opcion.id} value={opcion.id}>
                    {opcion.nombre}
                  </option>
                ))}
              </select>
              {error(indice, "idParentezco")}
            </label>

            <label>
              Porcentaje
              <input
                type="number"
                min={1}
                max={100}
                step={1}
                value={fila.porcentaje}
                onChange={(e) => cambiar(fila.clave, "porcentaje", e.target.value)}
              />
              {error(indice, "porcentaje")}
            </label>

            <label>
              Tipo de documento
              <select
                value={fila.idTipoDocumento}
                onChange={(e) => cambiar(fila.clave, "idTipoDocumento", e.target.value)}
              >
                <option value="">Seleccione...</option>
                {catalogos.tiposDocumento.map((opcion) => (
                  <option key={opcion.id} value={opcion.id}>
                    {opcion.nombre}
                  </option>
                ))}
              </select>
              {error(indice, "idTipoDocumento")}
            </label>

            <label>
              Número de documento
              <input
                inputMode="numeric"
                maxLength={32}
                value={fila.valorDocumento}
                onChange={(e) => cambiar(fila.clave, "valorDocumento", e.target.value)}
              />
              {error(indice, "valorDocumento")}
            </label>

            <label>
              Fecha de nacimiento
              <input
                type="date"
                max={hoyIso()}
                value={fila.fechaNacimiento}
                onChange={(e) => cambiar(fila.clave, "fechaNacimiento", e.target.value)}
              />
              {error(indice, "fechaNacimiento")}
            </label>

            <label>
              Email
              <input
                type="email"
                maxLength={100}
                value={fila.email}
                onChange={(e) => cambiar(fila.clave, "email", e.target.value)}
              />
              {error(indice, "email")}
            </label>

            <label>
              Teléfono 1
              <input
                inputMode="tel"
                maxLength={20}
                value={fila.telefono1}
                onChange={(e) => cambiar(fila.clave, "telefono1", e.target.value)}
              />
              {error(indice, "telefono1")}
            </label>

            <label>
              Teléfono 2
              <input
                inputMode="tel"
                maxLength={20}
                value={fila.telefono2}
                onChange={(e) => cambiar(fila.clave, "telefono2", e.target.value)}
              />
              {error(indice, "telefono2")}
            </label>
          </div>

          <button type="button" className="peligro" onClick={() => eliminar(fila.clave)}>
            Eliminar beneficiario
          </button>
        </fieldset>
      ))}

      <div className="editor-acciones">
        <button
          type="button"
          className="secundario-claro"
          onClick={agregar}
          disabled={filas.length >= MAXIMO_BENEFICIARIOS}
          title={
            filas.length >= MAXIMO_BENEFICIARIOS
              ? "Una cuenta no puede tener más de 3 beneficiarios."
              : undefined
          }
        >
          + Agregar beneficiario
        </button>

        <div className="editor-acciones-derecha">
          <button type="button" className="secundario-claro" onClick={alCancelar} disabled={guardando}>
            Cancelar edición
          </button>
          <button type="button" onClick={guardar} disabled={guardando || !sumaCorrecta}>
            {guardando ? "Guardando..." : "Guardar cambios"}
          </button>
        </div>
      </div>

      <p className="nota">
        Los cambios se aplican al presionar "Guardar cambios". Los beneficiarios eliminados se
        desactivan y dejan de aparecer en la lista.
      </p>
    </div>
  );
}

export default EditorBeneficiarios;
