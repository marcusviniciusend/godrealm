; ============================================================
;  GodRealm — painel (WebView2). Incluído pelo macro.ahk.
;  Se o painel falhar ao abrir, o macro continua funcionando
;  só com as teclas F1–F12 e os avisos (tooltips).
; ============================================================
#Include lib\WebView2\WebView2.ahk

PAINEL_W := 440
uiGui := 0, uiWv := 0, uiCtl := 0

AbrirPainel() {
    global uiGui, uiWv, uiCtl
    try {
        uiGui := Gui("+MinSize360x480 +Resize", "GodRealm")
        uiGui.BackColor := "0b0b10"
        uiGui.OnEvent("Close", (*) => ExitApp())
        uiGui.OnEvent("Size", (g, mm, w, h) => (mm != -1 && uiCtl) ? uiCtl.Fill() : 0)
        PosicionarPainel(true)
        dll := A_ScriptDir "\lib\WebView2\" (A_PtrSize = 8 ? "64bit" : "32bit") "\WebView2Loader.dll"
        uiCtl := WebView2.CreateControllerAsync(uiGui.Hwnd, , A_ScriptDir "\.webview", , dll).await2()
        uiWv := uiCtl.CoreWebView2
        uiWv.AddHostObjectToScript("ahk", Ponte())
        uiWv.Navigate("file:///" StrReplace(A_ScriptDir, "\", "/") "/ui/index.html")
        SetTimer UiPush, 1000
        return true
    } catch as e {
        Aviso("Painel indisponível: " e.Message " (o macro segue pelas teclas)", 5000)
        return false
    }
}

; Encaixa o painel colado à direita da janela do Roblox
PosicionarPainel(mostrar := false) {
    global uiGui
    if !uiGui
        return
    if WinExist(JANELA) {
        WinGetPos &rx, &ry, &rw, &rh, JANELA
        opts := Format("x{} y{} w{} h{}", rx + rw, ry, PAINEL_W, rh - 40)
    } else
        opts := Format("w{} h{}", PAINEL_W, 640)
    uiGui.Show(opts (mostrar ? "" : " NA"))
}

; ---------------- Funções chamadas pelo HTML ----------------
class Ponte {
    Ready()  => (UiPush(true), "")
    Toggle() => (AlternarMacro(), UiPush(), "")
    Panic()  => (PararTudo(), UiPush(), "")
    Fit()    => (AjustarRoblox(true), "")
    ResetStats() => (ZerarSessao(), UiPush(), "")
    Record(n)    => (IniciarGravacao(Integer(n)), UiPush(), "")
    StopRecord() => (PararGravacao(), UiPush(), "")
    DeleteRoute(n) {
        try FileDelete PASTA_ROTAS "\fase" Integer(n) ".txt"
        Log("Rota da fase " n " apagada", "warn")
        UiPush()
        return ""
    }
    SaveConfig(cartas, lado, andar, espera, intervalo) {
        SalvarConfig(cartas, lado, andar, espera, intervalo)
        return ""
    }
    Diag() => TextoDiag()
}

; ---------------- AHK -> HTML ----------------
UiPush(comCfg := false) {
    global uiWv
    if !uiWv
        return
    st := Map(
        "status", gravando ? "rec" : ativo ? "on" : (TempoSessao() > 0 ? "paused" : "off"),
        "raids", sessao["raids"], "baus", sessao["baus"], "compras", sessao["compras"],
        "tempo", TempoSessao(), "carta", sessao["carta"],
        "fase", sessao["fase"], "roblox", EstadoRoblox(),
        "rotas", [RotaExiste(1), RotaExiste(2), RotaExiste(3)],
        "gravando", gravando ? gravFase : 0)
    if comCfg
        st["cfg"] := Map("cartas", PRIORIDADE_CARTAS, "lado", TECLA_LADO,
            "andar", ANDAR_CHEFE_MS, "espera", ESPERA_BAUS_S, "intervalo", INTERVALO_MS)
    UiJs(st)
}

UiLog(msg, cls := "") {
    if uiWv
        UiJs(Map("log", [Map("t", FormatTime(, "HH:mm:ss"), "m", msg, "c", cls)]))
}

UiJs(obj) {
    try uiWv.ExecuteScriptAsync("window.gr&&gr.push(" Json(obj) ")")
}

EstadoRoblox() {
    if !WinExist(JANELA)
        return "não encontrado"
    WinGetClientPos , , &w, &h, JANELA
    return w "x" h ((w = ROBLOX_W && h = ROBLOX_H) ? " ✓" : " (F5 ajusta)")
}

RotaExiste(n) => FileExist(PASTA_ROTAS "\fase" n ".txt") ? true : false

; JSON mínimo (Map, Array, string, número, true/false)
Json(v) {
    if v is Map {
        s := ""
        for k, x in v
            s .= (s = "" ? "" : ",") Json(String(k)) ":" Json(x)
        return "{" s "}"
    }
    if v is Array {
        s := ""
        for x in v
            s .= (s = "" ? "" : ",") Json(x)
        return "[" s "]"
    }
    if v is Integer || v is Float
        return String(v)
    s := StrReplace(StrReplace(String(v), "\", "\\"), '"', '\"')
    s := StrReplace(StrReplace(StrReplace(s, "`n", "\n"), "`r", ""), "`t", "\t")
    return '"' s '"'
}
