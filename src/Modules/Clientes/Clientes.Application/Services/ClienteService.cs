using Shared.Domain.Common;
using Clientes.Application.Interfaces;
using Clientes.Domain.Clientes;

namespace Clientes.Application.Services;

/// <summary>
/// Servicio de aplicación para el módulo de Clientes.
/// Orquesta las operaciones de negocio y las delega al repositorio.
/// </summary>
public class ClienteService : ServiceBase
{
    private readonly IClienteRepository _clienteRepository;

    public ClienteService(IClienteRepository clienteRepository)
    {
        _clienteRepository = clienteRepository;
    }

    public async Task<ServiceResult<List<Cliente>>> GetAllAsync()
        => await ExecuteAsync(() => _clienteRepository.GetAllAsync());

    public async Task<ServiceResult<List<Cliente>>> SearchAsync(string termino)
        => await ExecuteAsync(() => _clienteRepository.SearchAsync(termino));

    public async Task<ServiceResult<Cliente?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _clienteRepository.GetByIdAsync(id));

    public async Task<ServiceResult<int>> CrearAsync(Cliente cliente)
    {
        return await ExecuteAsync(async () =>
        {
            // Validar que la identificación no exista
            if (!string.IsNullOrWhiteSpace(cliente.Identificacion))
            {
                var existente = await _clienteRepository.GetByIdentificacionAsync(cliente.Identificacion);
                if (existente != null)
                    throw new InvalidOperationException($"Ya existe un cliente con identificación '{cliente.Identificacion}'.");
            }

            return await _clienteRepository.InsertAsync(cliente);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(Cliente cliente)
        => await ExecuteAsync(() => _clienteRepository.UpdateAsync(cliente));

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _clienteRepository.DeleteAsync(id));
}
