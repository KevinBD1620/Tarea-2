// Cliente para hablar con el backend. Vite redirige /api al puerto 8000.

export type Usuario = {
  idUsuario: number;
  nombreUsuario: string;
  esAdministrador: boolean;
};

const CLAVE_TOKEN = "tp2_token";

export class ErrorSesion extends Error {}

export function obtenerToken(): string | null {
  return sessionStorage.getItem(CLAVE_TOKEN);
}

function guardarToken(token: string | null) {
  if (token) sessionStorage.setItem(CLAVE_TOKEN, token);
  else sessionStorage.removeItem(CLAVE_TOKEN);
}

async function pedir<T>(ruta: string, opciones: RequestInit = {}): Promise<T> {
  const token = obtenerToken();
  const respuesta = await fetch(ruta, {
    ...opciones,
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...opciones.headers,
    },
  });

  const cuerpo = await respuesta.json().catch(() => null);

  if (respuesta.status === 401 && token) {
    guardarToken(null);
    throw new ErrorSesion(cuerpo?.detail ?? "La sesión expiró.");
  }
  if (!respuesta.ok) {
    throw new Error(cuerpo?.detail ?? "No se pudo completar la solicitud.");
  }
  return cuerpo as T;
}

export async function login(usuario: string, clave: string): Promise<Usuario> {
  const datos = await pedir<{ token: string; usuario: Usuario }>("/api/auth/login", {
    method: "POST",
    body: JSON.stringify({ usuario, clave }),
  });
  guardarToken(datos.token);
  return datos.usuario;
}

export async function logout(): Promise<void> {
  try {
    await pedir("/api/auth/logout", { method: "POST" });
  } finally {
    guardarToken(null);
  }
}

export function usuarioActual(): Promise<Usuario> {
  return pedir<Usuario>("/api/auth/yo");
}

export type Cuenta = {
  numeroCuenta: string;
  tipoCuenta: string;
  moneda: string;
  simboloMoneda: string;
  saldo: number;
  fechaCreacion: string;
  nombreDueno: string;
};

export type EstadoCuenta = {
  id: number;
  fechaEmision: string;
  saldoInicial: number;
  saldoFinal: number;
  saldoMinimo: number;
  interesesAcumulados: number;
  cantRetiros: number;
  cantDepositos: number;
  cantSinpeEntrantes: number;
  cantSinpeSalientes: number;
};

export function listarCuentas(): Promise<Cuenta[]> {
  return pedir<Cuenta[]>("/api/cuentas");
}

export function consultarEstadosCuenta(numeroCuenta: string): Promise<EstadoCuenta[]> {
  return pedir<EstadoCuenta[]>(`/api/cuentas/${encodeURIComponent(numeroCuenta)}/estados`);
}

export type Beneficiario = {
  idBeneficiario: number;
  nombre: string;
  idParentezco: number;
  parentesco: string;
  porcentaje: number;
  fechaNacimiento: string;
  idTipoDocumento: number;
  tipoDocumento: string;
  valorDocumento: string;
  email: string;
  telefono1: string;
  telefono2: string;
};

export function listarBeneficiarios(numeroCuenta: string): Promise<Beneficiario[]> {
  return pedir<Beneficiario[]>(`/api/cuentas/${encodeURIComponent(numeroCuenta)}/beneficiarios`);
}
