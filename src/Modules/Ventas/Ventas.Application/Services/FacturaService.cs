using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class FacturaService : ServiceBase
{
    private readonly IFacturaRepository      _repo;
    private readonly ISesionCajaRepository   _cajaRepo;
    private readonly IStockConsultaRepository _stockRepo;
    // S.4: porcentaje máximo de descuento por línea (configurado en VentasConfig:DescuentoMaximoPct)
    private readonly decimal _descuentoMaximoPct;

    public FacturaService(
        IFacturaRepository repo,
        ISesionCajaRepository cajaRepo,
        IStockConsultaRepository stockRepo,
        decimal descuentoMaximoPct = 30m)
    {
        _repo               = repo;
        _cajaRepo           = cajaRepo;
        _stockRepo          = stockRepo;
        _descuentoMaximoPct = descuentoMaximoPct;
    }

    public async Task<ServiceResult<List<Factura>>> GetAllAsync(
        DateTime? desde = null, DateTime? hasta = null, string? origen = null,
        int? clienteId = null, int? productoId = null, string? estado = null)
    {
        // Normalizar a medianoche: el SP usa < DATEADD(DAY,1,@Hasta) → incluye todo el último día
        var desdeN = desde?.Date;
        var hastaN = hasta?.Date;
        return await ExecuteAsync(() => _repo.GetAllAsync(desdeN, hastaN, origen, clienteId, productoId, estado));
    }

    public async Task<ServiceResult<Factura?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<List<DetalleFactura>>> GetDetalleAsync(int facturaId)
        => await ExecuteAsync(() => _repo.GetDetalleAsync(facturaId));

    public async Task<ServiceResult<(int Id, string Numero)>> InsertAsync(Factura f)
    {
        return await ExecuteAsync(async () =>
        {
            if (f.ClienteId <= 0)
                throw new InvalidOperationException("Debe seleccionar un cliente.");
            if (f.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (f.Detalle == null || f.Detalle.Count == 0)
                throw new InvalidOperationException("Debe agregar al menos un producto al detalle.");
            if (f.Detalle.Any(d => d.Cantidad <= 0))
                throw new InvalidOperationException("Todas las cantidades deben ser mayores a cero.");
            if (f.Detalle.Any(d => d.PrecioUnitario <= 0))
                throw new InvalidOperationException("Todos los precios deben ser mayores a cero.");
            // S.4: límite de descuento por línea (configurable en VentasConfig:DescuentoMaximoPct)
            var lineaExcesiva = f.Detalle.FirstOrDefault(d => d.PorcentajeDescuento > _descuentoMaximoPct);
            if (lineaExcesiva is not null)
                throw new InvalidOperationException(
                    $"El descuento del {lineaExcesiva.PorcentajeDescuento:0.##}% en '{lineaExcesiva.ProductoNombre}' supera el máximo permitido ({_descuentoMaximoPct:0.##}%).");
            if (f.Estado == "EMITIDA" && f.MontoPagado < 0)
                throw new InvalidOperationException("El monto pagado no puede ser negativo.");

            // A.3: Validaciones de negocio con consulta a DB (solo para facturas EMITIDAS)
            if (f.Estado == "EMITIDA")
            {
                // (1) Verificar que el usuario tiene caja abierta
                var sesion = await _cajaRepo.GetSesionActivaAsync(f.UsuarioId);
                if (sesion == null)
                    throw new InvalidOperationException(
                        "No hay caja abierta para este usuario. Abra una sesión de caja antes de facturar.");

                // (2) Verificar stock disponible por cada línea
                foreach (var linea in f.Detalle)
                {
                    var stockDisp = await _stockRepo.GetStockDisponibleAsync(linea.ProductoId, f.BodegaId);
                    if (stockDisp < linea.Cantidad)
                        throw new InvalidOperationException(
                            $"Stock insuficiente para '{linea.ProductoNombre}': disponible {stockDisp:0.##}, solicitado {linea.Cantidad:0.##}.");
                }
            }

            return await _repo.InsertAsync(f);
        });
    }

    public async Task<ServiceResult> AnularAsync(int id, int usuarioId, string motivo)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(motivo))
                throw new InvalidOperationException("Debe indicar el motivo de anulación.");
            await _repo.AnularAsync(id, usuarioId, motivo);
        });
    }

    public async Task<ServiceResult> CambiarEstadoAsync(int id, string nuevoEstado, int usuarioId)
        => await ExecuteAsync(() => _repo.CambiarEstadoAsync(id, nuevoEstado, usuarioId));

    public async Task<ServiceResult> EmitirAsync(
        int id, string formaPago, string tipoPago, int diasCredito,
        decimal montoPagado, int? sesionCajaId, int usuarioId)
    {
        return await ExecuteAsync(async () =>
        {
            if (montoPagado < 0)
                throw new InvalidOperationException("El monto pagado no puede ser negativo.");
            await _repo.EmitirAsync(id, formaPago, tipoPago, diasCredito, montoPagado, sesionCajaId, usuarioId);
        });
    }

    public async Task<ServiceResult> UpdatePedidoAsync(
        int id, int bodegaId, string? observacion, DateTime? fechaEntrega,
        int usuarioId, List<DetalleFactura> detalle)
    {
        return await ExecuteAsync(async () =>
        {
            if (bodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (detalle == null || detalle.Count == 0)
                throw new InvalidOperationException("Debe agregar al menos un producto.");
            if (detalle.Any(d => d.Cantidad <= 0))
                throw new InvalidOperationException("Todas las cantidades deben ser mayores a cero.");
            await _repo.UpdatePedidoAsync(id, bodegaId, observacion, fechaEntrega, usuarioId, detalle);
        });
    }

    public async Task<ServiceResult<List<TopProductoVenta>>> GetTopProductosAsync(
        DateTime desde, DateTime hasta, int top = 10)
        => await ExecuteAsync(() => _repo.GetTopProductosAsync(desde, hasta, top));
}
