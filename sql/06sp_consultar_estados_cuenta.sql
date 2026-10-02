-- 06_sp_consultar_estados_cuenta.sql
-- Devuelve los últimos 8 estados de cuenta de una cuenta, más reciente primero.
-- Valida que el usuario tenga acceso a la cuenta (o sea administrador).
-- Registra la consulta en la bitácora

CREATE OR ALTER PROCEDURE dbo.sp_ConsultarEstadosCuenta
    @inNumeroCuenta VARCHAR(20),
    @inIdUsuario    INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        DECLARE @idCuenta           INT;
        DECLARE @flagEsAdministrador BIT;
        DECLARE @idTipoOperacion   INT;

        -- Resolver la cuenta por su llave alterna (NumeroCuenta)
        SELECT @idCuenta = c.Id
        FROM dbo.Cuenta AS c
        WHERE c.NumeroCuenta = @inNumeroCuenta;

        IF @idCuenta IS NULL
        BEGIN
            RAISERROR('La cuenta %s no existe.', 16, 1, @inNumeroCuenta);
            RETURN;
        END

        -- Verificar si el usuario es administrador
        SELECT @flagEsAdministrador = u.EsAdministrador
        FROM dbo.Usuario AS u
        WHERE u.Id = @inIdUsuario;

        -- Si no es administrador, debe tener acceso explícito a la cuenta
        IF @flagEsAdministrador = 0
        BEGIN
            IF NOT EXISTS (
                SELECT 1
                FROM dbo.UsuarioPuedeVer AS uv
                WHERE uv.IdUsuario = @inIdUsuario
                    AND uv.IdCuenta = @idCuenta
            )
            BEGIN
                RAISERROR('El usuario no tiene acceso a esta cuenta.', 16, 1);
                RETURN;
            END
        END

        -- Registrar la consulta en la bitácora
        SELECT @idTipoOperacion = t.Id
        FROM dbo.TipoOperacion AS t
        WHERE t.Nombre = 'Consultar estado de cuenta';

        INSERT INTO dbo.BitacoraEvento (IdUsuario, IdTipoOperacion, FechaHora)
        VALUES (@inIdUsuario, @idTipoOperacion, GETDATE());

        -- Últimos 8 estados de cuenta, el más reciente primero
        SELECT TOP (8)
            ec.Id,
            ec.FechaFin AS FechaEmision,
            ec.SaldoInicial,
            ec.SaldoFinal,
            ec.InteresesAcumulados,
            ec.CantRetiros,
            ec.CantDepositos
        FROM dbo.EstadoCuenta AS ec
        WHERE ec.IdCuenta = @idCuenta
        ORDER BY ec.FechaFin DESC;

    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage  NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorSeverity INT           = ERROR_SEVERITY();
        DECLARE @ErrorState    INT           = ERROR_STATE();
        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
    END CATCH
END
GO