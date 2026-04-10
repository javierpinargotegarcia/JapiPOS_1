-- =============================================================
-- TABLA: Seguridad.Usuarios
-- Descripción: Usuarios del sistema con autenticación propia.
-- DECISIÓN: No usamos ASP.NET Identity (es una app desktop).
--           Hash SHA-256 + Salt aleatorio por usuario.
-- =============================================================

CREATE TABLE Seguridad.Usuarios (
    Id                      INT IDENTITY(1,1) NOT NULL,
    NombreUsuario           NVARCHAR(50)      NOT NULL,
    NombreCompleto          NVARCHAR(120)     NOT NULL,
    Email                   NVARCHAR(100)     NOT NULL DEFAULT '',
    PasswordHash            NVARCHAR(256)     NOT NULL,
    PasswordSalt            NVARCHAR(256)     NOT NULL,
    RolId                   INT               NOT NULL,
    UltimoAcceso            DATETIME          NULL,
    RequiereCambioPassword  BIT               NOT NULL DEFAULT 1,
    Activo                  BIT               NOT NULL DEFAULT 1,
    FechaCreacion           DATETIME          NOT NULL DEFAULT GETDATE(),
    FechaModificacion       DATETIME          NULL,

    CONSTRAINT PK_Usuarios PRIMARY KEY (Id),
    CONSTRAINT UQ_Usuarios_NombreUsuario UNIQUE (NombreUsuario),
    CONSTRAINT FK_Usuarios_Roles FOREIGN KEY (RolId)
        REFERENCES Seguridad.Roles(Id)
);
GO

CREATE NONCLUSTERED INDEX IX_Usuarios_NombreUsuario
    ON Seguridad.Usuarios (NombreUsuario)
    WHERE Activo = 1;
GO

CREATE NONCLUSTERED INDEX IX_Usuarios_RolId
    ON Seguridad.Usuarios (RolId);
GO
