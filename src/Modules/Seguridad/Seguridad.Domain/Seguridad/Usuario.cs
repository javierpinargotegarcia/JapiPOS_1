using Shared.Domain.Common;

namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Representa a un usuario del sistema POS.
/// DECISIÓN: La contraseña se almacena hasheada (SHA-256 + salt).
/// Nunca se guarda en texto plano.
/// </summary>
public class Usuario : EntityBase
{
    public string NombreUsuario { get; set; } = string.Empty;
    public string NombreCompleto { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;

    /// <summary>Hash SHA-256 de la contraseña.</summary>
    public string PasswordHash { get; set; } = string.Empty;

    /// <summary>Salt aleatorio para fortalecer el hash.</summary>
    public string PasswordSalt { get; set; } = string.Empty;

    public int RolId { get; set; }

    /// <summary>Nombre del rol, se llena desde JOIN en el SP de login.</summary>
    public string RolNombre { get; set; } = string.Empty;

    public DateTime? UltimoAcceso { get; set; }
    public bool RequiereCambioPassword { get; set; } = false;
}
