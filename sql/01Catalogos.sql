-- 01_catalogos.sql
-- Tablas de catálogo. PK sin identity: se inserta tal cual viene en el XML.

CREATE TABLE dbo.TipoDocuIdentidad
(
    Id      INT NOT NULL,
    Nombre  VARCHAR(30) NOT NULL,
    CONSTRAINT PK_TipoDocuIdentidad PRIMARY KEY (Id)
);

CREATE TABLE dbo.TipoMoneda
(
    Id      INT NOT NULL,
    Nombre  VARCHAR(20) NOT NULL,
    Simbolo NVARCHAR(3) NOT NULL,
    CONSTRAINT PK_TipoMoneda PRIMARY KEY (Id)
);

CREATE TABLE dbo.Parentezco
(
    Id      INT NOT NULL,
    Nombre  VARCHAR(20) NOT NULL,
    CONSTRAINT PK_Parentezco PRIMARY KEY (Id)
);

CREATE TABLE dbo.TipoOperacion
(
    Id      INT NOT NULL,
    Nombre  VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TipoOperacion PRIMARY KEY (Id)
);

CREATE TABLE dbo.TipoCuentaAhorro
(
    Id                      INT NOT NULL,
    Nombre                  VARCHAR(30) NOT NULL,
    IdTipoMoneda            INT NOT NULL,
    SaldoMinimo             MONEY NOT NULL,
    MultaSaldoMin           MONEY NOT NULL,
    CargoServicioMensual    MONEY NOT NULL,
    NumRetirosHumano        INT NOT NULL,
    NumRetirosAutomatico    INT NOT NULL,
    ComisionHumano          MONEY NOT NULL,
    ComisionAutomatico      MONEY NOT NULL,
    TasaInteresAnual        DECIMAL(5, 2) NOT NULL,
    CONSTRAINT PK_TipoCuentaAhorro PRIMARY KEY (Id),
    CONSTRAINT FK_TipoCuentaAhorro_TipoMoneda
        FOREIGN KEY (IdTipoMoneda) REFERENCES dbo.TipoMoneda (Id)
);