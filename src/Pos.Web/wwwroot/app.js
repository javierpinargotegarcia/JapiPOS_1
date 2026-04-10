window.descargarArchivo = function (nombreArchivo, base64, mimeType) {
    const byteChars = atob(base64);
    const byteNums = new Array(byteChars.length);
    for (let i = 0; i < byteChars.length; i++) {
        byteNums[i] = byteChars.charCodeAt(i);
    }
    const blob = new Blob([new Uint8Array(byteNums)], { type: mimeType });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = nombreArchivo;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
};

window.terminalStore = {
    _key: "japi.pos.terminal",
    get: function () {
        var val = localStorage.getItem(this._key);
        return val ? parseInt(val, 10) : 0;
    },
    set: function (id) {
        localStorage.setItem(this._key, id.toString());
    },
    remove: function () {
        localStorage.removeItem(this._key);
    }
};

window.sessionStore = {
    _watchers: new WeakMap(),
    set: function (key, value) {
        localStorage.setItem(key, value);
    },
    get: function (key) {
        return localStorage.getItem(key);
    },
    remove: function (key) {
        localStorage.removeItem(key);
    },
    watchLogout: function (dotNetRef) {
        const sessionKey = "japi.pos.session";
        const handler = function (e) {
            if (e.storageArea !== localStorage) {
                return;
            }

            if (e.key === sessionKey && e.newValue === null) {
                dotNetRef.invokeMethodAsync("OnRemoteLogout");
            }
        };

        window.addEventListener("storage", handler);
        this._watchers.set(dotNetRef, handler);
    },
    unwatchLogout: function (dotNetRef) {
        const handler = this._watchers.get(dotNetRef);
        if (!handler) {
            return;
        }

        window.removeEventListener("storage", handler);
        this._watchers.delete(dotNetRef);
    }
};

// =============================================================================
// Módulo de Impresión — JAPI POS
// =============================================================================
window.impresion = {

    /**
     * Impresión silenciosa mediante iframe oculto.
     * No muestra diálogo de impresión: ideal para POS con impresora térmica
     * configurada como predeterminada del sistema.
     */
    imprimirSilencioso: function (htmlCompleto) {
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
                console.warn("[impresion] imprimirSilencioso error:", e);
            }
            // Limpiar iframe tras 5 s (tiempo suficiente para que la impresora reciba el job)
            setTimeout(function () {
                if (iframe.parentNode) iframe.parentNode.removeChild(iframe);
            }, 5000);
        }, 400);
    },

    /**
     * Muestra el diálogo de impresión nativo del navegador.
     * Útil cuando el usuario quiere elegir la impresora manualmente.
     */
    imprimirConDialogo: function (htmlCompleto) {
        var win = window.open("", "_blank", "width=820,height=640,scrollbars=yes");
        if (!win) {
            alert("Permite las ventanas emergentes para esta página para poder imprimir.");
            return;
        }
        win.document.write(htmlCompleto);
        win.document.close();
        win.focus();
        setTimeout(function () {
            win.print();
        }, 500);
    },

    /**
     * Vista previa en ventana emergente (solo visualización, sin imprimir).
     * Permite revisar el diseño sin necesidad de impresora conectada.
     */
    vistaPrevia: function (htmlCompleto) {
        var win = window.open("", "_blank", "width=860,height=720,resizable=yes,scrollbars=yes");
        if (!win) {
            alert("Permite las ventanas emergentes para ver la vista previa.");
            return;
        }
        win.document.write(htmlCompleto);
        win.document.close();
        win.focus();
    },

    /**
     * Imprime N copias del mismo documento de forma silenciosa.
     * Llama a imprimirSilencioso con un pequeño delay entre copias para
     * no saturar la cola de impresión.
     */
    imprimirCopias: function (htmlCompleto, copias) {
        var n = Math.max(1, Math.min(copias || 1, 5));
        for (var i = 0; i < n; i++) {
            (function (delay) {
                setTimeout(function () {
                    window.impresion.imprimirSilencioso(htmlCompleto);
                }, delay);
            })(i * 1200);
        }
    }
};
