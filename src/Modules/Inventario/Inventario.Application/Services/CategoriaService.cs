using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

/// <summary>Servicio de categorías de productos.</summary>
public class CategoriaService : ServiceBase
{
    private readonly ICategoriaRepository _repo;

    public CategoriaService(ICategoriaRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Categoria>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<int>> CrearAsync(Categoria categoria)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(categoria.Nombre))
                throw new InvalidOperationException("El nombre de la categoría es requerido.");
            return await _repo.InsertAsync(categoria);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(Categoria categoria)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(categoria.Nombre))
                throw new InvalidOperationException("El nombre de la categoría es requerido.");
            await _repo.UpdateAsync(categoria);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
