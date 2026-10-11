import { useEffect, useState } from "react";
import { ErrorSesion, listarCuentas, type Cuenta, type Usuario } from "../api";
import { formatearFecha, formatearMonto } from "../formato";

type Props = {
  usuario: Usuario;
  alVerEstados: (cuenta: Cuenta) => void;
  alVerBeneficiarios: (cuenta: Cuenta) => void;
  alExpirarSesion: () => void;
};

// Dashboard: muestra las cuentas que el usuario puede ver.
function Inicio({ usuario, alVerEstados, alVerBeneficiarios, alExpirarSesion }: Props) {
  const [cuentas, setCuentas] = useState<Cuenta[] | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    listarCuentas()
      .then(setCuentas)
      .catch((e) => {
        if (e instanceof ErrorSesion) alExpirarSesion();
        else setError(e instanceof Error ? e.message : "No se pudieron cargar las cuentas.");
      });
  }, [alExpirarSesion]);

  return (
    <>
      <h1>Bienvenido, {usuario.nombreUsuario}</h1>
      <p className="subtitulo">Seleccione una cuenta para ver su información.</p>

      {error && <p className="error">{error}</p>}
      {!error && cuentas === null && <p>Cargando cuentas...</p>}
      {cuentas?.length === 0 && <p>No tiene cuentas asociadas a su usuario.</p>}

      <div className="cuentas">
        {cuentas?.map((cuenta) => (
          <article className="fila-cuenta" key={cuenta.numeroCuenta}>
            <div className="fila-cuenta-principal">
              <div className="fila-cuenta-titulo">
                <span className="numero-cuenta">Cuenta {cuenta.numeroCuenta}</span>
                <span className="etiqueta">{cuenta.tipoCuenta}</span>
              </div>
              <span className="fila-cuenta-detalle">
                {cuenta.nombreDueno} · {cuenta.moneda} · Apertura{" "}
                {formatearFecha(cuenta.fechaCreacion)}
              </span>
            </div>

            <div className="fila-cuenta-saldo">
              <span className="fila-cuenta-rotulo">Saldo</span>
              <span className="saldo">{formatearMonto(cuenta.saldo, cuenta.simboloMoneda)}</span>
            </div>

            <div className="fila-cuenta-acciones">
              <button onClick={() => alVerEstados(cuenta)}>Ver estados de cuenta</button>
              <button onClick={() => alVerBeneficiarios(cuenta)}>Beneficiarios</button>
            </div>
          </article>
        ))}
      </div>
    </>
  );
}

export default Inicio;
