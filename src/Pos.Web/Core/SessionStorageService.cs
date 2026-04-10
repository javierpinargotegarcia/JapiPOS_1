using System.Text.Json;
using Microsoft.JSInterop;
using Seguridad.Domain.Seguridad;

namespace Pos.Web.Core;

public class SessionStorageService
{
    private const string StorageKey = "japi.pos.session";
    private readonly IJSRuntime _js;

    public SessionStorageService(IJSRuntime js)
    {
        _js = js;
    }

    public async Task GuardarAsync(Usuario usuario, List<MenuItem> menuItems, UsuarioLocal? local = null)
    {
        var snapshot = new SessionSnapshot
        {
            Usuario = new UsuarioSnapshot
            {
                Id             = usuario.Id,
                NombreUsuario  = usuario.NombreUsuario,
                NombreCompleto = usuario.NombreCompleto,
                Email          = usuario.Email,
                RolId          = usuario.RolId,
                RolNombre      = usuario.RolNombre
            },
            MenuItems = menuItems.Select(MapMenuItem).ToList(),
            Local = local == null ? null : new UsuarioLocalSnapshot
            {
                UsuarioId      = local.UsuarioId,
                UsuarioNombre  = local.UsuarioNombre,
                NombreCompleto = local.NombreCompleto,
                RolNombre      = local.RolNombre,
                SucursalId     = local.SucursalId,
                SucursalNombre = local.SucursalNombre,
                BodegaId       = local.BodegaId,
                BodegaNombre   = local.BodegaNombre,
                TerminalId     = local.TerminalId,
                TerminalNombre = local.TerminalNombre,
            }
        };

        try
        {
            var json = JsonSerializer.Serialize(snapshot);
            await _js.InvokeVoidAsync("sessionStore.set", StorageKey, json);
        }
        catch (JSException)
        {
            // Si JS falla (cache viejo, desconexión, etc.), no bloquear login.
        }
        catch (InvalidOperationException)
        {
            // Puede ocurrir cuando aún no hay circuito interactivo listo.
        }
    }

    public async Task<bool> RestaurarAsync(SessionContext session)
    {
        try
        {
            var json = await _js.InvokeAsync<string?>("sessionStore.get", StorageKey);
            if (string.IsNullOrWhiteSpace(json)) return false;

            var snapshot = JsonSerializer.Deserialize<SessionSnapshot>(json);
            if (snapshot?.Usuario == null) return false;

            var usuario = new Usuario
            {
                Id = snapshot.Usuario.Id,
                NombreUsuario = snapshot.Usuario.NombreUsuario,
                NombreCompleto = snapshot.Usuario.NombreCompleto,
                Email = snapshot.Usuario.Email,
                RolId = snapshot.Usuario.RolId,
                RolNombre = snapshot.Usuario.RolNombre
            };

            var menu = snapshot.MenuItems.Select(MapMenuItem).ToList();
            // S.5: al restaurar desde storage no tenemos SessionId ni config de timeout
            // (el usuario ya tiene sesión activa del login original).
            // Se usa Guid.Empty para que el timer de MainLayout funcione con los valores por defecto.
            session.IniciarSesion(usuario, menu, Guid.Empty);

            if (snapshot.Local != null)
            {
                var loc = snapshot.Local;
                session.SetLocal(new UsuarioLocal
                {
                    UsuarioId      = loc.UsuarioId,
                    UsuarioNombre  = loc.UsuarioNombre,
                    NombreCompleto = loc.NombreCompleto,
                    RolNombre      = loc.RolNombre,
                    SucursalId     = loc.SucursalId,
                    SucursalNombre = loc.SucursalNombre,
                    BodegaId       = loc.BodegaId,
                    BodegaNombre   = loc.BodegaNombre,
                    TerminalId     = loc.TerminalId,
                    TerminalNombre = loc.TerminalNombre,
                });
            }

            return true;
        }
        catch
        {
            return false;
        }
    }

    public async Task LimpiarAsync()
    {
        try
        {
            await _js.InvokeVoidAsync("sessionStore.remove", StorageKey);
        }
        catch (JSException)
        {
            // Evitar que logout termine en error de circuito por JS.
        }
        catch (InvalidOperationException)
        {
            // Ignorar en etapas sin JS runtime interactivo.
        }
    }

    private static MenuItemSnapshot MapMenuItem(MenuItem item)
    {
        return new MenuItemSnapshot
        {
            Id = item.Id,
            ParentId = item.ParentId,
            Titulo = item.Titulo,
            Icono = item.Icono,
            ViewModelTarget = item.ViewModelTarget,
            ModuloCodigo = item.ModuloCodigo,
            Orden = item.Orden,
            Hijos = item.Hijos.Select(MapMenuItem).ToList()
        };
    }

    private static MenuItem MapMenuItem(MenuItemSnapshot item)
    {
        return new MenuItem
        {
            Id = item.Id,
            ParentId = item.ParentId,
            Titulo = item.Titulo,
            Icono = item.Icono,
            ViewModelTarget = item.ViewModelTarget,
            ModuloCodigo = item.ModuloCodigo,
            Orden = item.Orden,
            Hijos = item.Hijos.Select(MapMenuItem).ToList()
        };
    }

    private sealed class SessionSnapshot
    {
        public UsuarioSnapshot?      Usuario   { get; set; }
        public List<MenuItemSnapshot> MenuItems { get; set; } = new();
        public UsuarioLocalSnapshot? Local      { get; set; }
    }

    private sealed class UsuarioLocalSnapshot
    {
        public int     UsuarioId      { get; set; }
        public string  UsuarioNombre  { get; set; } = string.Empty;
        public string  NombreCompleto { get; set; } = string.Empty;
        public string  RolNombre      { get; set; } = string.Empty;
        public int?    SucursalId     { get; set; }
        public string  SucursalNombre { get; set; } = "Todas";
        public int?    BodegaId       { get; set; }
        public string  BodegaNombre   { get; set; } = "Todas";
        public int?    TerminalId     { get; set; }
        public string  TerminalNombre { get; set; } = "Todas";
    }

    private sealed class UsuarioSnapshot
    {
        public int Id { get; set; }
        public string NombreUsuario { get; set; } = string.Empty;
        public string NombreCompleto { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public int RolId { get; set; }
        public string RolNombre { get; set; } = string.Empty;
    }

    private sealed class MenuItemSnapshot
    {
        public int Id { get; set; }
        public int? ParentId { get; set; }
        public string Titulo { get; set; } = string.Empty;
        public string Icono { get; set; } = string.Empty;
        public string ViewModelTarget { get; set; } = string.Empty;
        public string ModuloCodigo { get; set; } = string.Empty;
        public int Orden { get; set; }
        public List<MenuItemSnapshot> Hijos { get; set; } = new();
    }
}