-- Procedimiento sp_Logout.
USE [CuentaAhorrosDB];
GO

CREATE OR ALTER PROCEDURE dbo.sp_Logout
    @inIdUsuario INT,
    @inIP        VARCHAR(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Id=@inIdUsuario)
        THROW 50302, 'El usuario indicado no existe.', 1;

    DECLARE @idTipoOperacion INT;
    SELECT @idTipoOperacion=Id FROM dbo.TipoOperacion WHERE Nombre='Logout';
    IF @idTipoOperacion IS NULL
        THROW 50303, 'Falta el tipo de operación Logout en TipoOperacion.', 1;

    INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora)
    VALUES (@inIdUsuario,@idTipoOperacion,@inIP,GETDATE());
END;
GO

