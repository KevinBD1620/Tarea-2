-- Crear las tablas en CuentaAhorrosDB. Ejecutar después de 00_crear_base.sql.
USE [CuentaAhorrosDB];
GO
IF EXISTS (SELECT 1 FROM sys.tables)
BEGIN
    ;THROW 50900, 'CuentaAhorrosDB ya contiene tablas. Use una base vacia para esta instalacion.', 1;
END;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- Tablas de catalogo.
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
    Nombre  VARCHAR(32) NOT NULL,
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
    -- El XML trae CargoAnual, pero no un monto mensual separado.
    CargoServicioMensual    MONEY NULL,
    CargoAnual              MONEY NULL,
    NumRetirosHumano        INT NOT NULL,
    NumRetirosAutomatico    INT NOT NULL,
    ComisionHumano          MONEY NOT NULL,
    ComisionAutomatico      MONEY NOT NULL,
    MontoMaximoSinpeDiario  MONEY NULL,
    ComisionSinpeExceso     MONEY NULL,
    TasaInteresMensual      DECIMAL(5, 2) NOT NULL,
    CONSTRAINT PK_TipoCuentaAhorro PRIMARY KEY (Id),
    CONSTRAINT FK_TipoCuentaAhorro_TipoMoneda
        FOREIGN KEY (IdTipoMoneda) REFERENCES dbo.TipoMoneda (Id)
);
GO
-- Personas y cuentas.
-- Persona (dueños y beneficiarios comparten esta tabla) y Cuenta.

CREATE TABLE dbo.Persona
(
    Id                          INT IDENTITY (1, 1) NOT NULL,
    IdTipoDocuIdentidad         INT NOT NULL,
    ValorDocumentoIdentidad     VARCHAR(32) NOT NULL,
    Nombre                      VARCHAR(64) NOT NULL,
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
GO
-- Beneficiarios con baja logica.
-- Activo/FechaDesactivacion implementan la eliminación lógica que pide la spec.

CREATE TABLE dbo.Beneficiario
(
    Id                  INT IDENTITY (1, 1) NOT NULL,
    IdCuenta            INT NOT NULL,
    IdPersona           INT NOT NULL,
    IdParentezco        INT NOT NULL,
    Porcentaje          INT NOT NULL,
    Activo              BIT NOT NULL DEFAULT 1,
    FechaDesactivacion  DATE NULL,
    CONSTRAINT PK_Beneficiario PRIMARY KEY (Id),
    CONSTRAINT FK_Beneficiario_Cuenta
        FOREIGN KEY (IdCuenta) REFERENCES dbo.Cuenta (Id),
    CONSTRAINT FK_Beneficiario_Persona
        FOREIGN KEY (IdPersona) REFERENCES dbo.Persona (Id),
    CONSTRAINT FK_Beneficiario_Parentezco
        FOREIGN KEY (IdParentezco) REFERENCES dbo.Parentezco (Id)
);
GO
-- Encabezados de estados de cuenta.
-- Encabezados de estado de cuenta; sin movimientos todavía para la etapa 1.

CREATE TABLE dbo.EstadoCuenta
(
    Id                      INT IDENTITY (1, 1) NOT NULL,
    IdCuenta                INT NOT NULL,
    FechaInicio             DATE NOT NULL,
    FechaFin                DATE NOT NULL,
    SaldoInicial            MONEY NOT NULL,
    SaldoFinal              MONEY NOT NULL,
    SaldoMinimo             MONEY NOT NULL DEFAULT 0,
    InteresesAcumulados     MONEY NOT NULL DEFAULT 0,
    CantRetiros             INT NOT NULL DEFAULT 0,
    CantDepositos           INT NOT NULL DEFAULT 0,
    CantSinpeEntrantes      INT NOT NULL DEFAULT 0,
    CantSinpeSalientes      INT NOT NULL DEFAULT 0,
    CONSTRAINT PK_EstadoCuenta PRIMARY KEY (Id),
    CONSTRAINT FK_EstadoCuenta_Cuenta
        FOREIGN KEY (IdCuenta) REFERENCES dbo.Cuenta (Id)
);
GO
-- Usuarios, accesos a cuentas y bitacora.
-- Usuario, UsuarioPuedeVer (N:N sin acotar en tiempo)
-- y BitacoraEvento (login, logout, altas/bajas/cambios de beneficiarios, consultas).

CREATE TABLE dbo.Usuario
(
    Id              INT IDENTITY (1, 1) NOT NULL,
    NombreUsuario   VARCHAR(30) NOT NULL,
    Clave           VARCHAR(50) NOT NULL,
    EsAdministrador BIT NOT NULL,
    CONSTRAINT PK_Usuario PRIMARY KEY (Id),
    CONSTRAINT UQ_Usuario_NombreUsuario UNIQUE (NombreUsuario)
);

CREATE TABLE dbo.UsuarioPuedeVer
(
    IdUsuario   INT NOT NULL,
    IdCuenta    INT NOT NULL,
    CONSTRAINT PK_UsuarioPuedeVer PRIMARY KEY (IdUsuario, IdCuenta),
    CONSTRAINT FK_UsuarioPuedeVer_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (Id),
    CONSTRAINT FK_UsuarioPuedeVer_Cuenta
        FOREIGN KEY (IdCuenta) REFERENCES dbo.Cuenta (Id)
);

CREATE TABLE dbo.BitacoraEvento
(
    Id                  INT IDENTITY (1, 1) NOT NULL,
    IdUsuario           INT NOT NULL,
    IdTipoOperacion     INT NOT NULL,
    IP                  VARCHAR(45) NULL,
    FechaHora           DATETIME NOT NULL DEFAULT GETDATE(),
    DatosAntes          NVARCHAR(MAX) NULL,
    DatosDespues        NVARCHAR(MAX) NULL,
    CONSTRAINT PK_BitacoraEvento PRIMARY KEY (Id),
    CONSTRAINT FK_BitacoraEvento_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (Id),
    CONSTRAINT FK_BitacoraEvento_TipoOperacion
        FOREIGN KEY (IdTipoOperacion) REFERENCES dbo.TipoOperacion (Id)
);
GO

