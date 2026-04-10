namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Registro de una sesión activa en el sistema.
/// </summary>
public class SesionActiva
{
    public Guid     Id               { get; set; }
    public int      UsuarioId        { get; set; }
    public string   NombreUsuario    { get; set; } = string.Empty;
    public string   RolNombre        { get; set; } = string.Empty;
    public DateTime FechaInicio      { get; set; }
    public DateTime UltimaActividad  { get; set; }
    public DateTime FechaExpira      { get; set; }
    public string?  IP               { get; set; }
    public int      MinutosInactivo  { get; set; }
}

/// <summary>
/// Resultado del intento de crear una sesión.
/// </summary>
public class ResultadoCrearSesion
{
    public bool   Permitido { get; set; }
    public string Mensaje   { get; set; } = string.Empty;
}
