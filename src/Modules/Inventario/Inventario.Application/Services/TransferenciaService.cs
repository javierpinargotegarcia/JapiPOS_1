using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Domain.Common;

namespace Inventario.Application.Services;

public class TransferenciaService(ITransferenciaRepository repo)
{
    public async Task<ServiceResult<List<Transferencia>>> GetAllAsync()
    {
        try
        {
            var lista = await repo.GetAllAsync();
            return ServiceResult<List<Transferencia>>.Ok(lista);
        }
        catch (Exception ex) { return ServiceResult<List<Transferencia>>.Fail(ex.Message); }
    }

    public async Task<ServiceResult<List<DetalleTransferencia>>> GetDetalleAsync(int transferenciaId)
    {
        try
        {
            var lista = await repo.GetDetalleAsync(transferenciaId);
            return ServiceResult<List<DetalleTransferencia>>.Ok(lista);
        }
        catch (Exception ex) { return ServiceResult<List<DetalleTransferencia>>.Fail(ex.Message); }
    }

    public async Task<ServiceResult<(int Id, string Numero)>> RegistrarAsync(Transferencia t)
    {
        if (t.BodegaOrigenId  <= 0) return ServiceResult<(int, string)>.Fail("Seleccione la bodega de origen.");
        if (t.BodegaDestinoId <= 0) return ServiceResult<(int, string)>.Fail("Seleccione la bodega de destino.");
        if (t.BodegaOrigenId == t.BodegaDestinoId)
            return ServiceResult<(int, string)>.Fail("La bodega origen y destino no pueden ser la misma.");
        if (!t.Detalle.Any())
            return ServiceResult<(int, string)>.Fail("Agregue al menos un producto a la transferencia.");
        if (t.Detalle.Any(d => d.Cantidad <= 0))
            return ServiceResult<(int, string)>.Fail("Todos los productos deben tener cantidad mayor a cero.");
        if (string.IsNullOrWhiteSpace(t.Observacion))
            return ServiceResult<(int, string)>.Fail("La observación es obligatoria.");

        try
        {
            var resultado = await repo.RegistrarAsync(t);
            return ServiceResult<(int, string)>.Ok(resultado);
        }
        catch (Exception ex) { return ServiceResult<(int, string)>.Fail(ex.Message); }
    }
}
