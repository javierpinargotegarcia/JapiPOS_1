using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

public class Factura : EntityBase
{
    /// <summary>Número interno del sistema para trazabilidad (DOC-000001). Siempre único.</summary>
    public string  DocNumero            { get; set; } = string.Empty;

    /// <summary>Número fiscal real de la factura (001-001-000000001). Vacío si no aplica sucursal.</summary>
    public string  NumeroFactura        { get; set; } = string.Empty;

    /// <summary>DIRECTA | PEDIDO | POS</summary>
    public string  Origen               { get; set; } = "POS";
    /// <summary>PENDIENTE | EMITIDA | ANULADA</summary>
    public string  Estado               { get; set; } = "EMITIDA";

    public int     ClienteId            { get; set; }
    public string  ClienteNombre        { get; set; } = string.Empty;
    public string  ClienteIdentificacion { get; set; } = string.Empty;

    public int     UsuarioId            { get; set; }
    public string  UsuarioNombre        { get; set; } = string.Empty;

    public int?    SesionCajaId         { get; set; }
    public int     BodegaId             { get; set; }
    public string  BodegaNombre         { get; set; } = string.Empty;
    public int?    PedidoId             { get; set; }

    public int?    SucursalId           { get; set; }
    public string  SucursalNombre       { get; set; } = string.Empty;
    public string  SucursalRUC          { get; set; } = string.Empty;
    public string  SucursalRazonSocial  { get; set; } = string.Empty;

    // ── Facturación electrónica SRI ──────────────────────────────────────────

    /// <summary>
    /// Clave de acceso de 49 dígitos generada según algoritmo SRI.
    /// Formato: fechaEmision(8)+tipoDoc(2)+RUC(13)+tipoAmbiente(1)
    ///          +estab(3)+ptoEmis(3)+secuencial(9)+codNumerico(8)
    ///          +tipoEmision(1)+digitoVerificador(1)
    /// </summary>
    public string? ClaveAcceso          { get; set; }

    /// <summary>Número de autorización devuelto por el SRI (igual a ClaveAcceso si autorizada).</summary>
    public string? NumeroAutorizacion   { get; set; }

    /// <summary>Fecha y hora en que el SRI autorizó el comprobante.</summary>
    public DateTime? FechaAutorizacion  { get; set; }

    /// <summary>NO_ENVIADA | PENDIENTE | AUTORIZADA | RECHAZADA | ANULADA_SRI</summary>
    public string EstadoSRI             { get; set; } = "NO_ENVIADA";

    public DateTime FechaEmision        { get; set; } = DateTime.Now;
    public DateTime? FechaEntrega       { get; set; }

    public decimal Subtotal             { get; set; }
    public decimal TotalDescuento       { get; set; }
    public decimal TotalImpuesto        { get; set; }
    public decimal Total                { get; set; }

    /// <summary>EFECTIVO | TARJETA | TRANSFERENCIA | MIXTO</summary>
    public string  FormaPago            { get; set; } = "EFECTIVO";
    /// <summary>CONTADO | CREDITO</summary>
    public string  TipoPago             { get; set; } = "CONTADO";
    public int     DiasCredito          { get; set; }
    public decimal MontoPagado          { get; set; }
    public decimal Cambio               { get; set; }
    /// <summary>Diferencia Total − MontoPagado cuando hay pago parcial en CONTADO.</summary>
    public decimal SaldoPendiente       { get; set; }
    public string? Observacion          { get; set; }

    public List<DetalleFactura> Detalle { get; set; } = new();
    /// <summary>Para multi-pago futuro.</summary>
    public List<Pago>           Pagos   { get; set; } = new();
}
