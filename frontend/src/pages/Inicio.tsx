import { useState } from "react";
import { logout, type Usuario } from "../api";

type Props = {
  usuario: Usuario;
  alSalir: () => void;
};

function Inicio({ usuario, alSalir }: Props) {
  const [saliendo, setSaliendo] = useState(false);

  async function salir() {
    setSaliendo(true);
    try {
      await logout();
    } catch {
      // Aunque falle el registro en bitácora, la sesión local se cierra.
    }
    alSalir();
  }

  return (
    <div className="pagina">
      <header className="barra">
        <span className="marca">Cuenta de Ahorros</span>
        <div className="barra-derecha">
          <span>
            {usuario.nombreUsuario}
            {usuario.esAdministrador && " (administrador)"}
          </span>
          <button className="secundario" onClick={salir} disabled={saliendo}>
            {saliendo ? "Saliendo..." : "Cerrar sesión"}
          </button>
        </div>
      </header>

      <main className="contenido">
        <h1>Bienvenido, {usuario.nombreUsuario}</h1>
        <p>Desde aquí podrá consultar sus estados de cuenta y editar sus beneficiarios.</p>
      </main>
    </div>
  );
}

export default Inicio;
