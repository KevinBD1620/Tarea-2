-- 03_beneficiario.sql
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