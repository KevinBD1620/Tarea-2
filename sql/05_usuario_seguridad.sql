-- 05_usuario_seguridad.sql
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