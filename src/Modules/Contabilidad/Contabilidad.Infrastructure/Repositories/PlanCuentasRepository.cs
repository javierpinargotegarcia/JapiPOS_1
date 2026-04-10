using Microsoft.Data.SqlClient;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Contabilidad.Infrastructure.Repositories;

public class PlanCuentasRepository : RepositoryBase, IPlanCuentasRepository
{
    public PlanCuentasRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<CuentaContable>> GetAllAsync(bool? activo = null, string? tipo = null)
    {
        var p = new[]
        {
            new SqlParameter("@Activo", activo.HasValue ? (object)activo.Value : DBNull.Value),
            new SqlParameter("@Tipo",   (object?)tipo ?? DBNull.Value),
        };
        return await ExecuteReaderAsync("Contabilidad.sp_PlanCuentas_GetAll", Map, p);
    }

    public async Task<CuentaContable?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Contabilidad.sp_PlanCuentas_GetById", Map, p);
    }

    public async Task<int> InsertAsync(CuentaContable c)
    {
        var p = new[]
        {
            new SqlParameter("@Codigo",      c.Codigo),
            new SqlParameter("@Nombre",      c.Nombre),
            new SqlParameter("@Tipo",        c.Tipo),
            new SqlParameter("@Naturaleza",  c.Naturaleza),
            new SqlParameter("@ParentId",    (object?)c.ParentId ?? DBNull.Value),
            new SqlParameter("@Descripcion", (object?)c.Descripcion ?? DBNull.Value),
        };
        return await ExecuteScalarAsync<int>("Contabilidad.sp_PlanCuentas_Insert", p);
    }

    public async Task UpdateAsync(CuentaContable c)
    {
        var p = new[]
        {
            new SqlParameter("@Id",          c.Id),
            new SqlParameter("@Codigo",      c.Codigo),
            new SqlParameter("@Nombre",      c.Nombre),
            new SqlParameter("@Tipo",        c.Tipo),
            new SqlParameter("@Naturaleza",  c.Naturaleza),
            new SqlParameter("@ParentId",    (object?)c.ParentId ?? DBNull.Value),
            new SqlParameter("@Descripcion", (object?)c.Descripcion ?? DBNull.Value),
            new SqlParameter("@Activo",      c.Activo),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_PlanCuentas_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Contabilidad.sp_PlanCuentas_Delete", p);
    }

    public async Task<int> ImportarJsonAsync(string json, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Json",      json),
            new SqlParameter("@UsuarioId", usuarioId),
        };
        return await ExecuteScalarAsync<int>("Contabilidad.sp_PlanCuentas_ImportarJSON", p);
    }

    private static CuentaContable Map(SqlDataReader r) => new()
    {
        Id           = GetInt(r, "Id"),
        Codigo       = GetString(r, "Codigo"),
        Nombre       = GetString(r, "Nombre"),
        Nivel        = GetInt(r, "Nivel"),
        ParentId     = r["ParentId"] == DBNull.Value ? null : GetInt(r, "ParentId"),
        ParentCodigo = GetStringNullable(r, "ParentCodigo"),
        ParentNombre = GetStringNullable(r, "ParentNombre"),
        Tipo         = GetString(r, "Tipo"),
        Naturaleza   = GetString(r, "Naturaleza"),
        Descripcion  = GetStringNullable(r, "Descripcion"),
        Activo       = GetBool(r, "Activo"),
        FechaCreacion= GetDateTime(r, "FechaCreacion"),
    };
}
