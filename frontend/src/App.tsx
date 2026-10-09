import { useEffect, useState } from "react";
import { obtenerToken, usuarioActual, type Usuario } from "./api";
import Inicio from "./pages/Inicio";
import Login from "./pages/Login";

function App() {
  const [usuario, setUsuario] = useState<Usuario | null>(null);
  // Si ya hay un token guardado, se valida con el backend antes de mostrar algo.
  const [verificando, setVerificando] = useState(() => obtenerToken() !== null);

  useEffect(() => {
    if (!verificando) return;
    usuarioActual()
      .then(setUsuario)
      .catch(() => setUsuario(null))
      .finally(() => setVerificando(false));
  }, [verificando]);

  if (verificando) {
    return (
      <div className="pantalla">
        <p>Cargando...</p>
      </div>
    );
  }

  if (!usuario) {
    return <Login alIngresar={setUsuario} />;
  }

  return <Inicio usuario={usuario} alSalir={() => setUsuario(null)} />;
}

export default App;
