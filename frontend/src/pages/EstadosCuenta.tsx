import { useEffect, useState } from "react";
import { consultarEstadosCuenta, ErrorSesion, type Cuenta, type EstadoCuenta } from "../api";
import { formatearFecha, formatearMonto } from "../formato";

type Props = {
  cuenta: Cuenta;
  alVolver: () => void;
  alExpirarSesion: () => void;
};

// Lista de los últimos 8 estados de cuenta, del más reciente al más antiguo.
function EstadosCuenta({ cuenta, alVolver, alExpirarSesion }: Props) {
  const [estados, setEstados] = useState<EstadoCuenta[] | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    consultarEstadosCuenta(cuenta.numeroCuenta)
      .then(setEstados)
      .catch((e) => {
        if (e instanceof ErrorSesion) alExpirarSesion();
        else setError(e instanceof Error ? e.message : "No se pudieron cargar los estados de cuenta.");
      });
  }, [cuenta.numeroCuenta, alExpirarSesion]);

  const monto = (valor: number) => formatearMonto(valor, cuenta.simboloMoneda);

  return (
    <>
      <button className="volver" onClick={alVolver}>
        ← Volver a mis cuentas
      </button>

      <h1>Estados de cuenta</h1>
      <p className="subtitulo">
        Cuenta {cuenta.numeroCuenta} 
      </p>
      <p className="subtitulo">
        Mi rol: {cuenta.tipoCuenta}
      </p>
      <p className="subtitulo">
        Dueño: {cuenta.nombreDueno}
      </p>

      {error && <p className="error">{error}</p>}
      {!error && estados === null && <p>Cargando estados de cuenta...</p>}
      {estados?.length === 0 && <p>Esta cuenta todavía no tiene estados de cuenta.</p>}

      {estados && estados.length > 0 && (
        <div className="tabla-contenedor">
          <table className="tabla">
            <thead>
              <tr>
                <th>Fecha</th>
                <th>Saldo inicial</th>
                <th>Saldo final</th>
                <th>Saldo mínimo</th>
                <th>Intereses</th>
                <th>Retiros</th>
                <th>Depósitos</th>
                <th>SINPE entrantes</th>
                <th>SINPE salientes</th>
              </tr>
            </thead>
            <tbody>
              {estados.map((estado) => (
                // Cliqueable a propósito: en la TP3 mostrará los movimientos del mes.
                <tr
                  key={estado.id}
                  className="fila-cliqueable"
                  onClick={() => {}}
                >
                  <td>{formatearFecha(estado.fechaEmision)}</td>
                  <td className="numero">{monto(estado.saldoInicial)}</td>
                  <td className="numero">{monto(estado.saldoFinal)}</td>
                  <td className="numero">{monto(estado.saldoMinimo)}</td>
                  <td className="numero">{monto(estado.interesesAcumulados)}</td>
                  <td className="numero">{estado.cantRetiros}</td>
                  <td className="numero">{estado.cantDepositos}</td>
                  <td className="numero">{estado.cantSinpeEntrantes}</td>
                  <td className="numero">{estado.cantSinpeSalientes}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </>
  );
}

export default EstadosCuenta;
