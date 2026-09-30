-- 02_persona_cuenta.sql
-- Persona (dueños y beneficiarios comparten esta tabla) y Cuenta.
-- Requiere haber corrido antes 01_catalogos.sql.

CREATE TABLE dbo.Persona
(
    Id                          INT IDENTITY (1, 1) NOT NULL,
    IdTipoDocuIdentidad         INT NOT NULL,
    ValorDocumentoIdentidad     VARCHAR(20) NOT NULL,
    Nombre                      VARCHAR(40) NOT NULL,
    FechaNacimiento             DATE NOT NULL,
    Email                       VARCHAR(100) NOT NULL,
    Telefono1                   VARCHAR(20) NOT NULL,
    Telefono2                   VARCHAR(20) NOT NULL,
    CONSTRAINT PK_Persona PRIMARY KEY (Id),
    CONSTRAINT UQ_Persona_ValorDocumentoIdentidad
        UNIQUE (ValorDocumentoIdentidad),
    CONSTRAINT FK_Persona_TipoDocuIdentidad
        FOREIGN KEY (IdTipoDocuIdentidad) REFERENCES dbo.TipoDocuIdentidad (Id)
);

CREATE TABLE dbo.Cuenta
(
    Id                  INT IDENTITY (1, 1) NOT NULL,
    NumeroCuenta        VARCHAR(20) NOT NULL,
    IdPersonaDueno      INT NOT NULL,
    IdTipoCuentaAhorro  INT NOT NULL,
    FechaCreacion       DATE NOT NULL,
    Saldo               MONEY NOT NULL,
    CONSTRAINT PK_Cuenta PRIMARY KEY (Id),
    CONSTRAINT UQ_Cuenta_NumeroCuenta UNIQUE (NumeroCuenta),
    CONSTRAINT FK_Cuenta_Persona
        FOREIGN KEY (IdPersonaDueno) REFERENCES dbo.Persona (Id),
    CONSTRAINT FK_Cuenta_TipoCuentaAhorro
        FOREIGN KEY (IdTipoCuentaAhorro) REFERENCES dbo.TipoCuentaAhorro (Id)
);