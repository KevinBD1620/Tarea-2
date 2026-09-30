-- 04_estado_cuenta.sql
-- Encabezados de estado de cuenta; sin movimientos todavía para la etapa 1.

CREATE TABLE dbo.EstadoCuenta
(
    Id                      INT IDENTITY (1, 1) NOT NULL,
    IdCuenta                INT NOT NULL,
    FechaInicio             DATE NOT NULL,
    FechaFin                DATE NOT NULL,
    SaldoInicial            MONEY NOT NULL,
    SaldoFinal              MONEY NOT NULL,
    InteresesAcumulados     MONEY NOT NULL DEFAULT 0,
    CantRetiros             INT NOT NULL DEFAULT 0,
    CantDepositos           INT NOT NULL DEFAULT 0,
    CONSTRAINT PK_EstadoCuenta PRIMARY KEY (Id),
    CONSTRAINT FK_EstadoCuenta_Cuenta
        FOREIGN KEY (IdCuenta) REFERENCES dbo.Cuenta (Id)
);