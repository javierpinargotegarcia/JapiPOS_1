namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Representa un ítem del menú principal cargado dinámicamente desde BD.
/// DECISIÓN: El menú NO está hardcodeado en XAML. Se construye en tiempo
/// de ejecución según el rol del usuario logueado. Esto permite agregar
/// nuevos módulos sin recompilar la UI.
/// </summary>
public class MenuItem
{
    public int Id { get; set; }
    public int? ParentId { get; set; }
    public string Titulo { get; set; } = string.Empty;

    /// <summary>
    /// Nombre del ícono (ej: "package", "cart", "users").
    /// Se mapea a un ResourceDictionary de íconos en el proyecto UI.
    /// </summary>
    public string Icono { get; set; } = string.Empty;

    /// <summary>
    /// Nombre del ViewModel que se debe navegar al hacer click.
    /// Ej: "ProductosViewModel" → se resuelve vía IoC container.
    /// </summary>
    public string ViewModelTarget { get; set; } = string.Empty;

    /// <summary>Código del módulo para verificación de permisos.</summary>
    public string ModuloCodigo { get; set; } = string.Empty;

    /// <summary>Orden de aparición en el menú.</summary>
    public int Orden { get; set; }

    /// <summary>Hijos del menú (submenú). Se llena en la capa de aplicación.</summary>
    public List<MenuItem> Hijos { get; set; } = new();

    /// <summary>Indica si tiene submenús.</summary>
    public bool TieneHijos => Hijos.Any();

    /// <summary>
    /// Geometría SVG resuelta en tiempo de ejecución desde el ResourceDictionary.
    /// Se llena en NavigationService.NavigateToByName() buscando "Icon{Icono}" en los recursos.
    /// TIPO object para que el ContentControl Tag pueda recibir StreamGeometry.
    /// </summary>
    public object? IconGeometry { get; set; }
}
