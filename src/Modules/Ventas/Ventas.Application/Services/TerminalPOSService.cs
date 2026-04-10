using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class TerminalPOSService : ServiceBase
{
    private readonly ITerminalPOSRepository _repo;

    public TerminalPOSService(ITerminalPOSRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<TerminalPOS>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<TerminalPOS?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<int>> InsertAsync(TerminalPOS terminal)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(terminal.Nombre))
                throw new InvalidOperationException("El nombre de la terminal es obligatorio.");
            if (terminal.SucursalId <= 0)
                throw new InvalidOperationException("Debe asignar una sucursal a la terminal.");
            if (terminal.BodegaId <= 0)
                throw new InvalidOperationException("Debe asignar una bodega a la terminal.");

            return await _repo.InsertAsync(terminal);
        });
    }

    public async Task<ServiceResult> UpdateAsync(TerminalPOS terminal)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(terminal.Nombre))
                throw new InvalidOperationException("El nombre de la terminal es obligatorio.");
            if (terminal.SucursalId <= 0)
                throw new InvalidOperationException("Debe asignar una sucursal a la terminal.");
            if (terminal.BodegaId <= 0)
                throw new InvalidOperationException("Debe asignar una bodega a la terminal.");

            await _repo.UpdateAsync(terminal);
        });
    }

    public async Task<ServiceResult> DeleteAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
