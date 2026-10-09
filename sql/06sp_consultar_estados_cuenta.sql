-- Devuelve los últimos 8 estados de cuenta y registra la consulta.
-- El usuario administrador puede consultar cualquier cuenta; los clientes
-- requieren una fila en UsuarioPuedeVer.
CREATE OR ALTER PROCEDURE dbo.sp_ConsultarEstadosCuenta
    @inNumeroCuenta VARCHAR(20),
    @inIdUsuario    INT,
    @inIP            VARCHAR(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @idCuenta INT,
            @esAdministrador BIT,
            @idTipoOperacion INT;

    IF NULLIF(LTRIM(RTRIM(@inNumeroCuenta)), '') IS NULL
        THROW 50001, 'Debe indicar el número de cuenta.', 1;

    SELECT @idCuenta = c.Id
    FROM dbo.Cuenta AS c
    WHERE c.NumeroCuenta = @inNumeroCuenta;

    IF @idCuenta IS NULL
        THROW 50002, 'La cuenta indicada no existe.', 1;

    SELECT @esAdministrador = u.EsAdministrador
    FROM dbo.Usuario AS u
    WHERE u.Id = @inIdUsuario;

    IF @esAdministrador IS NULL
        THROW 50003, 'El usuario indicado no existe.', 1;

    IF @esAdministrador = 0 AND NOT EXISTS
    (
        SELECT 1 FROM dbo.UsuarioPuedeVer AS uv
        WHERE uv.IdUsuario = @inIdUsuario AND uv.IdCuenta = @idCuenta
    )
        THROW 50004, 'El usuario no tiene acceso a esta cuenta.', 1;

    SELECT @idTipoOperacion = t.Id
    FROM dbo.TipoOperacion AS t
    WHERE t.Nombre = 'Consultar estado de cuenta';

    IF @idTipoOperacion IS NULL
        THROW 50005, 'Falta el tipo de operación "Consultar estado de cuenta" en TipoOperacion.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.BitacoraEvento (IdUsuario, IdTipoOperacion, IP, FechaHora)
        VALUES (@inIdUsuario, @idTipoOperacion, @inIP, GETDATE());

        SELECT TOP (8)
            ec.Id,
            ec.FechaFin AS FechaEmision,
            ec.SaldoInicial,
            ec.SaldoFinal,
            ec.SaldoMinimo,
            ec.InteresesAcumulados,
            ec.CantRetiros,
            ec.CantDepositos,
            ec.CantSinpeEntrantes,
            ec.CantSinpeSalientes
        FROM dbo.EstadoCuenta AS ec
        WHERE ec.IdCuenta = @idCuenta
        ORDER BY ec.FechaFin DESC, ec.Id DESC;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
