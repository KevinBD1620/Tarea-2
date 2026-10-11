import { useEffect, useState } from "react";
import { ErrorSesion, listarBeneficiarios, type Beneficiario, type Cuenta } from "../api";
import { formatearFecha } from "../formato";

// Una cuenta puede tener como máximo 3 beneficiarios activos.
const MAXIMO_BENEFICIARIOS = 3;

type Props = {
  cuenta: Cuenta;
  alVolver: () => void;
  alExpirarSesion: () => void;
};

// Lista de los beneficiarios activos de una cuenta.
function Beneficiarios({ cuenta, alVolver, alExpirarSesion }: Props) {
  const [beneficiarios, setBeneficiarios] = useState<Beneficiario[] | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    listarBeneficiarios(cuenta.numeroCuenta)
      .then(setBeneficiarios)
      .catch((e) => {
        if (e instanceof ErrorSesion) alExpirarSesion();
        else setError(e instanceof Error ? e.message : "No se pudieron cargar los beneficiarios.");
      });
  }, [cuenta.numeroCuenta, alExpirarSesion]);

  return (
    <>
      <button className="volver" onClick={alVolver}>
        ← Volver a mis cuentas
      </button>

      <h1>Beneficiarios</h1>
      <p className="subtitulo">Cuenta {cuenta.numeroCuenta}</p>
      <p className="subtitulo">Dueño: {cuenta.nombreDueno}</p>

      {error && <p className="error">{error}</p>}
      {!error && beneficiarios === null && <p>Cargando beneficiarios...</p>}
      {beneficiarios?.length === 0 && <p>Esta cuenta no tiene beneficiarios activos.</p>}

      {beneficiarios && beneficiarios.length > 0 && (
        <>
          <p className="conteo">
            {beneficiarios.length} de {MAXIMO_BENEFICIARIOS} beneficiarios
          </p>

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
        </>
      )}
    </>
  );
}

export default Beneficiarios;
