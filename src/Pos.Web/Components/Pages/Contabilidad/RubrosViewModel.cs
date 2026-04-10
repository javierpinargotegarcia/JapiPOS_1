using Microsoft.AspNetCore.Components;
using Contabilidad.Application.Services;
using Contabilidad.Domain.Contabilidad;

namespace Pos.Web.Components.Pages.Contabilidad;

/// <summary>
/// ViewModel base para la pantalla Rubros.
/// Hereda de ComponentBase para integrarse con el ciclo de vida de Blazor.
/// Rubros.razor usa @inherits RubrosViewModel y solo contiene el markup.
/// </summary>
public class RubrosViewModel : ComponentBase
{
    // ── Servicios inyectados ─────────────────────────────────
    [Inject] protected RubroService      RubroSvc { get; set; } = null!;
    [Inject] protected PlanCuentasService PlanSvc  { get; set; } = null!;

    // ── Catálogo de cuentas (para el dropdown del grid) ──────
    protected List<CuentaContable> cuentas = new();

    // ── Tabla principal ──────────────────────────────────────
    protected List<Rubro> rubros            = new();
    protected Rubro?      rubroSeleccionado;
    protected string      termino           = "";

    // ── Estado del panel ─────────────────────────────────────
    protected bool   panelVisible;
    protected bool   esNuevo;
    protected bool   cargando;
    protected string errorMsg = "";

    // ── Campos del formulario (cabecera) ─────────────────────
    protected int    fId     = 0;
    protected string fCodigo = "";
    protected string fNombre = "";
    protected bool   fActivo = true;

    // ── Detalle en memoria (grid editable) ───────────────────
    protected List<RubroDetalle> fDetalle = new();

    // ── Modal selector de cuenta ─────────────────────────────
    protected bool           _modalCuenta;
    protected RubroDetalle?  _lineaModal;
    protected string         _busqModal = "";

    protected List<CuentaContable> CuentasModal =>
        string.IsNullOrWhiteSpace(_busqModal)
            ? cuentas.Take(12).ToList()
            : cuentas.Where(c =>
                c.Codigo.Contains(_busqModal, StringComparison.OrdinalIgnoreCase) ||
                c.Nombre.Contains(_busqModal, StringComparison.OrdinalIgnoreCase))
              .Take(20).ToList();

    protected void AbrirModalCuenta(RubroDetalle d)
    {
        _lineaModal  = d;
        _busqModal   = "";
        _modalCuenta = true;
    }

    protected void SeleccionarCuentaModal(CuentaContable c)
    {
        if (_lineaModal == null) return;
        _lineaModal.CuentaId     = c.Id;
        _lineaModal.CuentaCodigo = c.Codigo;
        _lineaModal.CuentaNombre = c.Nombre;
        _modalCuenta = false;
        _lineaModal  = null;
    }

    protected void CerrarModalCuenta()
    {
        _modalCuenta = false;
        _lineaModal  = null;
    }

    // ─────────────────────────────────────────────────────────
    protected override async Task OnInitializedAsync()
    {
        var tCuentas = PlanSvc.GetAllAsync(activo: true);
        var tRubros  = RubroSvc.GetAllAsync();
        await Task.WhenAll(tCuentas, tRubros);

        if (tCuentas.Result.IsSuccess) cuentas = tCuentas.Result.Data!;
        if (tRubros.Result.IsSuccess)  rubros  = tRubros.Result.Data!;
    }

    protected async Task CargarAsync()
    {
        cargando = true;
        var r = await RubroSvc.GetAllAsync();
        cargando = false;
        if (r.IsSuccess) rubros = r.Data!;
    }

    protected async Task BuscarAsync()
    {
        await CargarAsync();
        if (!string.IsNullOrWhiteSpace(termino))
            rubros = rubros.Where(r =>
                r.Codigo.Contains(termino, StringComparison.OrdinalIgnoreCase) ||
                r.Nombre.Contains(termino, StringComparison.OrdinalIgnoreCase)).ToList();
    }

    protected async Task OnBuscarKey(Microsoft.AspNetCore.Components.Web.KeyboardEventArgs e)
    {
        if (e.Key == "Enter") await BuscarAsync();
    }

    // ─────────────────────────────────────────────────────────
    protected async Task Seleccionar(Rubro r)
    {
        rubroSeleccionado = r;
        esNuevo = false; panelVisible = true; errorMsg = "";
        fId = r.Id; fCodigo = r.Codigo; fNombre = r.Nombre; fActivo = r.Activo;

        cargando = true;
        var dr = await RubroSvc.GetDetalleAsync(r.Id);
        cargando = false;
        fDetalle = dr.IsSuccess ? dr.Data! : new();
    }

    protected void NuevoRubro()
    {
        rubroSeleccionado = null;
        esNuevo = true; panelVisible = true; errorMsg = "";
        fId = 0; fCodigo = ""; fNombre = ""; fActivo = true;
        fDetalle = new();
    }

    // ── Gestión del grid de detalle ──────────────────────────
    protected void AgregarLinea()
    {
        fDetalle.Add(new RubroDetalle { CuentaId = 0, Lado = "DEBE", OrigenValor = "TOTAL" });
    }

    protected void EliminarLinea(RubroDetalle d) => fDetalle.Remove(d);

    // ── Guardar ──────────────────────────────────────────────
    protected async Task GuardarAsync()
    {
        errorMsg = "";

        if (string.IsNullOrWhiteSpace(fCodigo))
        {
            errorMsg = "El código es obligatorio.";
            return;
        }
        if (string.IsNullOrWhiteSpace(fNombre))
        {
            errorMsg = "El nombre es obligatorio.";
            return;
        }
        if (!fDetalle.Any())
        {
            errorMsg = "Debe agregar al menos una línea de detalle.";
            return;
        }
        if (!fDetalle.Any(d => d.Lado == "DEBE"))
        {
            errorMsg = "El rubro debe tener al menos una línea en el DEBE.";
            return;
        }
        if (!fDetalle.Any(d => d.Lado == "HABER"))
        {
            errorMsg = "El rubro debe tener al menos una línea en el HABER.";
            return;
        }

        cargando = true;
        int rubroId;

        if (esNuevo)
        {
            var rubro = new Rubro { Codigo = fCodigo.Trim(), Nombre = fNombre.Trim(), Activo = fActivo };
            var rc = await RubroSvc.InsertAsync(rubro);
            if (!rc.IsSuccess) { cargando = false; errorMsg = rc.ErrorMessage; return; }
            rubroId = rc.Data;
        }
        else
        {
            var rubro = new Rubro { Id = fId, Codigo = fCodigo.Trim(), Nombre = fNombre.Trim(), Activo = fActivo };
            var ru = await RubroSvc.UpdateAsync(rubro);
            if (!ru.IsSuccess) { cargando = false; errorMsg = ru.ErrorMessage; return; }
            rubroId = fId;
        }

        var rd = await RubroSvc.GuardarDetalleAsync(rubroId, fDetalle);
        cargando = false;
        if (!rd.IsSuccess) { errorMsg = rd.ErrorMessage; return; }

        panelVisible = false;
        await CargarAsync();
    }

    protected async Task EliminarAsync()
    {
        errorMsg = ""; cargando = true;
        var r = await RubroSvc.DeleteAsync(fId);
        cargando = false;
        if (!r.IsSuccess) { errorMsg = r.ErrorMessage; return; }
        panelVisible = false;
        await CargarAsync();
    }

    protected void Cancelar()
    {
        panelVisible = false;
        rubroSeleccionado = null;
        fDetalle = new();
    }
}
