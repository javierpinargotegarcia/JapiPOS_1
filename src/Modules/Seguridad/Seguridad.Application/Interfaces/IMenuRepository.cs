using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

/// <summary>Contrato del repositorio de Menú dinámico.</summary>
public interface IMenuRepository
{
    Task<List<MenuItem>> GetMenuByRolAsync(int rolId);
    Task<Permiso?> GetPermisoAsync(int rolId, int menuId);
}
