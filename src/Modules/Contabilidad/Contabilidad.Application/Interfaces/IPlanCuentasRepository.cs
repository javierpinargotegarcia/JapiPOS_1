using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Interfaces;

public interface IPlanCuentasRepository
{
    Task<List<CuentaContable>> GetAllAsync(bool? activo = null, string? tipo = null);
    Task<CuentaContable?>      GetByIdAsync(int id);
    Task<int>                  InsertAsync(CuentaContable c);
    Task                       UpdateAsync(CuentaContable c);
    Task                       DeleteAsync(int id);
    Task<int>                  ImportarJsonAsync(string json, int usuarioId);
}
