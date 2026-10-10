-- Procedimiento sp_Login.
USE [CuentaAhorrosDB];
GO
CREATE OR ALTER PROCEDURE dbo.sp_Login
    @inNombreUsuario VARCHAR(30),
    @inClave         VARCHAR(50),
    @inIP            VARCHAR(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @idUsuario INT, @esAdministrador BIT, @idTipoOperacion INT;

    SELECT @idUsuario=Id, @esAdministrador=EsAdministrador
    FROM dbo.Usuario
    WHERE NombreUsuario=@inNombreUsuario AND Clave=@inClave;

    IF @idUsuario IS NULL
        THROW 50300, 'Nombre de usuario o clave incorrectos.', 1;

    SELECT @idTipoOperacion=Id FROM dbo.TipoOperacion WHERE Nombre='Login';
    IF @idTipoOperacion IS NULL
        THROW 50301, 'Falta el tipo de operación Login en TipoOperacion.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora)
        VALUES (@idUsuario,@idTipoOperacion,@inIP,GETDATE());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT Id AS IdUsuario, NombreUsuario, EsAdministrador
    FROM dbo.Usuario WHERE Id=@idUsuario;
END;
GO

