using Microsoft.Data.SqlClient;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Contabilidad.Infrastructure.Repositories;

public class RubroEventoRepository : RepositoryBase, IRubroEventoRepository
{
    public RubroEventoRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<RubroEvento>> GetAllAsync()
        => await ExecuteReaderAsync("Contabilidad.sp_RubroEvento_GetAll", MapRubroEvento);

    public async Task SaveAsync(RubroEvento ev)
    {
        var p = new[]
        {
            new SqlParameter("@TipoEvento", ev.TipoEvento),
            new SqlParameter("@RubroId",    ev.RubroId.HasValue ? (object)ev.RubroId.Value : DBNull.Value),
            new SqlParameter("@Activo",     ev.Activo),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_RubroEvento_Save", p);
    }

    private static RubroEvento MapRubroEvento(SqlDataReader r) => new()
    {
        TipoEvento  = GetString(r, "TipoEvento"),
        Descripcion = GetString(r, "Descripcion"),
        RubroId     = r["RubroId"] == DBNull.Value ? null : (int?)Convert.ToInt32(r["RubroId"]),
        RubroCodigo = GetString(r, "RubroCodigo"),
        RubroNombre = GetString(r, "RubroNombre"),
        Activo      = GetBool(r, "Activo"),
    };
}
