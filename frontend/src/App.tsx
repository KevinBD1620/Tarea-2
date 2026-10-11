import { useCallback, useEffect, useState } from "react";
import { obtenerToken, usuarioActual, type Cuenta, type Usuario } from "./api";
import Layout from "./components/Layout";
import Beneficiarios from "./pages/Beneficiarios";
import EstadosCuenta from "./pages/EstadosCuenta";
import Inicio from "./pages/Inicio";
import Login from "./pages/Login";

// Página que se muestra dentro del sitio una vez iniciada la sesión.
type Vista =
  | { pagina: "inicio" }
  | { pagina: "estados"; cuenta: Cuenta }
  | { pagina: "beneficiarios"; cuenta: Cuenta };

function App() {
  const [usuario, setUsuario] = useState<Usuario | null>(null);
  const [vista, setVista] = useState<Vista>({ pagina: "inicio" });
  // Si ya hay un token guardado, se valida con el backend antes de mostrar algo.
  const [verificando, setVerificando] = useState(() => obtenerToken() !== null);

  useEffect(() => {
    if (!verificando) return;
    usuarioActual()
      .then(setUsuario)
      .catch(() => setUsuario(null))
      .finally(() => setVerificando(false));
  }, [verificando]);

  const cerrarSesion = useCallback(() => {
    setUsuario(null);
    setVista({ pagina: "inicio" });
  }, []);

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

  return (
    <Layout usuario={usuario} alSalir={cerrarSesion}>
      {vista.pagina === "inicio" && (
        <Inicio
          usuario={usuario}
          alVerEstados={(cuenta) => setVista({ pagina: "estados", cuenta })}
          alVerBeneficiarios={(cuenta) => setVista({ pagina: "beneficiarios", cuenta })}
          alExpirarSesion={cerrarSesion}
        />
      )}
      {vista.pagina === "beneficiarios" && (
        <Beneficiarios
          cuenta={vista.cuenta}
          alVolver={() => setVista({ pagina: "inicio" })}
          alExpirarSesion={cerrarSesion}
        />
      )}
      {vista.pagina === "estados" && (
        <EstadosCuenta
          cuenta={vista.cuenta}
          alVolver={() => setVista({ pagina: "inicio" })}
          alExpirarSesion={cerrarSesion}
        />
      )}
    </Layout>
  );
}

export default App;
