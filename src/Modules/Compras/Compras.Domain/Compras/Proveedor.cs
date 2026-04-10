using Shared.Domain.Common;

namespace Compras.Domain.Compras;

public class Proveedor : EntityBase
{
    public string Nombre    { get; set; } = string.Empty;
    public string RUC       { get; set; } = string.Empty;
    public string Telefono  { get; set; } = string.Empty;
    public string Email     { get; set; } = string.Empty;
    public string Direccion { get; set; } = string.Empty;
    public bool   Activo    { get; set; } = true;

    /// <summary>Cuenta contable vinculada (Cuentas por Pagar).</summary>
    public int? CuentaContableId { get; set; }
}
