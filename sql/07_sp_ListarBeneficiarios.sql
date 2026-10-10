-- Procedimiento sp_ListarBeneficiarios.
USE [CuentaAhorrosDB];
GO
CREATE OR ALTER PROCEDURE dbo.sp_ListarBeneficiarios
    @inNumeroCuenta VARCHAR(20),
    @inIdUsuario    INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NULLIF(LTRIM(RTRIM(@inNumeroCuenta)), '') IS NULL
        THROW 50200, 'Debe indicar el número de cuenta.', 1;

    DECLARE @idCuenta INT, @esAdministrador BIT;

    SELECT @idCuenta = c.Id
    FROM dbo.Cuenta AS c
    WHERE c.NumeroCuenta = @inNumeroCuenta;

    IF @idCuenta IS NULL
        THROW 50201, 'La cuenta indicada no existe.', 1;

    SELECT @esAdministrador = u.EsAdministrador
    FROM dbo.Usuario AS u
    WHERE u.Id = @inIdUsuario;

    IF @esAdministrador IS NULL
        THROW 50202, 'El usuario indicado no existe.', 1;

    IF @esAdministrador = 0 AND NOT EXISTS
    (
        SELECT 1
        FROM dbo.UsuarioPuedeVer AS uv
        WHERE uv.IdUsuario = @inIdUsuario
          AND uv.IdCuenta = @idCuenta
    )
        THROW 50203, 'El usuario no tiene acceso a esta cuenta.', 1;

    SELECT
        b.Id AS IdBeneficiario,
        p.Nombre,
        parentesco.Nombre AS Parentesco,
        b.IdParentezco,
        b.Porcentaje,
        p.FechaNacimiento,
        tipoDoc.Nombre AS TipoDocumento,
        p.IdTipoDocuIdentidad,
        p.ValorDocumentoIdentidad,
        p.Email,
        p.Telefono1,
        p.Telefono2,
        b.Activo,
        b.FechaDesactivacion
    FROM dbo.Beneficiario AS b
    INNER JOIN dbo.Persona AS p ON p.Id = b.IdPersona
    INNER JOIN dbo.Parentezco AS parentesco ON parentesco.Id = b.IdParentezco
    INNER JOIN dbo.TipoDocuIdentidad AS tipoDoc ON tipoDoc.Id = p.IdTipoDocuIdentidad
    WHERE b.IdCuenta = @idCuenta
      AND b.Activo = 1
    ORDER BY b.Id;
END;
GO

