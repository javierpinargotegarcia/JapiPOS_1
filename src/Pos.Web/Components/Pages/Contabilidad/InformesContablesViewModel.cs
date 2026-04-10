using Microsoft.AspNetCore.Components;
using Contabilidad.Application.Services;
using Contabilidad.Domain.Contabilidad;
using Pos.Web.Core;

namespace Pos.Web.Components.Pages.Contabilidad;

public class InformesContablesViewModel : ComponentBase
{
    [Inject] protected InformeContableService InformeSvc  { get; set; } = null!;
    [Inject] protected PlanCuentasService     PlanSvc     { get; set; } = null!;
    [Inject] protected ExcelExportService     ExcelSvc    { get; set; } = null!;

    // ── Filtros comunes ──────────────────────────────────────
    protected string   _tabActiva     = "saldos";
    protected DateTime _desde         = new DateTime(DateTime.Today.Year, 1, 1);
    protected DateTime _hasta         = DateTime.Today;
    protected DateTime _hastaBalance  = DateTime.Today;
    protected DateTime _hastaComp     = DateTime.Today;
    protected DateTime _hastaAnt      = new DateTime(DateTime.Today.Year - 1, 12, 31);
    protected DateTime _desdeComp     = new DateTime(DateTime.Today.Year, 1, 1);
    protected DateTime _desdeAnt      = new DateTime(DateTime.Today.Year - 1, 1, 1);

    // Filtro cuenta para saldos / libro mayor / diario
    protected int?   _cuentaFiltroId;
    protected int    _cuentaMayorId;  // libro mayor exige cuenta
    protected string _busqCuenta   = "";
    protected bool   _modalCuenta  = false;
    protected bool   _esParaMayor  = false;   // diferencia búsqueda filtro vs libro mayor

    protected List<CuentaContable> cuentas       = new();
    protected List<CuentaContable> CuentasFiltro =>
        string.IsNullOrWhiteSpace(_busqCuenta)
            ? cuentas.Take(15).ToList()
            : cuentas.Where(c =>
                c.Codigo.Contains(_busqCuenta, StringComparison.OrdinalIgnoreCase) ||
                c.Nombre.Contains(_busqCuenta, StringComparison.OrdinalIgnoreCase))
              .Take(25).ToList();

    // ── Estado de carga / error ───────────────────────────────
    protected bool   _cargando;
    protected string _error = "";

    // ── Resultados por tab ────────────────────────────────────
    protected List<FilaSaldoCuenta>       _saldos      = new();
    protected List<FilaLibroMayor>        _mayor       = new();
    protected List<FilaLibroDiario>       _diario      = new();
    protected List<FilaBalance>           _balance     = new();
    protected List<FilaBalance>           _resultados  = new();
    protected List<FilaBalanceComparativo> _balanceCmp = new();
    protected List<FilaBalanceComparativo> _resultCmp  = new();

    // ── Cuenta seleccionada para Libro Mayor ──────────────────
    protected CuentaContable? _cuentaMayorSel;

    // ── Paginación ────────────────────────────────────────────
    protected int _pagina      = 1;
    protected int _tamPagina   = 50;
    protected int TotalPaginas<T>(List<T> lista) => (int)Math.Ceiling(lista.Count / (double)_tamPagina);
    protected List<T> Paginar<T>(List<T> lista) =>
        lista.Skip((_pagina - 1) * _tamPagina).Take(_tamPagina).ToList();

    // ─────────────────────────────────────────────────────────
    protected override async Task OnInitializedAsync()
    {
        var r = await PlanSvc.GetAllAsync(activo: true);
        if (r.IsSuccess) cuentas = r.Data ?? new();
        await ConsultarAsync();
    }

    // ── Cambio de tab ─────────────────────────────────────────
    protected async Task CambiarTab(string tab)
    {
        _tabActiva = tab;
        _pagina    = 1;
        _error     = "";
        await ConsultarAsync();
    }

    // ── Consultar según tab activa ────────────────────────────
    protected async Task ConsultarAsync()
    {
        _cargando = true;
        _error    = "";
        _pagina   = 1;

        var desde = DateOnly.FromDateTime(_desde);
        var hasta = DateOnly.FromDateTime(_hasta);

        switch (_tabActiva)
        {
            case "saldos":
            {
                var r = await InformeSvc.GetSaldosCuentaAsync(desde, hasta, _cuentaFiltroId);
                if (r.IsSuccess) _saldos = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "mayor":
            {
                if (_cuentaMayorId <= 0) { _error = "Selecciona una cuenta para el Libro Mayor."; break; }
                var r = await InformeSvc.GetLibroMayorAsync(_cuentaMayorId, desde, hasta);
                if (r.IsSuccess) _mayor = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "diario":
            {
                var r = await InformeSvc.GetLibroDiarioAsync(desde, hasta, _cuentaFiltroId);
                if (r.IsSuccess) _diario = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "balance":
            {
                var r = await InformeSvc.GetBalanceGeneralAsync(DateOnly.FromDateTime(_hastaBalance));
                if (r.IsSuccess) _balance = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "resultados":
            {
                var r = await InformeSvc.GetEstadoResultadosAsync(desde, hasta);
                if (r.IsSuccess) _resultados = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "balance-cmp":
            {
                var r = await InformeSvc.GetBalanceComparativoAsync(
                    DateOnly.FromDateTime(_hastaComp),
                    DateOnly.FromDateTime(_hastaAnt));
                if (r.IsSuccess) _balanceCmp = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
            case "resultados-cmp":
            {
                var r = await InformeSvc.GetEstadoResultadosComparativoAsync(
                    DateOnly.FromDateTime(_desdeComp), DateOnly.FromDateTime(_hastaComp),
                    DateOnly.FromDateTime(_desdeAnt),  DateOnly.FromDateTime(_hastaAnt));
                if (r.IsSuccess) _resultCmp = r.Data ?? new();
                else _error = r.ErrorMessage;
                break;
            }
        }

        _cargando = false;
    }

    // ── Modal cuenta ──────────────────────────────────────────
    protected void AbrirModalCuenta(bool paraMayor)
    {
        _busqCuenta   = "";
        _esParaMayor  = paraMayor;
        _modalCuenta  = true;
    }

    protected void SeleccionarCuenta(CuentaContable c)
    {
        if (_esParaMayor)
        {
            _cuentaMayorId  = c.Id;
            _cuentaMayorSel = c;
        }
        else
        {
            _cuentaFiltroId = c.Id;
        }
        _modalCuenta = false;
    }

    protected void LimpiarCuentaFiltro()
    {
        _cuentaFiltroId = null;
    }

    // ── Helpers de presentación ───────────────────────────────
    protected static string ColorTipo(string tipo) => tipo switch
    {
        "ACTIVO"     => "#1565c0",
        "PASIVO"     => "#b71c1c",
        "PATRIMONIO" => "#1b5e20",
        "INGRESO"    => "#1b5e20",
        "COSTO"      => "#e65100",
        "GASTO"      => "#b71c1c",
        _            => "#333"
    };

    protected static string IconoTipo(string tipo) => tipo switch
    {
        "ACTIVO"     => "🏦",
        "PASIVO"     => "🔴",
        "PATRIMONIO" => "🏛",
        "INGRESO"    => "💰",
        "COSTO"      => "📦",
        "GASTO"      => "💸",
        _            => "📋"
    };

    // ── Totales para Balance General ─────────────────────────
    protected decimal TotalActivos     => _balance.Where(x => x.Tipo == "ACTIVO").Sum(x => x.Saldo);
    protected decimal TotalPasivos     => _balance.Where(x => x.Tipo == "PASIVO").Sum(x => x.Saldo);
    protected decimal TotalPatrimonio  => _balance.Where(x => x.Tipo == "PATRIMONIO").Sum(x => x.Saldo);

    // ── Totales para Estado de Resultados ─────────────────────
    protected decimal TotalIngresos    => _resultados.Where(x => x.Tipo == "INGRESO").Sum(x => x.Saldo);
    protected decimal TotalCostos      => _resultados.Where(x => x.Tipo == "COSTO").Sum(x => x.Saldo);
    protected decimal TotalGastos      => _resultados.Where(x => x.Tipo == "GASTO").Sum(x => x.Saldo);
    protected decimal UtilidadBruta    => TotalIngresos - TotalCostos;
    protected decimal UtilidadNeta     => TotalIngresos - TotalCostos - TotalGastos;

    // ── Exportar Excel ────────────────────────────────────────

    protected async Task ExportarExcelAsync()
    {
        switch (_tabActiva)
        {
            case "saldos":
                await ExcelSvc.ExportarAsync("saldos_cuentas.xlsx", "Saldos", _saldos, new ExcelColumna<FilaSaldoCuenta>[]
                {
                    new("Código",    x => x.CuentaCodigo),
                    new("Cuenta",    x => x.CuentaNombre),
                    new("Tipo",      x => x.Tipo),
                    new("Debe",      x => x.TotalDebe,    "#,##0.00"),
                    new("Haber",     x => x.TotalHaber,   "#,##0.00"),
                    new("Saldo",     x => x.Saldo,        "#,##0.00"),
                });
                break;

            case "mayor":
                await ExcelSvc.ExportarAsync("libro_mayor.xlsx", "LibroMayor", _mayor, new ExcelColumna<FilaLibroMayor>[]
                {
                    new("Fecha",     x => x.Fecha.ToString("dd/MM/yyyy")),
                    new("Asiento",   x => x.AsientoId),
                    new("Documento", x => x.NumeroDocumento),
                    new("Evento",    x => x.TipoEvento),
                    new("Lado",      x => x.Lado),
                    new("Monto",     x => x.Monto,        "#,##0.00"),
                    new("Saldo",     x => x.SaldoAcumulado, "#,##0.00"),
                });
                break;

            case "diario":
                await ExcelSvc.ExportarAsync("libro_diario.xlsx", "LibroDiario", _diario, new ExcelColumna<FilaLibroDiario>[]
                {
                    new("Fecha",     x => x.Fecha.ToString("dd/MM/yyyy")),
                    new("Asiento",   x => x.AsientoId),
                    new("Documento", x => x.NumeroDocumento),
                    new("Cuenta",    x => x.CuentaCodigo + " " + x.CuentaNombre),
                    new("Lado",      x => x.Lado),
                    new("Monto",     x => x.Monto, "#,##0.00"),
                });
                break;

            case "balance":
                await ExcelSvc.ExportarAsync("balance_general.xlsx", "Balance", _balance, new ExcelColumna<FilaBalance>[]
                {
                    new("Tipo",    x => x.Tipo),
                    new("Código",  x => x.CuentaCodigo),
                    new("Cuenta",  x => x.CuentaNombre),
                    new("Debe",    x => x.TotalDebe,  "#,##0.00"),
                    new("Haber",   x => x.TotalHaber, "#,##0.00"),
                    new("Saldo",   x => x.Saldo,      "#,##0.00"),
                });
                break;

            case "resultados":
                await ExcelSvc.ExportarAsync("estado_resultados.xlsx", "Resultados", _resultados, new ExcelColumna<FilaBalance>[]
                {
                    new("Tipo",    x => x.Tipo),
                    new("Código",  x => x.CuentaCodigo),
                    new("Cuenta",  x => x.CuentaNombre),
                    new("Saldo",   x => x.Saldo, "#,##0.00"),
                });
                break;

            case "balance-cmp":
                await ExcelSvc.ExportarAsync("balance_comparativo.xlsx", "Comparativo", _balanceCmp, new ExcelColumna<FilaBalanceComparativo>[]
                {
                    new("Tipo",         x => x.Tipo),
                    new("Código",       x => x.CuentaCodigo),
                    new("Cuenta",       x => x.CuentaNombre),
                    new("Período Act.", x => x.SaldoActual,   "#,##0.00"),
                    new("Período Ant.", x => x.SaldoAnterior, "#,##0.00"),
                    new("Variación",    x => x.Variacion,     "#,##0.00"),
                    new("% Variación",  x => x.PorcentajeVariacion, "0.00\"%\""),
                });
                break;

            case "resultados-cmp":
                await ExcelSvc.ExportarAsync("resultados_comparativo.xlsx", "Comp.Resultados", _resultCmp, new ExcelColumna<FilaBalanceComparativo>[]
                {
                    new("Tipo",         x => x.Tipo),
                    new("Código",       x => x.CuentaCodigo),
                    new("Cuenta",       x => x.CuentaNombre),
                    new("Período Act.", x => x.SaldoActual,   "#,##0.00"),
                    new("Período Ant.", x => x.SaldoAnterior, "#,##0.00"),
                    new("Variación",    x => x.Variacion,     "#,##0.00"),
                    new("% Variación",  x => x.PorcentajeVariacion, "0.00\"%\""),
                });
                break;
        }
    }
}
