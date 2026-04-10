using Microsoft.AspNetCore.Components;
using Contabilidad.Application.Services;
using Contabilidad.Domain.Contabilidad;

namespace Pos.Web.Components.Pages.Contabilidad;

public class ConfigContableViewModel : ComponentBase
{
    [Inject] protected RubroEventoService EventoSvc { get; set; } = null!;
    [Inject] protected RubroService       RubroSvc  { get; set; } = null!;

    protected List<RubroEvento> eventos  = new();
    protected List<Rubro>       rubros   = new();
    protected bool   cargando            = false;
    protected string mensajeOk           = "";
    protected string mensajeError        = "";

    // Etiquetas amigables para mostrar el nombre del evento en pantalla
    protected static readonly Dictionary<string, string> EtiquetaEvento = new()
    {
        ["VENTA"]      = "Factura de Venta",
        ["COMPRA"]     = "Factura de Compra",
        ["DEV_VENTA"]  = "Devolución de Venta",
        ["DEV_COMPRA"] = "Devolución de Compra",
        ["KAR_ENT"]    = "Entrada de Inventario",
        ["KAR_SAL"]    = "Salida de Inventario",
    };

    protected override async Task OnInitializedAsync()
    {
        cargando = true;
        var tEventos = EventoSvc.GetAllAsync();
        var tRubros  = RubroSvc.GetAllAsync(activo: true);
        await Task.WhenAll(tEventos, tRubros);

        if (tEventos.Result.IsSuccess) eventos = tEventos.Result.Data ?? new();
        if (tRubros.Result.IsSuccess)  rubros  = tRubros.Result.Data  ?? new();
        cargando = false;
    }

    protected async Task GuardarTodosAsync()
    {
        mensajeOk    = "";
        mensajeError = "";
        cargando     = true;

        foreach (var ev in eventos)
        {
            var r = await EventoSvc.SaveAsync(ev);
            if (!r.IsSuccess)
            {
                mensajeError = $"Error al guardar '{ev.TipoEvento}': {r.ErrorMessage}";
                cargando     = false;
                return;
            }
        }

        mensajeOk = "Configuración guardada correctamente.";
        cargando  = false;
    }

    // Cuando el usuario cambia el dropdown, sincronizar RubroId en el evento
    protected void OnRubroChange(RubroEvento ev, ChangeEventArgs e)
    {
        if (int.TryParse(e.Value?.ToString(), out int id) && id > 0)
        {
            ev.RubroId     = id;
            var r = rubros.FirstOrDefault(x => x.Id == id);
            ev.RubroCodigo = r?.Codigo ?? "";
            ev.RubroNombre = r?.Nombre ?? "";
        }
        else
        {
            ev.RubroId     = null;
            ev.RubroCodigo = "";
            ev.RubroNombre = "";
        }
    }
}
