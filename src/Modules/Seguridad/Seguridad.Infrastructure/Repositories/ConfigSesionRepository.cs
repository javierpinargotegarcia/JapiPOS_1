using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;
using System.Data;

namespace Seguridad.Infrastructure.Repositories;

public class ConfigSesionRepository : RepositoryBase, IConfigSesionRepository
{
    public ConfigSesionRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<ConfiguracionSesion>> GetAllAsync()
        => await ExecuteReaderAsync("Seguridad.sp_ConfigSesion_GetAll", MapFull);

    public async Task<ConfiguracionSesion?> GetByRolAsync(int rolId)
    {
        var p = new[] { new SqlParameter("@RolId", rolId) };
        return await ExecuteReaderSingleAsync("Seguridad.sp_ConfigSesion_GetByRol", MapMinimal, p);
    }

    public async Task UpdateAsync(ConfiguracionSesion c, int modificadoPorId)
    {
        var p = new[]
        {
            new SqlParameter("@RolId",                       c.RolId),
            new SqlParameter("@TiempoInactividadMin",        c.TiempoInactividadMin),
            new SqlParameter("@MinutosAvisoExpiracion",      c.MinutosAvisoExpiracion),
            new SqlParameter("@MaxSesionesPorUsuario",       c.MaxSesionesPorUsuario),
            new SqlParameter("@PermitirMultiplesDispositivos", c.PermitirMultiplesDispositivos),
            new SqlParameter("@ModificadoPorId",             modificadoPorId),
        };
        await ExecuteNonQueryAsync("Seguridad.sp_ConfigSesion_Update", p);
    }

    private static ConfiguracionSesion MapFull(SqlDataReader r) => new()
    {
        RolId                         = GetInt(r, "RolId"),
        RolNombre                     = GetString(r, "RolNombre"),
        EsRolSistema                  = GetBool(r, "EsRolSistema"),
        TiempoInactividadMin          = GetInt(r, "TiempoInactividadMin"),
        MinutosAvisoExpiracion        = GetInt(r, "MinutosAvisoExpiracion"),
        MaxSesionesPorUsuario         = GetInt(r, "MaxSesionesPorUsuario"),
        PermitirMultiplesDispositivos = GetBool(r, "PermitirMultiplesDispositivos"),
        FechaModificacion             = GetDateTime(r, "FechaModificacion"),
        ModificadoPor                 = GetString(r, "ModificadoPor"),
    };

    // Mapper reducido para sp_ConfigSesion_GetByRol (solo devuelve 5 columnas)
    private static ConfiguracionSesion MapMinimal(SqlDataReader r) => new()
    {
        RolId                         = GetInt(r, "RolId"),
        TiempoInactividadMin          = GetInt(r, "TiempoInactividadMin"),
        MinutosAvisoExpiracion        = GetInt(r, "MinutosAvisoExpiracion"),
        MaxSesionesPorUsuario         = GetInt(r, "MaxSesionesPorUsuario"),
        PermitirMultiplesDispositivos = GetBool(r, "PermitirMultiplesDispositivos"),
    };
}
