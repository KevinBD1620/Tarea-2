import { useState, type FormEvent } from "react";
import { login, type Usuario } from "../api";

type Props = {
  alIngresar: (usuario: Usuario) => void;
};

function Login({ alIngresar }: Props) {
  const [usuario, setUsuario] = useState("");
  const [clave, setClave] = useState("");
  const [error, setError] = useState("");
  const [cargando, setCargando] = useState(false);

  async function enviar(evento: FormEvent) {
    evento.preventDefault();
    setError("");

    if (!usuario.trim() || !clave) {
      setError("Debe indicar usuario y contraseña.");
      return;
    }

    setCargando(true);
    try {
      alIngresar(await login(usuario, clave));
    } catch (e) {
      setError(e instanceof Error ? e.message : "No se pudo ingresar.");
    } finally {
      setCargando(false);
    }
  }

  //Diseño de la pagina
  return (
    <div className="pantalla">
      <form className="tarjeta" onSubmit={enviar}>
        <h1><center>Cuenta de Ahorros</center></h1>
        <p className="subtitulo"><center>Ingrese con su usuario y contraseña</center></p>

        <label>
          <center>Usuario</center>
          <input
            value={usuario}
            onChange={(e) => setUsuario(e.target.value)}
            autoComplete="username"
            autoFocus
          />
        </label>

        <label>
          <center>Contraseña</center>
          <input
            type="password"
            value={clave}
            onChange={(e) => setClave(e.target.value)}
            autoComplete="current-password"
          />
        </label>

        {error && <p className="error">{error}</p>}

        <button type="submit" disabled={cargando}>
          {cargando ? "Ingresando..." : "Ingresar"}
        </button>
      </form>
    </div>
  );
}

export default Login;
