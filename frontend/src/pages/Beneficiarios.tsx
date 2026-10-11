import { useEffect, useState } from "react";
import {
  ErrorSesion,
  guardarBeneficiarios,
  listarBeneficiarios,
  obtenerCatalogosBeneficiario,
  type Beneficiario,
  type BeneficiarioEdicion,
  type CatalogosBeneficiario,
  type Cuenta,
} from "../api";
import EditorBeneficiarios, { MAXIMO_BENEFICIARIOS } from "../components/EditorBeneficiarios";
import { formatearFecha } from "../formato";

type Props = {
  cuenta: Cuenta;
  alVolver: () => void;
  alExpirarSesion: () => void;
};

// Lista de los beneficiarios activos de una cuenta y su edición.
function Beneficiarios({ cuenta, alVolver, alExpirarSesion }: Props) {
  const [beneficiarios, setBeneficiarios] = useState<Beneficiario[] | null>(null);
  const [catalogos, setCatalogos] = useState<CatalogosBeneficiario | null>(null);
  const [editando, setEditando] = useState(false);
  const [guardando, setGuardando] = useState(false);
  const [error, setError] = useState("");
  const [exito, setExito] = useState("");

  function manejarError(e: unknown, mensajePorDefecto: string) {
    if (e instanceof ErrorSesion) alExpirarSesion();
    else setError(e instanceof Error ? e.message : mensajePorDefecto);
  }

  useEffect(() => {
    listarBeneficiarios(cuenta.numeroCuenta)
      .then(setBeneficiarios)
      .catch((e) => {
        if (e instanceof ErrorSesion) alExpirarSesion();
        else setError(e instanceof Error ? e.message : "No se pudieron cargar los beneficiarios.");
      });
  }, [cuenta.numeroCuenta, alExpirarSesion]);

  async function empezarEdicion() {
    setError("");
    setExito("");
    try {
      // Los catálogos se piden una sola vez, la primera vez que se edita.
      if (!catalogos) setCatalogos(await obtenerCatalogosBeneficiario());
      setEditando(true);
    } catch (e) {
      manejarError(e, "No se pudieron cargar los catálogos.");
    }
  }

  function cancelarEdicion() {
    setError("");
    setEditando(false);
  }

  async function guardar(lista: BeneficiarioEdicion[]) {
    setError("");
    setGuardando(true);
    try {
      setBeneficiarios(await guardarBeneficiarios(cuenta.numeroCuenta, lista));
      setEditando(false);
      setExito("Los beneficiarios se guardaron correctamente.");
    } catch (e) {
      manejarError(e, "No se pudieron guardar los beneficiarios.");
    } finally {
      setGuardando(false);
    }
  }

  return (
    <>
      <button className="volver" onClick={alVolver} disabled={guardando}>
        ← Volver a mis cuentas
      </button>

      <h1>{editando ? "Editar beneficiarios" : "Beneficiarios"}</h1>
      <p className="subtitulo">Cuenta {cuenta.numeroCuenta}</p>
      <p className="subtitulo">Dueño: {cuenta.nombreDueno}</p>

      {error && <p className="error">{error}</p>}
      {exito && <p className="exito">{exito}</p>}
      {!error && beneficiarios === null && <p>Cargando beneficiarios...</p>}

      {editando && beneficiarios && catalogos && (
        <EditorBeneficiarios
          beneficiarios={beneficiarios}
          catalogos={catalogos}
          guardando={guardando}
          alGuardar={guardar}
          alCancelar={cancelarEdicion}
        />
      )}

      {!editando && beneficiarios && (
        <>
          <div className="encabezado-lista">
            <p className="conteo">
              {beneficiarios.length} de {MAXIMO_BENEFICIARIOS} beneficiarios
            </p>
            <button onClick={empezarEdicion}>Editar beneficiarios</button>
          </div>

          {beneficiarios.length === 0 && <p>Esta cuenta no tiene beneficiarios activos.</p>}

          {beneficiarios.length > 0 && (
            <div className="tabla-contenedor">
              <table className="tabla">
                <thead>
                  <tr>
                    <th>Nombre</th>
                    <th>Parentesco</th>
                    <th>Porcentaje</th>
                    <th>Documento</th>
                    <th>Fecha de nacimiento</th>
                    <th>Email</th>
                    <th>Teléfonos</th>
                  </tr>
                </thead>
                <tbody>
                  {beneficiarios.map((beneficiario) => (
                    <tr key={beneficiario.idBeneficiario}>
                      <td>{beneficiario.nombre}</td>
                      <td>{beneficiario.parentesco}</td>
                      <td className="numero">{beneficiario.porcentaje}%</td>
                      <td>
                        {beneficiario.tipoDocumento}: {beneficiario.valorDocumento}
                      </td>
                      <td>{formatearFecha(beneficiario.fechaNacimiento)}</td>
                      <td>{beneficiario.email}</td>
                      <td>
                        {beneficiario.telefono1} / {beneficiario.telefono2}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </>
      )}
    </>
  );
}

export default Beneficiarios;
