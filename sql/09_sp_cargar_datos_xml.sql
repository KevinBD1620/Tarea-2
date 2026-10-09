-- Carga datos de prueba recibidos desde los dos XML del proyecto.
-- La aplicación/cliente envía el contenido XML como parámetros; SQL Server
-- (incluido Azure SQL) no intenta leer rutas locales del equipo.
-- El procedimiento es repetible: usa las llaves alternas para no duplicar filas.
CREATE OR ALTER PROCEDURE dbo.sp_CargarDatosDesdeXML
    @inCatalogosXml   XML,
    @inNoCatalogosXml XML
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @inCatalogosXml IS NULL OR @inCatalogosXml.exist('/Catalogos') <> 1
        THROW 50200, 'El XML de catálogos debe tener el nodo raíz <Catalogos>.', 1;
    IF @inNoCatalogosXml IS NULL OR @inNoCatalogosXml.exist('/NoCatalogos') <> 1
        THROW 50201, 'El XML de entidades debe tener el nodo raíz <NoCatalogos>.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT dbo.TipoDocuIdentidad (Id, Nombre)
        SELECT N.value('(@Id)[1]', 'INT'), N.value('(@Nombre)[1]', 'VARCHAR(30)')
        FROM @inCatalogosXml.nodes('/Catalogos/Tipo_Doc/TipoDocuIdentidad') AS X(N)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TipoDocuIdentidad t
                          WHERE t.Id=N.value('(@Id)[1]', 'INT'));

        INSERT dbo.TipoMoneda (Id, Nombre, Simbolo)
        SELECT N.value('(@Id)[1]', 'INT'), N.value('(@Nombre)[1]', 'VARCHAR(20)'),
               N.value('(@Simbolo)[1]', 'NVARCHAR(3)')
        FROM @inCatalogosXml.nodes('/Catalogos/Tipo_Moneda/TipoMoneda') AS X(N)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TipoMoneda t
                          WHERE t.Id=N.value('(@Id)[1]', 'INT'));

        INSERT dbo.Parentezco (Id, Nombre)
        SELECT N.value('(@Id)[1]', 'INT'), N.value('(@Nombre)[1]', 'VARCHAR(20)')
        FROM @inCatalogosXml.nodes('/Catalogos/Parentezcos/Parentezco') AS X(N)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Parentezco p
                          WHERE p.Id=N.value('(@Id)[1]', 'INT'));

        INSERT dbo.TipoOperacion (Id, Nombre)
        SELECT N.value('(@id)[1]', 'INT'), N.value('(@nombre)[1]', 'VARCHAR(50)')
        FROM @inCatalogosXml.nodes('/Catalogos/TipoOperacionesBitacora/TipoOperacion') AS X(N)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TipoOperacion t
                          WHERE t.Id=N.value('(@id)[1]', 'INT'));

        -- Se conserva CargoAnual tal como viene en el XML. El archivo no trae
        -- el valor separado de CargoServicioMensual, por eso queda NULL.
        -- El XML no proporciona los dos importes SINPE; se guardan como NULL
        -- para distinguir un dato faltante de un límite o cargo igual a 0.
        INSERT dbo.TipoCuentaAhorro
        (
            Id, Nombre, IdTipoMoneda, SaldoMinimo, MultaSaldoMin,
            CargoServicioMensual, CargoAnual, NumRetirosHumano, NumRetirosAutomatico,
            ComisionHumano, ComisionAutomatico, MontoMaximoSinpeDiario,
            ComisionSinpeExceso, TasaInteresMensual
        )
        SELECT N.value('(@Id)[1]', 'INT'),
               N.value('(@Nombre)[1]', 'VARCHAR(30)'),
               N.value('(@IdTipoMoneda)[1]', 'INT'),
               N.value('(@SaldoMinimo)[1]', 'MONEY'),
               N.value('(@MultaSaldoMin)[1]', 'MONEY'),
               NULL, N.value('(@CargoAnual)[1]', 'MONEY'),
               N.value('(@NumRetirosHumano)[1]', 'INT'),
               N.value('(@NumRetirosAutomatico)[1]', 'INT'),
               N.value('(@comisionHumano)[1]', 'MONEY'),
               N.value('(@comisionAutomatico)[1]', 'MONEY'),
               NULL, NULL, N.value('(@interes)[1]', 'DECIMAL(5,2)')
        FROM @inCatalogosXml.nodes('/Catalogos/Tipo_Cuenta_Ahorros/TipoCuentaAhorro') AS X(N)
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TipoCuentaAhorro t
                          WHERE t.Id=N.value('(@Id)[1]', 'INT'));

        INSERT dbo.Persona
        (IdTipoDocuIdentidad, ValorDocumentoIdentidad, Nombre, FechaNacimiento,
         Email, Telefono1, Telefono2)
        SELECT N.value('(@TipoDocuIdentidad)[1]', 'INT'),
               N.value('(@ValorDocumentoIdentidad)[1]', 'VARCHAR(32)'),
               N.value('(@Nombre)[1]', 'VARCHAR(64)'),
               N.value('(@FechaNacimiento)[1]', 'DATE'),
               N.value('(@Email)[1]', 'VARCHAR(100)'),
               N.value('(@telefono1)[1]', 'VARCHAR(20)'),
               N.value('(@telefono2)[1]', 'VARCHAR(20)')
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Personas/Persona') AS X(N)
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.Persona p
            WHERE p.ValorDocumentoIdentidad=N.value('(@ValorDocumentoIdentidad)[1]', 'VARCHAR(32)')
        );

        INSERT dbo.Cuenta (NumeroCuenta, IdPersonaDueno, IdTipoCuentaAhorro, FechaCreacion, Saldo)
        SELECT N.value('(@NumeroCuenta)[1]', 'VARCHAR(20)'),
               p.Id,
               N.value('(@TipoCuentaId)[1]', 'INT'),
               N.value('(@FechaCreacion)[1]', 'DATE'),
               N.value('(@Saldo)[1]', 'MONEY')
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Cuentas/Cuenta') AS X(N)
        JOIN dbo.Persona p
          ON p.ValorDocumentoIdentidad=N.value('(@ValorDocumentoIdentidadDelCliente)[1]', 'VARCHAR(32)')
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.Cuenta c
            WHERE c.NumeroCuenta=N.value('(@NumeroCuenta)[1]', 'VARCHAR(20)')
        );

        INSERT dbo.Beneficiario (IdCuenta, IdPersona, IdParentezco, Porcentaje)
        SELECT c.Id, p.Id,
               N.value('(@IdParentezco)[1]', 'INT'),
               N.value('(@Porcentaje)[1]', 'INT')
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Beneficiarios/Beneficiario') AS X(N)
        JOIN dbo.Cuenta c
          ON c.NumeroCuenta=N.value('(@NumeroCuenta)[1]', 'VARCHAR(20)')
        JOIN dbo.Persona p
          ON p.ValorDocumentoIdentidad=N.value('(@ValorDocumentoIdentidadBeneficiario)[1]', 'VARCHAR(32)')
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.Beneficiario b
            WHERE b.IdCuenta=c.Id AND b.IdPersona=p.Id AND b.Activo=1
        );

        INSERT dbo.EstadoCuenta
        (
            IdCuenta, FechaInicio, FechaFin, SaldoInicial, SaldoFinal,
            SaldoMinimo, InteresesAcumulados, CantRetiros, CantDepositos,
            CantSinpeEntrantes, CantSinpeSalientes
        )
        SELECT c.Id,
               N.value('(@fechaInicio)[1]', 'DATE'),
               N.value('(@fechafin)[1]', 'DATE'),
               N.value('(@saldoinicial)[1]', 'MONEY'),
               N.value('(@saldo_final)[1]', 'MONEY'),
               N.value('(@saldoMinimo)[1]', 'MONEY'),
               N.value('(@interesesAcumulados)[1]', 'MONEY'),
               N.value('(@cantRetiros)[1]', 'INT'),
               N.value('(@cantDepositos)[1]', 'INT'),
               N.value('(@cantSinpeEntrantes)[1]', 'INT'),
               N.value('(@cantSinpeSalientes)[1]', 'INT')
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Estados_de_Cuenta/Estado_de_Cuenta') AS X(N)
        JOIN dbo.Cuenta c
          ON c.NumeroCuenta=N.value('(@NumeroCuenta)[1]', 'VARCHAR(20)')
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.EstadoCuenta ec
            WHERE ec.IdCuenta=c.Id
              AND ec.FechaInicio=N.value('(@fechaInicio)[1]', 'DATE')
              AND ec.FechaFin=N.value('(@fechafin)[1]', 'DATE')
        );

        INSERT dbo.Usuario (NombreUsuario, Clave, EsAdministrador)
        SELECT N.value('(@User)[1]', 'VARCHAR(30)'),
               N.value('(@Pass)[1]', 'VARCHAR(50)'),
               N.value('(@EsAdministrador)[1]', 'BIT')
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Usuarios/Usuario') AS X(N)
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.Usuario u
            WHERE u.NombreUsuario=N.value('(@User)[1]', 'VARCHAR(30)')
        );

        INSERT dbo.UsuarioPuedeVer (IdUsuario, IdCuenta)
        SELECT u.Id, c.Id
        FROM @inNoCatalogosXml.nodes('/NoCatalogos/Usuarios_Ver/UsuarioPuedeVer') AS X(N)
        JOIN dbo.Usuario u
          ON u.NombreUsuario=N.value('(@User)[1]', 'VARCHAR(30)')
        JOIN dbo.Cuenta c
          ON c.NumeroCuenta=N.value('(@NumeroCuenta)[1]', 'VARCHAR(20)')
        WHERE NOT EXISTS
        (
            SELECT 1 FROM dbo.UsuarioPuedeVer uv
            WHERE uv.IdUsuario=u.Id AND uv.IdCuenta=c.Id
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
