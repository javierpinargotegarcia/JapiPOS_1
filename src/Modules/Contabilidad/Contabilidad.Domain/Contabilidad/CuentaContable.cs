using Shared.Domain.Common;

namespace Contabilidad.Domain.Contabilidad;

public class CuentaContable : EntityBase
{
    public string  Codigo       { get; set; } = string.Empty;
    public string  Nombre       { get; set; } = string.Empty;
    public int     Nivel        { get; set; } = 1;
    public int?    ParentId     { get; set; }
    public string? ParentCodigo { get; set; }
    public string? ParentNombre { get; set; }

    /// <summary>ACTIVO | PASIVO | PATRIMONIO | INGRESO | GASTO | COSTO</summary>
    public string  Tipo        { get; set; } = "ACTIVO";

    /// <summary>DEUDORA | ACREEDORA</summary>
    public string  Naturaleza  { get; set; } = "DEUDORA";

    public string? Descripcion { get; set; }
    public bool    Activo      { get; set; } = true;

    public List<CuentaContable> Hijos { get; set; } = new();
}
