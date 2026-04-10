namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Registro de una acción realizada por un usuario en el sistema.
/// Tabla: Sistema.AuditoriaAccion
/// </summary>
public class AuditoriaAccion
{
    public long    Id               { get; set; }
    public int     UsuarioId        { get; set; }
    public string  NombreUsuario    { get; set; } = string.Empty;
    public string  Modulo           { get; set; } = string.Empty;
    public string  TipoAccion       { get; set; } = string.Empty;
    public string  Descripcion      { get; set; } = string.Empty;
    public int?    DocumentoId      { get; set; }
    public string? EntidadNombre    { get; set; }
    public string? DatosAdicionales { get; set; }
    public string? IP               { get; set; }
    public DateTime FechaHora       { get; set; }
}

/// <summary>
/// Resumen de actividad de un usuario durante un período.
/// Retornado por sp_Auditoria_GetResumenUsuario.
/// </summary>
public class ResumenActividadUsuario
{
    public int      UsuarioId           { get; set; }
    public string   NombreUsuario       { get; set; } = string.Empty;
    public int      TotalAcciones       { get; set; }
    public int      Logins              { get; set; }
    public int      AccionesVentas      { get; set; }
    public int      AccionesCompras     { get; set; }
    public int      AccionesInventario  { get; set; }
    public int      Anulaciones         { get; set; }
    public DateTime UltimaActividad     { get; set; }
}

/// <summary>
/// Constantes de módulos y tipos de acción para evitar strings sueltos.
/// </summary>
public static class AuditoriaModulos
{
    public const string Seguridad   = "SEGURIDAD";
    public const string Ventas      = "VENTAS";
    public const string Compras     = "COMPRAS";
    public const string Inventario  = "INVENTARIO";
    public const string Caja        = "CAJA";
    public const string Contabilidad= "CONTABILIDAD";
    public const string Config      = "CONFIG";
}

public static class AuditoriaTipos
{
    public const string Login       = "LOGIN";
    public const string Logout      = "LOGOUT";
    public const string Crear       = "CREAR";
    public const string Modificar   = "MODIFICAR";
    public const string Eliminar    = "ELIMINAR";
    public const string Anular      = "ANULAR";
    public const string Emitir      = "EMITIR";
    public const string Aprobar     = "APROBAR";
    public const string Rechazar    = "RECHAZAR";
    public const string AbrirCaja   = "ABRIR_CAJA";
    public const string CerrarCaja  = "CERRAR_CAJA";
    public const string Consultar   = "CONSULTAR";
}
