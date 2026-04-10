using System.Security.Cryptography;
using System.Text;
using Shared.Domain.Common;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Services;

/// <summary>
/// Servicio de dominio para la gestión de Usuarios y Autenticación.
///
/// RESPONSABILIDADES:
///   1. Autenticar usuarios (hash de contraseña, validación).
///   2. CRUD de usuarios con validaciones de negocio.
///   3. Gestión de contraseñas (hash + salt).
///
/// DECISIÓN: El hash SHA-256 + salt se aplica AQUÍ en la capa de aplicación,
/// no en la UI ni en la BD. El salt previene ataques con rainbow tables.
/// </summary>
public class UsuarioService : ServiceBase
{
    private readonly IUsuarioRepository _usuarioRepository;

    public UsuarioService(IUsuarioRepository usuarioRepository)
    {
        _usuarioRepository = usuarioRepository;
    }

    /// <summary>
    /// Autentica un usuario con nombre y contraseña.
    /// Retorna el usuario con su rol y permisos, o null si falla.
    /// </summary>
    public async Task<ServiceResult<Usuario>> LoginAsync(string nombreUsuario, string password)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombreUsuario) || string.IsNullOrWhiteSpace(password))
                throw new InvalidOperationException("Usuario y contraseña son requeridos.");

            // Primero obtenemos el usuario para extraer el salt
            // NOTA: El SP valida nombre de usuario Y hash en un solo round-trip
            var usuarioTemp = await _usuarioRepository.GetByCredencialesAsync(
                nombreUsuario.Trim().ToLower(),
                string.Empty); // salt lookup pass

            if (usuarioTemp == null)
                throw new UnauthorizedAccessException("Usuario o contraseña incorrectos.");

            var passwordHash = ComputeHash(password, usuarioTemp.PasswordSalt);

            var usuario = await _usuarioRepository.GetByCredencialesAsync(
                nombreUsuario.Trim().ToLower(),
                passwordHash);

            if (usuario == null || !usuario.Activo)
                throw new UnauthorizedAccessException("Usuario o contraseña incorrectos.");

            // Actualizar último acceso de forma asíncrona (fire & forget seguro)
            _ = _usuarioRepository.UpdateUltimoAccesoAsync(usuario.Id);

            return usuario;
        });
    }

    /// <summary>
    /// Obtiene todos los usuarios activos del sistema.
    /// </summary>
    public async Task<ServiceResult<List<Usuario>>> GetAllAsync()
        => await ExecuteAsync(() => _usuarioRepository.GetAllAsync());

    /// <summary>
    /// Crea un nuevo usuario con contraseña hasheada.
    /// </summary>
    public async Task<ServiceResult<int>> CrearUsuarioAsync(
        string nombreUsuario,
        string nombreCompleto,
        string email,
        string password,
        int rolId)
    {
        return await ExecuteAsync(async () =>
        {
            // Validaciones de negocio
            if (string.IsNullOrWhiteSpace(nombreUsuario))
                throw new InvalidOperationException("El nombre de usuario es requerido.");

            if (password.Length < 6)
                throw new InvalidOperationException("La contraseña debe tener al menos 6 caracteres.");

            var salt = GenerateSalt();
            var hash = ComputeHash(password, salt);

            var usuario = new Usuario
            {
                NombreUsuario    = nombreUsuario.Trim().ToLower(),
                NombreCompleto   = nombreCompleto.Trim(),
                Email            = email.Trim().ToLower(),
                PasswordHash     = hash,
                PasswordSalt     = salt,
                RolId            = rolId,
                RequiereCambioPassword = true // El admin crea y el usuario debe cambiar
            };

            return await _usuarioRepository.InsertAsync(usuario);
        });
    }

    /// <summary>
    /// Actualiza datos de perfil de un usuario (nombre, email, rol, activo).
    /// </summary>
    public async Task<ServiceResult> ActualizarAsync(int id, string nombreCompleto, string email, int rolId, bool activo)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombreCompleto))
                throw new InvalidOperationException("El nombre completo es requerido.");

            var usuario = await _usuarioRepository.GetByIdAsync(id)
                ?? throw new InvalidOperationException("Usuario no encontrado.");

            usuario.NombreCompleto = nombreCompleto.Trim();
            usuario.Email          = email.Trim().ToLower();
            usuario.RolId          = rolId;
            usuario.Activo         = activo;

            await _usuarioRepository.UpdateAsync(usuario);
        });
    }

    /// <summary>
    /// Restablece la contraseña de un usuario desde administración.
    /// El usuario deberá cambiarla en su próximo acceso.
    /// </summary>
    public async Task<ServiceResult> ResetPasswordAsync(int usuarioId, string nuevaPassword)
    {
        return await ExecuteAsync(async () =>
        {
            if (nuevaPassword.Length < 6)
                throw new InvalidOperationException("La contraseña debe tener al menos 6 caracteres.");

            var salt = GenerateSalt();
            var hash = ComputeHash(nuevaPassword, salt);
            await _usuarioRepository.UpdatePasswordAsync(usuarioId, hash, salt, requiereCambio: true);
        });
    }

    /// <summary>
    /// Cambia la contraseña de un usuario.
    /// </summary>
    public async Task<ServiceResult> CambiarPasswordAsync(int usuarioId, string nuevaPassword)
    {
        return await ExecuteAsync(async () =>
        {
            if (nuevaPassword.Length < 6)
                throw new InvalidOperationException("La contraseña debe tener al menos 6 caracteres.");

            var salt = GenerateSalt();
            var hash = ComputeHash(nuevaPassword, salt);
            await _usuarioRepository.UpdatePasswordAsync(usuarioId, hash, salt, requiereCambio: false);
        });
    }

    // =========================================================
    // CRIPTOGRAFÍA
    // =========================================================

    /// <summary>Genera un salt aleatorio de 32 bytes en Base64.</summary>
    private static string GenerateSalt()
    {
        var saltBytes = new byte[32];
        RandomNumberGenerator.Fill(saltBytes);
        return Convert.ToBase64String(saltBytes);
    }

    /// <summary>
    /// Computa SHA-256 de (password + salt).
    /// DECISIÓN: SHA-256 es suficiente para POS internos con salt.
    /// Para sistemas de alta seguridad, migrar a BCrypt o PBKDF2.
    /// </summary>
    private static string ComputeHash(string password, string salt)
    {
        var combined = Encoding.UTF8.GetBytes(password + salt);
        var hash = SHA256.HashData(combined);
        return Convert.ToBase64String(hash);
    }
}
