namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Configuración de sesión por rol.
/// Define timeout de inactividad y máximo de pestañas simultáneas.
/// </summary>
public class ConfiguracionSesion
{
    public int  RolId                        { get; set; }
    public string RolNombre                  { get; set; } = string.Empty;
    public bool EsRolSistema                 { get; set; }
    public int  TiempoInactividadMin         { get; set; } = 30;
    public int  MinutosAvisoExpiracion       { get; set; } = 2;
    public int  MaxSesionesPorUsuario        { get; set; } = 1;
    public bool PermitirMultiplesDispositivos { get; set; } = false;
    public DateTime FechaModificacion        { get; set; }
    public string ModificadoPor              { get; set; } = string.Empty;
}
