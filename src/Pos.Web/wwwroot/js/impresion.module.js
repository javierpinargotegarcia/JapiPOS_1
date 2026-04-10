// =============================================================================
// Módulo ES — Funciones de Impresión JAPI POS
// Importado como IJSObjectReference en ConfigImpresion.razor
// =============================================================================

export function vistaPrevia(htmlCompleto) {
    var win = window.open("", "_blank", "width=860,height=720,resizable=yes,scrollbars=yes");
    if (!win) {
        alert("Permite las ventanas emergentes para ver la vista previa.");
        return;
    }
    win.document.write(htmlCompleto);
    win.document.close();
    win.focus();
}

export function imprimirConDialogo(htmlCompleto) {
    var win = window.open("", "_blank", "width=820,height=640,scrollbars=yes");
    if (!win) {
        alert("Permite las ventanas emergentes para poder imprimir.");
        return;
    }
    win.document.write(htmlCompleto);
    win.document.close();
    win.focus();
    setTimeout(function () { win.print(); }, 500);
}

export function imprimirSilencioso(htmlCompleto) {
    var iframe = document.createElement("iframe");
    iframe.style.cssText = "position:fixed;top:0;left:0;width:1px;height:1px;opacity:0;border:none;pointer-events:none";
    document.body.appendChild(iframe);
    var doc = iframe.contentWindow.document;
    doc.open();
    doc.write(htmlCompleto);
    doc.close();
    setTimeout(function () {
        try {
            iframe.contentWindow.focus();
            iframe.contentWindow.print();
        } catch (e) {
            console.warn("[impresion] error:", e);
        }
        setTimeout(function () {
            if (iframe.parentNode) iframe.parentNode.removeChild(iframe);
        }, 5000);
    }, 400);
}

export function imprimirCopias(htmlCompleto, copias) {
    var n = Math.max(1, Math.min(copias || 1, 5));
    for (var i = 0; i < n; i++) {
        (function (delay) {
            setTimeout(function () { imprimirSilencioso(htmlCompleto); }, delay);
        })(i * 1200);
    }
}
