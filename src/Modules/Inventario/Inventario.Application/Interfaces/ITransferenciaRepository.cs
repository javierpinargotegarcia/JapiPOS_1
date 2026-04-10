using Inventario.Domain.Inventario;
using Shared.Domain.Common;

namespace Inventario.Application.Interfaces;

public interface ITransferenciaRepository
{
    Task<List<Transferencia>> GetAllAsync();
    Task<List<DetalleTransferencia>> GetDetalleAsync(int transferenciaId);
    Task<(int Id, string Numero)> RegistrarAsync(Transferencia transferencia);
}
