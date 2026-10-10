// Funciones para mostrar montos y fechas con el formato de Costa Rica.

const formatoMonto = new Intl.NumberFormat("es-CR", {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});

export function formatearMonto(monto: number, simbolo = ""): string {
  return `${simbolo}${formatoMonto.format(monto)}`;
}

// Las fechas llegan como "AAAA-MM-DD"; se arman a mano para que la zona
// horaria del navegador no corra el día.
export function formatearFecha(fechaIso: string): string {
  const [anio, mes, dia] = fechaIso.split("-");
  return `${dia}/${mes}/${anio}`;
}
