-- Recibe el estado completo de beneficiarios como XML. Los datos de antes y
-- después se guardan como JSON en BitacoraEvento, según lo pedido en el PDF.
-- Un elemento omitido se desactiva lógicamente; la lista final debe seguir
-- sumando 100, por lo que una lista vacía no es válida.
CREATE OR ALTER PROCEDURE dbo.sp_GuardarBeneficiarios
    @inNumeroCuenta       VARCHAR(20),
    @inIdUsuario          INT,
    @inBeneficiariosXml   XML,
    @inIP                  VARCHAR(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @inBeneficiariosXml IS NULL OR @inBeneficiariosXml.exist('/Beneficiarios') <> 1
        THROW 50100, 'Los beneficiarios deben enviarse dentro del nodo XML <Beneficiarios>.', 1;

    CREATE TABLE #EntradaXml
    (
        IdBeneficiarioRaw VARCHAR(20) NULL,
        TipoDocRaw VARCHAR(20) NULL,
        DocumentoRaw VARCHAR(100) NULL,
        NombreRaw VARCHAR(200) NULL,
        FechaRaw VARCHAR(30) NULL,
        EmailRaw VARCHAR(300) NULL,
        Telefono1Raw VARCHAR(100) NULL,
        Telefono2Raw VARCHAR(100) NULL,
        ParentezcoRaw VARCHAR(20) NULL,
        PorcentajeRaw VARCHAR(20) NULL
    );

    INSERT INTO #EntradaXml
    SELECT N.value('string((@IdBeneficiario)[1])', 'varchar(20)'),
           N.value('string((@TipoDocuIdentidad)[1])', 'varchar(20)'),
           N.value('string((@ValorDocumentoIdentidad)[1])', 'varchar(100)'),
           N.value('string((@Nombre)[1])', 'varchar(200)'),
           N.value('string((@FechaNacimiento)[1])', 'varchar(30)'),
           N.value('string((@Email)[1])', 'varchar(300)'),
           N.value('string((@telefono1)[1])', 'varchar(100)'),
           N.value('string((@telefono2)[1])', 'varchar(100)'),
           N.value('string((@IdParentezco)[1])', 'varchar(20)'),
           N.value('string((@Porcentaje)[1])', 'varchar(20)')
    FROM @inBeneficiariosXml.nodes('/Beneficiarios/Beneficiario') AS X(N);

    IF EXISTS (SELECT 1 FROM #EntradaXml WHERE
        (NULLIF(IdBeneficiarioRaw, '') IS NOT NULL AND TRY_CONVERT(INT, IdBeneficiarioRaw) IS NULL) OR
        TRY_CONVERT(INT, TipoDocRaw) IS NULL OR TRY_CONVERT(INT, ParentezcoRaw) IS NULL OR
        TRY_CONVERT(INT, PorcentajeRaw) IS NULL OR TRY_CONVERT(DATE, FechaRaw, 23) IS NULL OR
        NULLIF(LTRIM(RTRIM(DocumentoRaw)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(NombreRaw)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(EmailRaw)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Telefono1Raw)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Telefono2Raw)), '') IS NULL OR
        LEN(DocumentoRaw) > 32 OR LEN(NombreRaw) > 64 OR LEN(EmailRaw) > 100 OR
        LEN(Telefono1Raw) > 20 OR LEN(Telefono2Raw) > 20)
        THROW 50101, 'El XML contiene un campo faltante, inválido o demasiado largo.', 1;

    CREATE TABLE #Entrada
    (
        IdBeneficiario INT NULL,
        IdTipoDocuIdentidad INT NOT NULL,
        ValorDocumentoIdentidad VARCHAR(32) NOT NULL,
        Nombre VARCHAR(64) NOT NULL,
        FechaNacimiento DATE NOT NULL,
        Email VARCHAR(100) NOT NULL,
        Telefono1 VARCHAR(20) NOT NULL,
        Telefono2 VARCHAR(20) NOT NULL,
        IdParentezco INT NOT NULL,
        Porcentaje INT NOT NULL
    );

    INSERT INTO #Entrada
    SELECT TRY_CONVERT(INT, NULLIF(IdBeneficiarioRaw, '')),
           TRY_CONVERT(INT, TipoDocRaw), DocumentoRaw, NombreRaw,
           TRY_CONVERT(DATE, FechaRaw, 23), EmailRaw, Telefono1Raw,
           Telefono2Raw, TRY_CONVERT(INT, ParentezcoRaw), TRY_CONVERT(INT, PorcentajeRaw)
    FROM #EntradaXml;

    IF (SELECT COUNT(*) FROM #Entrada) > 3
        THROW 50102, 'Una cuenta no puede tener más de tres beneficiarios.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada WHERE Porcentaje < 0 OR Porcentaje > 100)
        THROW 50103, 'Cada porcentaje debe ser un entero entre 0 y 100.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada WHERE
        NULLIF(LTRIM(RTRIM(ValorDocumentoIdentidad)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Nombre)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Email)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Telefono1)), '') IS NULL OR
        NULLIF(LTRIM(RTRIM(Telefono2)), '') IS NULL)
        THROW 50104, 'Los datos personales obligatorios no pueden estar vacíos.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada WHERE ValorDocumentoIdentidad LIKE '%[^0-9]%')
        THROW 50116, 'El documento de identidad debe contener solo dígitos.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada WHERE FechaNacimiento > CONVERT(DATE, GETDATE()))
        THROW 50117, 'La fecha de nacimiento no puede ser futura.', 1;
    IF EXISTS (SELECT ValorDocumentoIdentidad FROM #Entrada GROUP BY ValorDocumentoIdentidad HAVING COUNT(*) > 1)
        THROW 50105, 'No se puede repetir el documento de identidad en la lista.', 1;
    IF EXISTS (SELECT IdBeneficiario FROM #Entrada WHERE IdBeneficiario IS NOT NULL GROUP BY IdBeneficiario HAVING COUNT(*) > 1)
        THROW 50106, 'No se puede repetir un beneficiario en la lista.', 1;
    IF NOT EXISTS (SELECT 1 FROM #Entrada)
       OR (SELECT COALESCE(SUM(Porcentaje), 0) FROM #Entrada) <> 100
        THROW 50107, 'La suma de los porcentajes de los beneficiarios debe ser 100.', 1;

    DECLARE @idCuenta INT, @esAdministrador BIT,
            @antes NVARCHAR(MAX), @despues NVARCHAR(MAX),
            @hayAltas BIT=0, @hayBajas BIT=0,
            @hayCambios BIT=0, @hayCambiosSoloPorcentaje BIT=0,
            @idOpAlta INT, @idOpBaja INT, @idOpCambio INT, @idOpPorcentaje INT;

    SELECT @idCuenta = Id FROM dbo.Cuenta WHERE NumeroCuenta = @inNumeroCuenta;
    IF @idCuenta IS NULL THROW 50108, 'La cuenta indicada no existe.', 1;
    SELECT @esAdministrador = EsAdministrador FROM dbo.Usuario WHERE Id = @inIdUsuario;
    IF @esAdministrador IS NULL THROW 50109, 'El usuario indicado no existe.', 1;
    IF @esAdministrador = 0 AND NOT EXISTS
       (SELECT 1 FROM dbo.UsuarioPuedeVer WHERE IdUsuario = @inIdUsuario AND IdCuenta = @idCuenta)
        THROW 50110, 'El usuario no tiene acceso a esta cuenta.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada AS e LEFT JOIN dbo.TipoDocuIdentidad AS t ON t.Id=e.IdTipoDocuIdentidad WHERE t.Id IS NULL)
        THROW 50111, 'Hay un tipo de documento de identidad inválido.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada AS e LEFT JOIN dbo.Parentezco AS p ON p.Id=e.IdParentezco WHERE p.Id IS NULL)
        THROW 50112, 'Hay un parentesco inválido.', 1;
    IF EXISTS (SELECT 1 FROM #Entrada AS e LEFT JOIN dbo.Beneficiario AS b
               ON b.Id=e.IdBeneficiario AND b.IdCuenta=@idCuenta AND b.Activo=1
               WHERE e.IdBeneficiario IS NOT NULL AND b.Id IS NULL)
        THROW 50114, 'Un beneficiario indicado no pertenece a esta cuenta o ya está inactivo.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Serializa los cambios por cuenta, incluyendo el caso en que todavía
        -- no haya filas activas que bloquear en Beneficiario.
        SELECT @idCuenta = Id FROM dbo.Cuenta WITH (UPDLOCK, HOLDLOCK)
        WHERE Id=@idCuenta;

        SELECT b.Id AS IdBeneficiario, p.Id AS IdPersona,
               p.IdTipoDocuIdentidad, p.ValorDocumentoIdentidad, p.Nombre,
               p.FechaNacimiento, p.Email, p.Telefono1, p.Telefono2,
               b.IdParentezco, b.Porcentaje
        INTO #Antes
        FROM dbo.Beneficiario b JOIN dbo.Persona p ON p.Id=b.IdPersona
        WHERE b.IdCuenta=@idCuenta AND b.Activo=1;

        SET @antes = (SELECT * FROM #Antes FOR JSON PATH);
        SET @hayAltas = CASE WHEN EXISTS (SELECT 1 FROM #Entrada WHERE IdBeneficiario IS NULL) THEN 1 ELSE 0 END;
        SET @hayBajas = CASE WHEN EXISTS
        (
            SELECT 1 FROM #Antes a
            WHERE NOT EXISTS (SELECT 1 FROM #Entrada e WHERE e.IdBeneficiario=a.IdBeneficiario)
        ) THEN 1 ELSE 0 END;
        SET @hayCambios = CASE WHEN EXISTS
        (
            SELECT 1 FROM #Antes a JOIN #Entrada e ON e.IdBeneficiario=a.IdBeneficiario
            WHERE ISNULL(a.IdTipoDocuIdentidad,-1)<>ISNULL(e.IdTipoDocuIdentidad,-1)
               OR ISNULL(a.ValorDocumentoIdentidad,'')<>ISNULL(e.ValorDocumentoIdentidad,'')
               OR ISNULL(a.Nombre,'')<>ISNULL(e.Nombre,'')
               OR ISNULL(a.FechaNacimiento,CONVERT(DATE,'00010101'))<>ISNULL(e.FechaNacimiento,CONVERT(DATE,'00010101'))
               OR ISNULL(a.Email,'')<>ISNULL(e.Email,'')
               OR ISNULL(a.Telefono1,'')<>ISNULL(e.Telefono1,'')
               OR ISNULL(a.Telefono2,'')<>ISNULL(e.Telefono2,'')
               OR ISNULL(a.IdParentezco,-1)<>ISNULL(e.IdParentezco,-1)
        ) THEN 1 ELSE 0 END;
        SET @hayCambiosSoloPorcentaje = CASE WHEN EXISTS
        (
            SELECT 1 FROM #Antes a JOIN #Entrada e ON e.IdBeneficiario=a.IdBeneficiario
            WHERE ISNULL(a.Porcentaje,-1)<>ISNULL(e.Porcentaje,-1)
              AND ISNULL(a.IdTipoDocuIdentidad,-1)=ISNULL(e.IdTipoDocuIdentidad,-1)
              AND ISNULL(a.ValorDocumentoIdentidad,'')=ISNULL(e.ValorDocumentoIdentidad,'')
              AND ISNULL(a.Nombre,'')=ISNULL(e.Nombre,'')
              AND ISNULL(a.FechaNacimiento,CONVERT(DATE,'00010101'))=ISNULL(e.FechaNacimiento,CONVERT(DATE,'00010101'))
              AND ISNULL(a.Email,'')=ISNULL(e.Email,'')
              AND ISNULL(a.Telefono1,'')=ISNULL(e.Telefono1,'')
              AND ISNULL(a.Telefono2,'')=ISNULL(e.Telefono2,'')
              AND ISNULL(a.IdParentezco,-1)=ISNULL(e.IdParentezco,-1)
        ) THEN 1 ELSE 0 END;

        -- Los IdBeneficiario ausentes se desactivan lógicamente.
        UPDATE b SET Activo=0, FechaDesactivacion=CONVERT(DATE, GETDATE())
        FROM dbo.Beneficiario b
        WHERE b.IdCuenta=@idCuenta AND b.Activo=1
          AND NOT EXISTS (SELECT 1 FROM #Entrada e WHERE e.IdBeneficiario=b.Id);

        -- Actualiza personas y relaciones ya existentes.
        UPDATE p SET IdTipoDocuIdentidad=e.IdTipoDocuIdentidad,
                     ValorDocumentoIdentidad=e.ValorDocumentoIdentidad,
                     Nombre=e.Nombre, FechaNacimiento=e.FechaNacimiento,
                     Email=e.Email, Telefono1=e.Telefono1, Telefono2=e.Telefono2
        FROM #Entrada e JOIN dbo.Beneficiario b ON b.Id=e.IdBeneficiario AND b.IdCuenta=@idCuenta
        JOIN dbo.Persona p ON p.Id=b.IdPersona;
        UPDATE b SET IdParentezco=e.IdParentezco, Porcentaje=e.Porcentaje
        FROM #Entrada e JOIN dbo.Beneficiario b ON b.Id=e.IdBeneficiario AND b.IdCuenta=@idCuenta;

        -- Reutiliza una Persona ya existente por documento (p.ej. dueño que
        -- también es beneficiario); de lo contrario crea la Persona.
        DECLARE @idPersona INT, @idBeneficiario INT;
        DECLARE cEntrada CURSOR LOCAL FAST_FORWARD FOR
            SELECT IdTipoDocuIdentidad, ValorDocumentoIdentidad, Nombre,
                   FechaNacimiento, Email, Telefono1, Telefono2, IdParentezco, Porcentaje
            FROM #Entrada WHERE IdBeneficiario IS NULL;
        DECLARE @tipoDoc INT, @documento VARCHAR(32), @nombre VARCHAR(64), @nacimiento DATE,
                @email VARCHAR(100), @tel1 VARCHAR(20), @tel2 VARCHAR(20), @parentesco INT, @porcentaje INT;
        OPEN cEntrada;
        FETCH NEXT FROM cEntrada INTO @tipoDoc,@documento,@nombre,@nacimiento,@email,@tel1,@tel2,@parentesco,@porcentaje;
        WHILE @@FETCH_STATUS=0
        BEGIN
            SET @idPersona=NULL;
            SELECT @idPersona=Id FROM dbo.Persona WHERE ValorDocumentoIdentidad=@documento;
            IF @idPersona IS NULL
            BEGIN
                INSERT dbo.Persona (IdTipoDocuIdentidad,ValorDocumentoIdentidad,Nombre,FechaNacimiento,Email,Telefono1,Telefono2)
                VALUES (@tipoDoc,@documento,@nombre,@nacimiento,@email,@tel1,@tel2);
                SET @idPersona=CONVERT(INT,SCOPE_IDENTITY());
            END
            ELSE
                UPDATE dbo.Persona SET IdTipoDocuIdentidad=@tipoDoc, Nombre=@nombre,
                    FechaNacimiento=@nacimiento, Email=@email, Telefono1=@tel1, Telefono2=@tel2
                WHERE Id=@idPersona;

            INSERT dbo.Beneficiario (IdCuenta,IdPersona,IdParentezco,Porcentaje,Activo,FechaDesactivacion)
            VALUES (@idCuenta,@idPersona,@parentesco,@porcentaje,1,NULL);
            FETCH NEXT FROM cEntrada INTO @tipoDoc,@documento,@nombre,@nacimiento,@email,@tel1,@tel2,@parentesco,@porcentaje;
        END;
        CLOSE cEntrada;
        DEALLOCATE cEntrada;

        SET @despues = (SELECT b.Id AS IdBeneficiario, p.Id AS IdPersona,
                               p.IdTipoDocuIdentidad, p.ValorDocumentoIdentidad, p.Nombre,
                               p.FechaNacimiento, p.Email, p.Telefono1, p.Telefono2,
                               b.IdParentezco, b.Porcentaje, b.Activo, b.FechaDesactivacion
                        FROM dbo.Beneficiario b JOIN dbo.Persona p ON p.Id=b.IdPersona
                        WHERE b.IdCuenta=@idCuenta FOR JSON PATH);

        SELECT @idOpAlta=MAX(CASE WHEN Nombre='Agregar beneficiario' THEN Id END),
               @idOpCambio=MAX(CASE WHEN Nombre='Actualizar beneficiario' THEN Id END),
               @idOpBaja=MAX(CASE WHEN Nombre='Eliminar beneficiario' THEN Id END),
               @idOpPorcentaje=MAX(CASE WHEN Nombre='Actualizar porcentaje de beneficiario' THEN Id END)
        FROM dbo.TipoOperacion;
        IF (@hayAltas=1 AND @idOpAlta IS NULL) OR (@hayCambios=1 AND @idOpCambio IS NULL)
           OR (@hayBajas=1 AND @idOpBaja IS NULL)
           OR (@hayCambiosSoloPorcentaje=1 AND @idOpPorcentaje IS NULL)
            THROW 50115, 'Falta un tipo de operación de beneficiarios en TipoOperacion.', 1;

        IF @hayAltas=1
            INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora,DatosAntes,DatosDespues)
            VALUES (@inIdUsuario,@idOpAlta,@inIP,GETDATE(),@antes,@despues);
        IF @hayBajas=1
            INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora,DatosAntes,DatosDespues)
            VALUES (@inIdUsuario,@idOpBaja,@inIP,GETDATE(),@antes,@despues);
        IF @hayCambios=1
            INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora,DatosAntes,DatosDespues)
            VALUES (@inIdUsuario,@idOpCambio,@inIP,GETDATE(),@antes,@despues);
        IF @hayCambiosSoloPorcentaje=1
            INSERT dbo.BitacoraEvento (IdUsuario,IdTipoOperacion,IP,FechaHora,DatosAntes,DatosDespues)
            VALUES (@inIdUsuario,@idOpPorcentaje,@inIP,GETDATE(),@antes,@despues);

        COMMIT TRANSACTION;
        SELECT b.Id AS IdBeneficiario, p.IdTipoDocuIdentidad,
               p.ValorDocumentoIdentidad, p.Nombre, p.FechaNacimiento,
               p.Email, p.Telefono1, p.Telefono2, b.IdParentezco, b.Porcentaje
        FROM dbo.Beneficiario b JOIN dbo.Persona p ON p.Id=b.IdPersona
        WHERE b.IdCuenta=@idCuenta AND b.Activo=1
        ORDER BY b.Id;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local','cEntrada') >= 0 CLOSE cEntrada;
        IF CURSOR_STATUS('local','cEntrada') > -3 DEALLOCATE cEntrada;
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
