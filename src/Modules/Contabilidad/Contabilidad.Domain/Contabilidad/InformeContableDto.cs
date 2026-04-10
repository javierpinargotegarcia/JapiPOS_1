namespace Contabilidad.Domain.Contabilidad;

// ── DTOs para Informes Contables ──────────────────────────────

public class FilaSaldoCuenta
{
    public int     CuentaId      { get; set; }
    public string  CuentaCodigo  { get; set; } = string.Empty;
    public string  CuentaNombre  { get; set; } = string.Empty;
    public string  Tipo          { get; set; } = string.Empty;
    public string  Naturaleza    { get; set; } = string.Empty;
    public int     Nivel         { get; set; }
    public decimal TotalDebe     { get; set; }
    public decimal TotalHaber    { get; set; }
    public decimal Saldo         { get; set; }
}

public class FilaLibroMayor
{
    public int      AsientoId        { get; set; }
    public DateTime Fecha            { get; set; }
    public string   NumeroDocumento  { get; set; } = string.Empty;
    public string   TipoEvento       { get; set; } = string.Empty;
    public string   Descripcion      { get; set; } = string.Empty;
    public string   Lado             { get; set; } = string.Empty;
    public decimal  Monto            { get; set; }
    public decimal  SaldoAcumulado   { get; set; }
}

public class FilaLibroDiario
{
    public int      AsientoId       { get; set; }
    public DateTime Fecha           { get; set; }
    public string   TipoEvento      { get; set; } = string.Empty;
    public string   NumeroDocumento { get; set; } = string.Empty;
    public string   Descripcion     { get; set; } = string.Empty;
    public int      LineaId         { get; set; }
    public string   CuentaCodigo    { get; set; } = string.Empty;
    public string   CuentaNombre    { get; set; } = string.Empty;
    public string   Lado            { get; set; } = string.Empty;
    public decimal  Monto           { get; set; }
}

public class FilaBalance
{
    public string  Tipo              { get; set; } = string.Empty;
    public int     CuentaId         { get; set; }
    public string  CuentaCodigo     { get; set; } = string.Empty;
    public string  CuentaNombre     { get; set; } = string.Empty;
    public int     Nivel            { get; set; }
    public string  Naturaleza       { get; set; } = string.Empty;
    public decimal TotalDebe        { get; set; }
    public decimal TotalHaber       { get; set; }
    public decimal Saldo            { get; set; }
}

public class FilaBalanceComparativo
{
    public string   Tipo                 { get; set; } = string.Empty;
    public int      CuentaId            { get; set; }
    public string   CuentaCodigo        { get; set; } = string.Empty;
    public string   CuentaNombre        { get; set; } = string.Empty;
    public int      Nivel               { get; set; }
    public decimal  SaldoActual         { get; set; }
    public decimal  SaldoAnterior       { get; set; }
    public decimal  Variacion           { get; set; }
    public decimal? PorcentajeVariacion { get; set; }
}
