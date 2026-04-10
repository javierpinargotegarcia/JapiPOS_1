using Microsoft.AspNetCore.Components.Server.Circuits;
using Seguridad.Application.Interfaces;

namespace Pos.Web.Core;

/// <summary>
/// S.5 — Detecta cuando se cierra una pestaña/conexión Blazor y marca la sesión como cerrada en DB.
/// Cada circuito Blazor Server tiene su propia instancia (Scoped a nivel de circuito).
/// </summary>
public class SesionCircuitHandler : CircuitHandler
{
    private readonly SessionContext          _session;
    private readonly ISesionActivaRepository _sesionRepo;
    private readonly ILogger<SesionCircuitHandler> _logger;

    public SesionCircuitHandler(
        SessionContext session,
        ISesionActivaRepository sesionRepo,
        ILogger<SesionCircuitHandler> logger)
    {
        _session    = session;
        _sesionRepo = sesionRepo;
        _logger     = logger;
    }

    /// <summary>
    /// Se invoca cuando el circuito WebSocket se cierra (pestaña cerrada, navegación fuera, etc.).
    /// </summary>
    public override async Task OnConnectionDownAsync(Circuit circuit, CancellationToken cancellationToken)
    {
        if (_session.SessionId != Guid.Empty)
        {
            try
            {
                await _sesionRepo.CerrarAsync(_session.SessionId, "DESCONEXION");
                _logger.LogInformation("Sesión {SessionId} cerrada por desconexión de circuito.",
                    _session.SessionId);
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Error al cerrar sesión {SessionId} en desconexión.", _session.SessionId);
            }
        }
    }
}
