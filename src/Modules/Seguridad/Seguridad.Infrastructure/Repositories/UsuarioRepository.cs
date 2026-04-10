using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

/// <summary>
/// Repositorio concreto para la entidad Usuario.
/// RESPONSABILIDAD: Solo interactúa con la BD. Mapea DataReader → Usuario.
/// No contiene lógica de negocio (eso va en el Servicio).
/// </summary>
public class UsuarioRepository : RepositoryBase, IUsuarioRepository
{
    public UsuarioRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    /// <summary>
    /// Obtiene un usuario por credenciales para el proceso de login.
    /// SP: sp_Usuario_GetByCredentials
    /// </summary>
    public async Task<Usuario?> GetByCredencialesAsync(string nombreUsuario, string passwordHash)
    {
        var parameters = new[]
        {
            new SqlParameter("@NombreUsuario", nombreUsuario),
            new SqlParameter("@PasswordHash", passwordHash)
        };

        return await ExecuteReaderSingleAsync(
            "Seguridad.sp_Usuario_GetByCredentials",
            MapToUsuario,
            parameters);
    }

    /// <summary>
    /// Retorna todos los usuarios activos del sistema.
    /// SP: sp_Usuario_GetAll
    /// </summary>
    public async Task<List<Usuario>> GetAllAsync()
    {
        return await ExecuteReaderAsync(
            "Seguridad.sp_Usuario_GetAll",
            MapToUsuario);
    }

    /// <summary>
    /// Obtiene un usuario por su ID.
    /// SP: sp_Usuario_GetById
    /// </summary>
    public async Task<Usuario?> GetByIdAsync(int id)
    {
        var parameters = new[]
        {
            new SqlParameter("@Id", id)
        };

        return await ExecuteReaderSingleAsync(
            "Seguridad.sp_Usuario_GetById",
            MapToUsuario,
            parameters);
    }

    /// <summary>
    /// Inserta un nuevo usuario.
    /// SP: sp_Usuario_Insert — retorna el nuevo ID.
    /// </summary>
    public async Task<int> InsertAsync(Usuario usuario)
    {
        var parameters = new[]
        {
            new SqlParameter("@NombreUsuario",    usuario.NombreUsuario),
            new SqlParameter("@NombreCompleto",   usuario.NombreCompleto),
            new SqlParameter("@Email",            usuario.Email),
            new SqlParameter("@PasswordHash",     usuario.PasswordHash),
            new SqlParameter("@PasswordSalt",     usuario.PasswordSalt),
            new SqlParameter("@RolId",            usuario.RolId)
        };

        return await ExecuteScalarAsync<int?>("Seguridad.sp_Usuario_Insert", parameters) ?? 0;
    }

    /// <summary>
    /// Actualiza datos de un usuario existente.
    /// SP: sp_Usuario_Update
    /// </summary>
    public async Task UpdateAsync(Usuario usuario)
    {
        var parameters = new[]
        {
            new SqlParameter("@Id",             usuario.Id),
            new SqlParameter("@NombreCompleto", usuario.NombreCompleto),
            new SqlParameter("@Email",          usuario.Email),
            new SqlParameter("@RolId",          usuario.RolId),
            new SqlParameter("@Activo",         usuario.Activo)
        };

        await ExecuteNonQueryAsync("Seguridad.sp_Usuario_Update", parameters);
    }

    /// <summary>
    /// Soft-delete: marca el usuario como inactivo.
    /// SP: sp_Usuario_Delete
    /// </summary>
    public async Task DeleteAsync(int id)
    {
        var parameters = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Seguridad.sp_Usuario_Delete", parameters);
    }

    /// <summary>
    /// Actualiza la fecha del último acceso (llamado tras login exitoso).
    /// SP: sp_Usuario_UpdateUltimoAcceso
    /// </summary>
    public async Task UpdateUltimoAccesoAsync(int usuarioId)
    {
        var parameters = new[] { new SqlParameter("@UsuarioId", usuarioId) };
        await ExecuteNonQueryAsync("Seguridad.sp_Usuario_UpdateUltimoAcceso", parameters);
    }

    public async Task UpdatePasswordAsync(int id, string hash, string salt, bool requiereCambio)
    {
        var parameters = new[]
        {
            new SqlParameter("@Id",                    id),
            new SqlParameter("@PasswordHash",          hash),
            new SqlParameter("@PasswordSalt",          salt),
            new SqlParameter("@RequiereCambioPassword", requiereCambio)
        };
        await ExecuteNonQueryAsync("Seguridad.sp_Usuario_UpdatePassword", parameters);
    }

    // =========================================================
    // MAPEO: SqlDataReader → Entidad Usuario
    // =========================================================
    private static Usuario MapToUsuario(SqlDataReader r) => new()
    {
        Id               = GetInt(r, "Id"),
        NombreUsuario    = GetString(r, "NombreUsuario"),
        NombreCompleto   = GetString(r, "NombreCompleto"),
        Email            = GetString(r, "Email"),
        PasswordHash     = GetString(r, "PasswordHash"),
        PasswordSalt     = GetString(r, "PasswordSalt"),
        RolId            = GetInt(r, "RolId"),
        RolNombre        = GetString(r, "RolNombre"),
        UltimoAcceso     = GetDateTimeNullable(r, "UltimoAcceso"),
        Activo           = GetBool(r, "Activo"),
        FechaCreacion    = GetDateTime(r, "FechaCreacion"),
        RequiereCambioPassword = GetBool(r, "RequiereCambioPassword")
    };
}
