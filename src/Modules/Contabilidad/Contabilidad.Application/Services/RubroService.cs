using Shared.Domain.Common;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Services;

public class RubroService : ServiceBase
{
    private readonly IRubroRepository _repo;
    public RubroService(IRubroRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Rubro>>> GetAllAsync(bool? activo = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(activo));

    public async Task<ServiceResult<Rubro?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<int>> InsertAsync(Rubro r)
    {
        return await ExecuteAsync(async () =>
        {
            Validar(r);
            return await _repo.InsertAsync(r);
        });
    }

    public async Task<ServiceResult> UpdateAsync(Rubro r)
    {
        return await ExecuteAsync(async () =>
        {
            Validar(r);
            await _repo.UpdateAsync(r);
        });
    }

    public async Task<ServiceResult> DeleteAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));

    public async Task<ServiceResult<List<RubroDetalle>>> GetDetalleAsync(int rubroId)
        => await ExecuteAsync(() => _repo.GetDetalleAsync(rubroId));

    public async Task<ServiceResult> GuardarDetalleAsync(int rubroId, List<RubroDetalle> detalle)
    {
        return await ExecuteAsync(async () =>
        {
            if (!detalle.Any(d => d.Lado == "DEBE"))
                throw new InvalidOperationException("El rubro debe tener al menos una línea en el DEBE.");
            if (!detalle.Any(d => d.Lado == "HABER"))
                throw new InvalidOperationException("El rubro debe tener al menos una línea en el HABER.");
            if (detalle.Any(d => d.CuentaId <= 0))
                throw new InvalidOperationException("Todas las líneas deben tener una cuenta contable seleccionada.");

            await _repo.DeleteDetalleByRubroAsync(rubroId);

            for (var i = 0; i < detalle.Count; i++)
            {
                detalle[i].RubroId = rubroId;
                detalle[i].Orden   = i;
                await _repo.InsertDetalleAsync(detalle[i]);
            }
        });
    }

    private static void Validar(Rubro r)
    {
        if (string.IsNullOrWhiteSpace(r.Codigo))
            throw new InvalidOperationException("El código del rubro es obligatorio.");
        if (string.IsNullOrWhiteSpace(r.Nombre))
            throw new InvalidOperationException("El nombre del rubro es obligatorio.");
    }
}
