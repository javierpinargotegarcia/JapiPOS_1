using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

/// <summary>
/// Sucursal / Punto de emisión para facturación electrónica (SRI Ecuador).
///
/// Número de factura: {CodigoEstablecimiento}-{PuntoEmision}-{Secuencial9}
/// Ej: 001-001-000000001
///
/// Clave de acceso SRI (49 dígitos):
///   fechaEmision(8) + tipoDoc(2) + RUC(13) + tipoAmbiente(1)
///   + estab(3) + ptoEmis(3) + secuencial(9) + codNumerico(8)
///   + tipoEmision(1) + digitoVerificador(1)
/// </summary>
public class Sucursal : EntityBase
{
    // ── Datos generales ──────────────────────────────────────────────────────

    /// <summary>Nombre descriptivo, ej: "Matriz", "Sucursal Norte".</summary>
    public string Nombre { get; set; } = string.Empty;

    /// <summary>RUC del emisor (13 dígitos).</summary>
    public string RUC { get; set; } = string.Empty;

    /// <summary>Razón social legal del emisor.</summary>
    public string RazonSocial { get; set; } = string.Empty;

    /// <summary>Nombre comercial (opcional, aparece en la factura impresa).</summary>
    public string NombreComercial { get; set; } = string.Empty;

    public string Direccion { get; set; } = string.Empty;
    public string Telefono  { get; set; } = string.Empty;

    // ── Numeración ───────────────────────────────────────────────────────────

    /// <summary>3 dígitos — primer segmento del número: 001-xxx-xxxxxxxxx</summary>
    public string CodigoEstablecimiento { get; set; } = "001";

    /// <summary>3 dígitos — segundo segmento del número: xxx-001-xxxxxxxxx</summary>
    public string PuntoEmision { get; set; } = "001";

    // ── Firma electrónica SRI ────────────────────────────────────────────────

    /// <summary>
    /// Certificado digital .p12 codificado en Base64.
    /// Se carga desde archivo y se almacena en BD para firmar XMLs.
    /// IMPORTANTE: proteger acceso a este campo (no exponer en logs).
    /// </summary>
    public string CertificadoP12Base64 { get; set; } = string.Empty;

    /// <summary>
    /// Contraseña / clave del certificado .p12.
    /// IMPORTANTE: en producción considerar cifrado adicional (DPAPI o Key Vault).
    /// </summary>
    public string ClaveCertificado { get; set; } = string.Empty;

    /// <summary>
    /// Ambiente SRI: 1 = Pruebas (certificación), 2 = Producción.
    /// Afecta la URL del WS y la clave de acceso generada.
    /// </summary>
    public int TipoAmbiente { get; set; } = 1;   // 1=Pruebas por defecto

    /// <summary>
    /// Tipo de emisión: 1 = Emisión normal.
    /// (2 = Emisión por indisponibilidad del sistema — modo offline SRI)
    /// </summary>
    public int TipoEmision { get; set; } = 1;

    // ── Configuración ────────────────────────────────────────────────────────

    /// <summary>Si es la sucursal seleccionada por defecto al crear facturas.</summary>
    public bool EsPrincipal { get; set; } = false;

    // ── Bodega principal ─────────────────────────────────────────────────────

    /// <summary>
    /// Bodega por defecto para esta sucursal.
    /// El Kardex descuenta/ingresa stock en esta bodega al facturar o recibir compras.
    /// </summary>
    public int?   BodegaPrincipalId     { get; set; }
    public string BodegaPrincipalNombre { get; set; } = string.Empty;

    /// <summary>Indica si tiene certificado .p12 cargado (calculado en GetAll, sin exponer el contenido).</summary>
    public bool TieneCertificado { get; set; }
}
