-- Devuelve las cuentas que puede ver un usuario para el dashboard del sitio.
USE [CuentaAhorrosDB];
GO
CREATE OR ALTER PROCEDURE dbo.sp_ListarCuentasUsuario
    @inIdUsuario INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @esAdministrador BIT;

    SELECT @esAdministrador = u.EsAdministrador
    FROM dbo.Usuario AS u
    WHERE u.Id = @inIdUsuario;

    IF @esAdministrador IS NULL
        THROW 50400, 'El usuario indicado no existe.', 1;

    SELECT
        c.NumeroCuenta,
        tc.Nombre AS TipoCuenta,
        m.Nombre AS Moneda,
        m.Simbolo AS SimboloMoneda,
        c.Saldo,
        c.FechaCreacion,
        p.Nombre AS NombreDueno
    FROM dbo.Cuenta AS c
    INNER JOIN dbo.TipoCuentaAhorro AS tc ON tc.Id = c.IdTipoCuentaAhorro
    INNER JOIN dbo.TipoMoneda AS m ON m.Id = tc.IdTipoMoneda
    INNER JOIN dbo.Persona AS p ON p.Id = c.IdPersonaDueno
    WHERE @esAdministrador = 1
       OR EXISTS
       (
           SELECT 1
           FROM dbo.UsuarioPuedeVer AS uv
           WHERE uv.IdUsuario = @inIdUsuario
             AND uv.IdCuenta = c.Id
       )
    ORDER BY c.NumeroCuenta;
END;
GO
