-- =============================================================================
-- MIGRACIÓN 25 — Sistema.AuditoriaAccion
-- Sprint 3-5 / S.1: Trazabilidad UsuarioId en todos los documentos
-- =============================================================================

IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES
               WHERE TABLE_SCHEMA = 'Sistema' AND TABLE_NAME = 'AuditoriaAccion')
BEGIN
    -- Crear esquema Sistema si no existe
    IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Sistema')
        EXEC('CREATE SCHEMA Sistema');

    CREATE TABLE Sistema.AuditoriaAccion (
        Id           BIGINT IDENTITY(1,1) NOT NULL,
        UsuarioId    INT            NOT NULL,                    -- quién hizo la acción
        NombreUsuario NVARCHAR(100) NOT NULL DEFAULT '',        -- desnormalizado para historial
        Modulo       VARCHAR(50)    NOT NULL,                    -- VENTAS, COMPRAS, INVENTARIO, etc.
        TipoAccion   VARCHAR(30)    NOT NULL,                    -- LOGIN, LOGOUT, CREAR, ANULAR, EMITIR, etc.
        Descripcion  NVARCHAR(500)  NOT NULL,                    -- descripción legible de la acción
        DocumentoId  INT            NULL,                        -- ID del documento involucrado (FacturaId, OC, etc.)
        EntidadNombre VARCHAR(100)  NULL,                        -- tabla/entidad afectada
        DatosAdicionales NVARCHAR(MAX) NULL,                     -- JSON con contexto extra
        IP           VARCHAR(50)    NULL,                        -- IP del cliente
        FechaHora    DATETIME2(0)   NOT NULL DEFAULT SYSDATETIME(),
        CONSTRAINT PK_AuditoriaAccion PRIMARY KEY (Id),
        CONSTRAINT FK_AuditoriaAccion_Usuario
            FOREIGN KEY (UsuarioId) REFERENCES Seguridad.Usuarios(Id)
    );

    -- Índices para consultas del informe
    CREATE INDEX IX_AuditoriaAccion_UsuarioId    ON Sistema.AuditoriaAccion (UsuarioId)   INCLUDE (FechaHora);
    CREATE INDEX IX_AuditoriaAccion_FechaHora    ON Sistema.AuditoriaAccion (FechaHora DESC);
    CREATE INDEX IX_AuditoriaAccion_Modulo       ON Sistema.AuditoriaAccion (Modulo, FechaHora DESC);
    CREATE INDEX IX_AuditoriaAccion_TipoAccion   ON Sistema.AuditoriaAccion (TipoAccion);

    PRINT 'Tabla Sistema.AuditoriaAccion creada correctamente.';
END
ELSE
    PRINT 'Tabla Sistema.AuditoriaAccion ya existe — se omite.';
GO
