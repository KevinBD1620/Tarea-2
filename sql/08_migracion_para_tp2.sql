-- Ejecutar después de crear las tablas 01 a 05 y antes de instalar los SP 06 y 07.
-- Usa ALTER TABLE para ajustar a los campos que solicita el PDF tanto una base
-- nueva como una base que ya tenía el esquema original.
IF COL_LENGTH('dbo.Persona', 'Nombre') IS NOT NULL
   AND COL_LENGTH('dbo.Persona', 'ValorDocumentoIdentidad') IS NOT NULL
   AND (COL_LENGTH('dbo.Persona', 'Nombre') < 64
        OR COL_LENGTH('dbo.Persona', 'ValorDocumentoIdentidad') < 32)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.key_constraints
               WHERE parent_object_id=OBJECT_ID(N'dbo.Persona')
                 AND name=N'UQ_Persona_ValorDocumentoIdentidad')
        ALTER TABLE dbo.Persona DROP CONSTRAINT UQ_Persona_ValorDocumentoIdentidad;

    ALTER TABLE dbo.Persona ALTER COLUMN Nombre VARCHAR(64) NOT NULL;
    ALTER TABLE dbo.Persona ALTER COLUMN ValorDocumentoIdentidad VARCHAR(32) NOT NULL;

    IF NOT EXISTS (SELECT 1 FROM sys.key_constraints
                   WHERE parent_object_id=OBJECT_ID(N'dbo.Persona')
                     AND name=N'UQ_Persona_ValorDocumentoIdentidad')
        ALTER TABLE dbo.Persona ADD CONSTRAINT UQ_Persona_ValorDocumentoIdentidad
            UNIQUE (ValorDocumentoIdentidad);
END;
GO

IF COL_LENGTH('dbo.EstadoCuenta', 'SaldoMinimo') IS NULL
    ALTER TABLE dbo.EstadoCuenta ADD SaldoMinimo MONEY NOT NULL
        CONSTRAINT DF_EstadoCuenta_SaldoMinimo DEFAULT (0) WITH VALUES;
GO

IF COL_LENGTH('dbo.EstadoCuenta', 'CantSinpeEntrantes') IS NULL
    ALTER TABLE dbo.EstadoCuenta ADD CantSinpeEntrantes INT NOT NULL
        CONSTRAINT DF_EstadoCuenta_CantSinpeEntrantes DEFAULT (0) WITH VALUES;
GO

IF COL_LENGTH('dbo.EstadoCuenta', 'CantSinpeSalientes') IS NULL
    ALTER TABLE dbo.EstadoCuenta ADD CantSinpeSalientes INT NOT NULL
        CONSTRAINT DF_EstadoCuenta_CantSinpeSalientes DEFAULT (0) WITH VALUES;
GO

IF COL_LENGTH('dbo.TipoCuentaAhorro', 'TasaInteresMensual') IS NULL
   AND COL_LENGTH('dbo.TipoCuentaAhorro', 'TasaInteresAnual') IS NOT NULL
    EXEC sys.sp_rename 'dbo.TipoCuentaAhorro.TasaInteresAnual', 'TasaInteresMensual', 'COLUMN';
GO

-- El XML recibido trae CargoAnual, mientras que el PDF también describe
-- CargoServicioMensual. Se conservan ambos campos y no se convierte uno en otro.
IF COL_LENGTH('dbo.TipoCuentaAhorro', 'CargoAnual') IS NULL
    ALTER TABLE dbo.TipoCuentaAhorro ADD CargoAnual MONEY NULL;
GO
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.TipoCuentaAhorro')
           AND name=N'CargoServicioMensual' AND is_nullable=0)
    ALTER TABLE dbo.TipoCuentaAhorro ALTER COLUMN CargoServicioMensual MONEY NULL;
GO

IF COL_LENGTH('dbo.TipoCuentaAhorro', 'MontoMaximoSinpeDiario') IS NULL
    ALTER TABLE dbo.TipoCuentaAhorro ADD MontoMaximoSinpeDiario MONEY NULL;
GO
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.TipoCuentaAhorro')
           AND name=N'MontoMaximoSinpeDiario' AND is_nullable=0)
    ALTER TABLE dbo.TipoCuentaAhorro ALTER COLUMN MontoMaximoSinpeDiario MONEY NULL;
GO

IF COL_LENGTH('dbo.TipoCuentaAhorro', 'ComisionSinpeExceso') IS NULL
    ALTER TABLE dbo.TipoCuentaAhorro ADD ComisionSinpeExceso MONEY NULL;
GO
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.TipoCuentaAhorro')
           AND name=N'ComisionSinpeExceso' AND is_nullable=0)
    ALTER TABLE dbo.TipoCuentaAhorro ALTER COLUMN ComisionSinpeExceso MONEY NULL;
GO
