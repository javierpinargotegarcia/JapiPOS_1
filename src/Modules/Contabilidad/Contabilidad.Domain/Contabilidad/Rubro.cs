using Shared.Domain.Common;

namespace Contabilidad.Domain.Contabilidad;

public class Rubro : EntityBase
{
    public string Codigo     { get; set; } = string.Empty;
    public string Nombre     { get; set; } = string.Empty;
    public int    NumLineas  { get; set; }

    public List<RubroDetalle> Detalle { get; set; } = new();
}
