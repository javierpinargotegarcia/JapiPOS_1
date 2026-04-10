using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class SecuenciaDocumentoRepository : RepositoryBase, ISecuenciaDocumentoRepository
{
    public SecuenciaDocumentoRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<SecuenciaDocumento>> GetAllAsync()
        => await ExecuteReaderAsync("Configuracion.sp_SecuenciaDocumento_GetAll", Map);

    public async Task ActualizarAsync(SecuenciaDocumento s)
    {
        var p = new[]
        {
            new SqlParameter("@TipoDocumento", s.TipoDocumento),
            new SqlParameter("@Descripcion",   s.Descripcion),
            new SqlParameter("@Prefijo",        s.Prefijo),
            new SqlParameter("@Longitud",       s.Longitud),
            new SqlParameter("@ValorActual",    s.ValorActual),
            new SqlParameter("@Activo",         s.Activo)
        };
        await ExecuteNonQueryAsync("Configuracion.sp_SecuenciaDocumento_Update", p);
    }

    private static SecuenciaDocumento Map(SqlDataReader r) => new()
    {
        Id                = GetInt(r, "Id"),
        TipoDocumento     = GetString(r, "TipoDocumento"),
        Descripcion       = GetString(r, "Descripcion"),
        Prefijo           = GetString(r, "Prefijo"),
        Longitud          = GetInt(r, "Longitud"),
        ValorActual       = GetInt(r, "ValorActual"),
        Activo            = r["Activo"] != DBNull.Value && Convert.ToBoolean(r["Activo"]),
        FechaModificacion = GetDateTime(r, "FechaModificacion")
    };
}
