using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

public class SesionCaja : EntityBase
{
    public int       UsuarioId           { get; set; }
    public string    UsuarioNombre       { get; set; } = string.Empty;

    public int       BodegaId            { get; set; }
    public string?   BodegaNombre        { get; set; }

    public int?      TerminalPOSId       { get; set; }
    public string?   TerminalNombre      { get; set; }

    public int?      SucursalId          { get; set; }
    public string?   SucursalNombre      { get; set; }

    /// <summary>ABIERTA | CERRADA</summary>
    public string    Estado              { get; set; } = "ABIERTA";

    public DateTime  FechaApertura       { get; set; }
    public DateTime? FechaCierre         { get; set; }

    public decimal   MontoApertura       { get; set; }
    public decimal   TotalEfectivo       { get; set; }
    public decimal   TotalTarjeta        { get; set; }
    public decimal   TotalTransferencia  { get; set; }
    public decimal   MontoDeclarado      { get; set; }
    public decimal   Diferencia          { get; set; }
    public string?   ObservacionCierre   { get; set; }

    public List<MovimientoCaja> Movimientos { get; set; } = new();
}
