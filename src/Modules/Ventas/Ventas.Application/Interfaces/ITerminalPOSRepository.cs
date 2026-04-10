using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface ITerminalPOSRepository
{
    Task<List<TerminalPOS>> GetAllAsync();
    Task<TerminalPOS?>      GetByIdAsync(int id);
    Task<int>               InsertAsync(TerminalPOS terminal);
    Task                    UpdateAsync(TerminalPOS terminal);
    Task                    DeleteAsync(int id);
}
