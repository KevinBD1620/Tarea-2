-- Devuelve los catálogos que usa el formulario de beneficiarios.
USE [CuentaAhorrosDB];
GO
CREATE OR ALTER PROCEDURE dbo.sp_ListarCatalogosBeneficiario
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        'Parentezco' AS Catalogo,
        p.Id,
        p.Nombre
    FROM dbo.Parentezco AS p

    UNION ALL

    SELECT
        'TipoDocumento' AS Catalogo,
        t.Id,
        t.Nombre
    FROM dbo.TipoDocuIdentidad AS t

    ORDER BY Catalogo, Id;
END;
GO
