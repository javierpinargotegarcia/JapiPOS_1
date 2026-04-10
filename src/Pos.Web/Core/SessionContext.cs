using Seguridad.Domain.Seguridad;

namespace Pos.Web.Core;

/// <summary>
/// Contexto de sesión del usuario logueado.
/// Registrado como Scoped — una instancia por circuito Blazor Server (por usuario conectado).
/// </summary>
public class SessionContext
{
    public Usuario?       UsuarioActual  { get; private set; }
    public List<MenuItem> MenuItems      { get; private set; } = new();
    public bool           IsAuthenticated => UsuarioActual != null;
    public int            UsuarioId      => UsuarioActual?.Id ?? 0;
    public int            RolId          => UsuarioActual?.RolId ?? 0;

    // S.5 — Identificador único de esta sesión (1 por circuito Blazor)
    public Guid SessionId { get; private set; } = Guid.Empty;

    // S.5 — Configuración de timeout cargada al hacer login
    public int TiempoInactividadMin   { get; private set; } = 30;
    public int MinutosAvisoExpiracion { get; private set; } = 2;

    /// <summary>
    /// Se dispara cuando el timer detecta que quedan MinutosAvisoExpiracion para expirar.
    /// MainLayout se suscribe para mostrar el modal de aviso.
    /// </summary>
    public event Action? OnProximoAExpirar;

    /// <summary>
    /// Se dispara cuando la sesión efectivamente expira (sin respuesta al aviso).
    /// </summary>
    public event Action? OnSesionExpirada;

    /// <summary>
    /// Configuración local del usuario: sucursal, bodega y terminal asignadas.
    /// </summary>
    public UsuarioLocal? Local { get; private set; }

    public int? SucursalFija => Local?.SucursalId;
    public int? BodegaFija   => Local?.BodegaId;
    public int? TerminalFija  => Local?.TerminalId;

    public void IniciarSesion(Usuario usuario, List<MenuItem> menu,
                              Guid sessionId,
                              int tiempoInactividadMin   = 30,
                              int minutosAvisoExpiracion = 2)
    {
        UsuarioActual           = usuario;
        MenuItems               = menu;
        SessionId               = sessionId;
        TiempoInactividadMin    = tiempoInactividadMin;
        MinutosAvisoExpiracion  = minutosAvisoExpiracion;
    }

    public void SetLocal(UsuarioLocal? local) => Local = local;

    /// <summary>Llamado por MainLayout en cada interacción del usuario.</summary>
    public void NotificarActividad() { /* el timer en MainLayout se encarga */ }

    /// <summary>Invocado por el timer de MainLayout cuando se acerca la expiración.</summary>
    internal void DispararProximoAExpirar() => OnProximoAExpirar?.Invoke();

    /// <summary>Invocado por el timer de MainLayout cuando la sesión expiró.</summary>
    internal void DispararSesionExpirada()  => OnSesionExpirada?.Invoke();

    public void CerrarSesion()
    {
        UsuarioActual = null;
        MenuItems.Clear();
        Local     = null;
        SessionId = Guid.Empty;
    }
}
