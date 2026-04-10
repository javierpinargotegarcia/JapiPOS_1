using Shared.Domain.Common;

namespace Clientes.Domain.Clientes;

/// <summary>
/// Entidad Cliente del sistema POS.
/// DECISIÓN: Incluimos datos fiscales desde el inicio para soportar
/// emisión de facturas con datos del cliente (requerimiento tributario).
/// </summary>
public class Cliente : EntityBase
{
    /// <summary>RUC, Cédula o Pasaporte según país.</summary>
    public string Identificacion { get; set; } = string.Empty;

    /// <summary>Tipo de identificación: RUC, CED, PAS, CF (Consumidor Final)</summary>
    public string TipoIdentificacion { get; set; } = "CF";

    public string NombreCompleto { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? Telefono { get; set; }
    public string? Direccion { get; set; }
    public string? Ciudad { get; set; }

    /// <summary>Límite de crédito (0 = solo contado).</summary>
    public decimal LimiteCredito { get; set; } = 0;

    /// <summary>Saldo deudor actual.</summary>
    public decimal SaldoDeudor { get; set; } = 0;

    /// <summary>Categoría de cliente: REGULAR, VIP, MAYORISTA</summary>
    public string Categoria { get; set; } = "REGULAR";

    /// <summary>Cuenta contable vinculada (Cuentas por Cobrar).</summary>
    public int? CuentaContableId { get; set; }
}
