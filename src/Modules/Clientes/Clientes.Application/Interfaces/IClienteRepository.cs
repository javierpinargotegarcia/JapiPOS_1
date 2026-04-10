using Clientes.Domain.Clientes;

namespace Clientes.Application.Interfaces;

/// <summary>Contrato del repositorio de Cliente.</summary>
public interface IClienteRepository
{
    Task<List<Cliente>> GetAllAsync();
    Task<List<Cliente>> SearchAsync(string termino);
    Task<Cliente?> GetByIdAsync(int id);
    Task<Cliente?> GetByIdentificacionAsync(string identificacion);
    Task<int> InsertAsync(Cliente cliente);
    Task UpdateAsync(Cliente cliente);
    Task DeleteAsync(int id);
}
