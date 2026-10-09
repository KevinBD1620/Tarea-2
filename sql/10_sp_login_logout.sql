-- Registra únicamente logins exitosos, como solicita el PDF.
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
