-- =============================================================================
-- Seed 38: Tipos de Documento + Plantillas HTML predeterminadas
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Tipos de Documento
-- ─────────────────────────────────────────────────────────────────────────────
MERGE Impresion.TipoDocumento AS t
USING (VALUES
    ('FACTURA',      N'Factura de Venta',      N'["Numero","Serie","Fecha","NombreCliente","RUCCliente","DireccionCliente","TelefonoCliente","ItemsTabla","Subtotal","Subtotal0","SubtotalIVA","PorcentajeIVA","IVA","Total","MetodoPago","Cambio","ClaveAcceso","NombreEmpresa","RUCEmpresa","DireccionEmpresa","TelefonoEmpresa","MensajePie"]'),
    ('CIERRE_CAJA',  N'Cierre de Caja',        N'["NombreTerminal","NombreCajero","FechaApertura","FechaCierre","TotalVentas","TotalEfectivo","TotalTarjeta","TotalOtros","CantFacturas","SaldoInicial","SaldoFinal","Diferencia","NombreEmpresa"]'),
    ('PEDIDO',       N'Pedido / Comanda',       N'["Numero","Fecha","NombreCliente","ItemsTabla","Total","Observaciones","NombreEmpresa"]'),
    ('NOTA_CREDITO', N'Nota de Crédito',        N'["Numero","Fecha","FacturaRef","NombreCliente","RUCCliente","ItemsTabla","Subtotal","IVA","Total","Motivo","NombreEmpresa","RUCEmpresa"]'),
    ('COTIZACION',   N'Cotización / Proforma',  N'["Numero","Fecha","Validez","NombreCliente","RUCCliente","ItemsTabla","Subtotal","IVA","Total","Observaciones","NombreEmpresa","RUCEmpresa","DireccionEmpresa"]')
) AS src (Codigo, Descripcion, Variables)
ON t.Codigo = src.Codigo
WHEN MATCHED THEN
    UPDATE SET Descripcion = src.Descripcion, Variables = src.Variables, Activo = 1
WHEN NOT MATCHED THEN
    INSERT (Codigo, Descripcion, Variables, Activo)
    VALUES (src.Codigo, src.Descripcion, src.Variables, 1);
PRINT 'Tipos de documento cargados.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Plantilla 1: Ticket POS 80mm — FACTURA (predeterminada)
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE @HtmlTicket NVARCHAR(MAX) = N'<!DOCTYPE html>
<html><head><meta charset="UTF-8">
<style>
@page{margin:2mm;size:80mm auto}
*{margin:0;padding:0;box-sizing:border-box;font-family:"Courier New",Courier,monospace;font-size:11px;color:#000}
body{width:76mm;padding:0 2mm}
.c{text-align:center}.b{font-weight:bold}.r{text-align:right}
.sep{border-top:1px dashed #000;margin:3px 0;width:100%}
.row{display:flex;justify-content:space-between;margin:1px 0}
table{width:100%;border-collapse:collapse;margin:2px 0}
th{text-align:left;font-size:10px;border-bottom:1px solid #000;padding:1px 0}
td{vertical-align:top;font-size:10px;padding:1px 2px}
.td-r{text-align:right}
</style></head>
<body>
<div class="c b" style="font-size:13px">{{NombreEmpresa}}</div>
<div class="c">RUC: {{RUCEmpresa}}</div>
<div class="c">{{DireccionEmpresa}}</div>
<div class="sep"></div>
<div class="c b">FACTURA DE VENTA</div>
<div class="row"><span>N&deg;:</span><span>{{Numero}}</span></div>
<div class="row"><span>Fecha:</span><span>{{Fecha}}</span></div>
<div class="row"><span>Cliente:</span><span style="max-width:48mm;overflow:hidden">{{NombreCliente}}</span></div>
<div class="row"><span>RUC/Ced:</span><span>{{RUCCliente}}</span></div>
<div class="sep"></div>
<table>
<thead><tr><th>Descripci&oacute;n</th><th class="td-r">Cant</th><th class="td-r">P.Unit</th><th class="td-r">Total</th></tr></thead>
<tbody>{{ItemsTabla}}</tbody>
</table>
<div class="sep"></div>
<div class="row"><span>Subtotal 0%:</span><span>$ {{Subtotal0}}</span></div>
<div class="row"><span>Subtotal {{PorcentajeIVA}}%:</span><span>$ {{SubtotalIVA}}</span></div>
<div class="row"><span>IVA {{PorcentajeIVA}}%:</span><span>$ {{IVA}}</span></div>
<div class="row b" style="font-size:13px"><span>TOTAL:</span><span>$ {{Total}}</span></div>
<div class="sep"></div>
<div class="row"><span>Pago:</span><span>{{MetodoPago}}</span></div>
<div class="row"><span>Cambio:</span><span>$ {{Cambio}}</span></div>
<div class="sep"></div>
<div class="c" style="font-size:10px">{{MensajePie}}</div>
<div class="c b">&#161;Gracias por su compra!</div>
<br><br>
</body></html>';

IF NOT EXISTS (SELECT 1 FROM Impresion.Plantilla WHERE Nombre = N'Ticket POS 80mm — Factura')
BEGIN
    INSERT INTO Impresion.Plantilla
        (Nombre, TipoDocumento, TipoImpresora, TamanoPapelMm, ContenidoHtml,
         EsPredeterminada, IncluirLogo, OrientacionH, Activo, CreadoPor)
    VALUES
        (N'Ticket POS 80mm — Factura', 'FACTURA', 'POS_80MM', 80, @HtmlTicket,
         1, 0, 0, 1, SYSTEM_USER);
    PRINT 'Plantilla Ticket POS 80mm creada.';
END
ELSE PRINT 'Plantilla Ticket POS 80mm ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Plantilla 2: Hoja A4 — FACTURA
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE @HtmlA4 NVARCHAR(MAX) = N'<!DOCTYPE html>
<html><head><meta charset="UTF-8">
<style>
@page{margin:15mm;size:A4}
*{font-family:Arial,Helvetica,sans-serif;font-size:12px;box-sizing:border-box}
body{max-width:190mm;color:#1e293b}
.header{display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:18px}
.empresa{flex:1}
.empresa-nombre{font-size:17px;font-weight:bold;color:#1e3a5f}
.doc-box{border:2px solid #1e3a5f;padding:10px 14px;border-radius:6px;text-align:right;min-width:175px}
.doc-box h2{margin:0 0 4px;font-size:17px;color:#1e3a5f}
.cliente-box{background:#f8fafc;border:1px solid #e2e8f0;padding:10px 14px;border-radius:6px;margin-bottom:14px;font-size:11px;line-height:1.8}
table{width:100%;border-collapse:collapse;margin-top:10px}
th{background:#1e3a5f;color:#fff;padding:7px 10px;text-align:left;font-size:11px}
td{padding:6px 10px;border-bottom:1px solid #e2e8f0;font-size:11px}
tr:nth-child(even) td{background:#f8fafc}
.totales{float:right;width:245px;margin-top:14px}
.t-row{display:flex;justify-content:space-between;padding:4px 2px;border-bottom:1px solid #e2e8f0;font-size:12px}
.t-row.total{font-weight:bold;font-size:14px;border-bottom:none;border-top:2px solid #1e3a5f;padding-top:7px;color:#1e3a5f}
.footer{clear:both;margin-top:28px;text-align:center;font-size:10px;color:#64748b;border-top:1px solid #e2e8f0;padding-top:8px}
</style></head>
<body>
<div class="header">
  <div class="empresa">
    <div class="empresa-nombre">{{NombreEmpresa}}</div>
    <div>RUC: {{RUCEmpresa}}</div>
    <div>{{DireccionEmpresa}}</div>
    <div>Telf: {{TelefonoEmpresa}}</div>
  </div>
  <div class="doc-box">
    <h2>FACTURA</h2>
    <div>N&deg;: <strong>{{Numero}}</strong></div>
    <div>Fecha: {{Fecha}}</div>
  </div>
</div>
<div class="cliente-box">
  <strong>Cliente:</strong> {{NombreCliente}} &nbsp;&nbsp;
  <strong>RUC/C&eacute;dula:</strong> {{RUCCliente}}<br>
  <strong>Direcci&oacute;n:</strong> {{DireccionCliente}} &nbsp;&nbsp;
  <strong>Tel&eacute;fono:</strong> {{TelefonoCliente}}
</div>
{{ItemsTabla}}
<div class="totales">
  <div class="t-row"><span>Subtotal 0%:</span><span>$ {{Subtotal0}}</span></div>
  <div class="t-row"><span>Subtotal {{PorcentajeIVA}}%:</span><span>$ {{SubtotalIVA}}</span></div>
  <div class="t-row"><span>IVA {{PorcentajeIVA}}%:</span><span>$ {{IVA}}</span></div>
  <div class="t-row total"><span>TOTAL:</span><span>$ {{Total}}</span></div>
</div>
<div class="footer">
  <strong>Forma de Pago:</strong> {{MetodoPago}}<br>
  Autorizaci&oacute;n SRI: {{ClaveAcceso}}<br>
  {{MensajePie}}
</div>
</body></html>';

IF NOT EXISTS (SELECT 1 FROM Impresion.Plantilla WHERE Nombre = N'Hoja A4 — Factura')
BEGIN
    INSERT INTO Impresion.Plantilla
        (Nombre, TipoDocumento, TipoImpresora, TamanoPapelMm, ContenidoHtml,
         EsPredeterminada, IncluirLogo, OrientacionH, Activo, CreadoPor)
    VALUES
        (N'Hoja A4 — Factura', 'FACTURA', 'A4', 210, @HtmlA4,
         0, 1, 0, 1, SYSTEM_USER);
    PRINT 'Plantilla Hoja A4 creada.';
END
ELSE PRINT 'Plantilla Hoja A4 ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Plantilla 3: Ticket POS 80mm — Cierre de Caja
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE @HtmlCierre NVARCHAR(MAX) = N'<!DOCTYPE html>
<html><head><meta charset="UTF-8">
<style>
@page{margin:2mm;size:80mm auto}
*{margin:0;padding:0;font-family:"Courier New",Courier,monospace;font-size:11px;color:#000}
body{width:76mm;padding:0 2mm}
.c{text-align:center}.b{font-weight:bold}
.sep{border-top:1px dashed #000;margin:3px 0}
.row{display:flex;justify-content:space-between;margin:1px 0}
</style></head>
<body>
<div class="c b" style="font-size:13px">{{NombreEmpresa}}</div>
<div class="sep"></div>
<div class="c b">RESUMEN DE CAJA</div>
<div class="c">Terminal: {{NombreTerminal}}</div>
<div class="row"><span>Cajero:</span><span>{{NombreCajero}}</span></div>
<div class="row"><span>Apertura:</span><span>{{FechaApertura}}</span></div>
<div class="row"><span>Cierre:</span><span>{{FechaCierre}}</span></div>
<div class="sep"></div>
<div class="row"><span>Saldo inicial:</span><span>$ {{SaldoInicial}}</span></div>
<div class="row"><span>Facturas:</span><span>{{CantFacturas}}</span></div>
<div class="row"><span>Efectivo:</span><span>$ {{TotalEfectivo}}</span></div>
<div class="row"><span>Tarjeta:</span><span>$ {{TotalTarjeta}}</span></div>
<div class="row"><span>Otros:</span><span>$ {{TotalOtros}}</span></div>
<div class="sep"></div>
<div class="row b" style="font-size:13px"><span>TOTAL VENTAS:</span><span>$ {{TotalVentas}}</span></div>
<div class="row"><span>Saldo final:</span><span>$ {{SaldoFinal}}</span></div>
<div class="row"><span>Diferencia:</span><span>$ {{Diferencia}}</span></div>
<div class="sep"></div>
<div class="c" style="font-size:10px">Firma cajero: ___________________</div>
<br><br>
</body></html>';

IF NOT EXISTS (SELECT 1 FROM Impresion.Plantilla WHERE Nombre = N'Ticket 80mm — Cierre de Caja')
BEGIN
    INSERT INTO Impresion.Plantilla
        (Nombre, TipoDocumento, TipoImpresora, TamanoPapelMm, ContenidoHtml,
         EsPredeterminada, IncluirLogo, OrientacionH, Activo, CreadoPor)
    VALUES
        (N'Ticket 80mm — Cierre de Caja', 'CIERRE_CAJA', 'POS_80MM', 80, @HtmlCierre,
         1, 0, 0, 1, SYSTEM_USER);
    PRINT 'Plantilla Cierre de Caja creada.';
END
ELSE PRINT 'Plantilla Cierre de Caja ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Config global predeterminada: FACTURA → Ticket POS 80mm, sin auto-print
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE @IdPlantillaFactura INT = (
    SELECT TOP 1 Id FROM Impresion.Plantilla
    WHERE TipoDocumento='FACTURA' AND EsPredeterminada=1 AND Activo=1
);
DECLARE @IdPlantillaCierre INT = (
    SELECT TOP 1 Id FROM Impresion.Plantilla
    WHERE TipoDocumento='CIERRE_CAJA' AND EsPredeterminada=1 AND Activo=1
);

IF @IdPlantillaFactura IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Impresion.ConfigTerminal
                   WHERE TerminalId IS NULL AND TipoDocumento='FACTURA')
BEGIN
    INSERT INTO Impresion.ConfigTerminal (TerminalId, TipoDocumento, PlantillaId, ImprimirAuto, Copias)
    VALUES (NULL, 'FACTURA', @IdPlantillaFactura, 0, 1);
    PRINT 'Config global FACTURA creada.';
END

IF @IdPlantillaCierre IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Impresion.ConfigTerminal
                   WHERE TerminalId IS NULL AND TipoDocumento='CIERRE_CAJA')
BEGIN
    INSERT INTO Impresion.ConfigTerminal (TerminalId, TipoDocumento, PlantillaId, ImprimirAuto, Copias)
    VALUES (NULL, 'CIERRE_CAJA', @IdPlantillaCierre, 0, 1);
    PRINT 'Config global CIERRE_CAJA creada.';
END
GO

-- SchemaVersion
IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '38')
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('38', 'Datos iniciales módulo Impresión: TipoDocumento + 3 plantillas HTML', GETDATE(), SYSTEM_USER);
END
GO
