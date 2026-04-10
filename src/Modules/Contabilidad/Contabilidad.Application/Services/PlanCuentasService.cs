using Shared.Domain.Common;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Services;

public class PlanCuentasService : ServiceBase
{
    private readonly IPlanCuentasRepository _repo;
    public PlanCuentasService(IPlanCuentasRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<CuentaContable>>> GetAllAsync(bool? activo = null, string? tipo = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(activo, tipo));

    public async Task<ServiceResult<CuentaContable?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<int>> InsertAsync(CuentaContable c)
    {
        return await ExecuteAsync(async () =>
        {
            ValidarCuenta(c);
            return await _repo.InsertAsync(c);
        });
    }

    public async Task<ServiceResult> UpdateAsync(CuentaContable c)
    {
        return await ExecuteAsync(async () =>
        {
            ValidarCuenta(c);
            await _repo.UpdateAsync(c);
        });
    }

    public async Task<ServiceResult> DeleteAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));

    public async Task<ServiceResult<int>> ImportarJsonAsync(string json, int usuarioId)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(json))
                throw new InvalidOperationException("El JSON no puede estar vacío.");
            return await _repo.ImportarJsonAsync(json, usuarioId);
        });
    }

    private static void ValidarCuenta(CuentaContable c)
    {
        if (string.IsNullOrWhiteSpace(c.Codigo))
            throw new InvalidOperationException("El código de la cuenta es obligatorio.");
        if (string.IsNullOrWhiteSpace(c.Nombre))
            throw new InvalidOperationException("El nombre de la cuenta es obligatorio.");
    }
}
