import { useState, type ReactNode } from "react";
import { logout, type Usuario } from "../api";

type Props = {
  usuario: Usuario;
  alSalir: () => void;
  children: ReactNode;
};

// Barra superior con el usuario y el botón de cerrar sesión, común a todas las páginas.
function Layout({ usuario, alSalir, children }: Props) {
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

      <main className="contenido">{children}</main>
    </div>
  );
}

export default Layout;
