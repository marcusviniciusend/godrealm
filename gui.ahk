; ============================================================
;  GodRealm — painel (WebView2). Incluído pelo macro.ahk.
;  Se o painel falhar ao abrir, o macro continua funcionando
;  só com as teclas F1–F12 e os avisos (tooltips).
; ============================================================
#Include lib\WebView2\WebView2.ahk

PAINEL_W := 440
uiGui := 0, uiWv := 0, uiCtl := 0, uiMsgToken := 0
movendoJanelas := false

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
        global uiMsgToken := uiWv.add_WebMessageReceived(OnUiMsg)
        OnMessage(0x0003, AoMoverPainel)   ; WM_MOVE: Roblox acompanha o painel
        uiWv.Navigate("file:///" StrReplace(A_ScriptDir, "\", "/") "/ui/index.html")
        SetTimer UiPush, 1000
        return true
    } catch as e {
        Aviso("Painel indisponível: " e.Message " (o macro segue pelas teclas)", 5000)
        return false
    }
}

;  Layout: Roblox à esquerda + painel à direita, centralizados juntos
PosicionarPainel(mostrar := false) {
    global uiGui, movendoJanelas
    if !uiGui
        return
    if !WinExist(JANELA) {
        uiGui.Show(Format("w{} h{}", PAINEL_W, 640) (mostrar ? "" : " NA"))
        return
    }
    WinGetPos , , &rw, &rh, JANELA
    MonitorGetWorkArea MonitorGetPrimary(), &L, &T, &R, &B
    x0 := L + ((R - L) - (rw + PAINEL_W)) // 2
    y0 := T + ((B - T) - rh) // 2
    movendoJanelas := true
    WinMove x0, y0, , , JANELA
    uiGui.Show(Format("x{} y{} w{} h{}", x0 + rw, y0, PAINEL_W, rh - 40) (mostrar ? "" : " NA"))
    movendoJanelas := false
}

; Quando o painel é arrastado, a janela do Roblox vai junto (colada à esquerda)
AoMoverPainel(wParam, lParam, msg, hwnd) {
    global movendoJanelas
    if !uiGui || hwnd != uiGui.Hwnd || movendoJanelas || !WinExist(JANELA)
        return
    if WinGetMinMax(uiGui.Hwnd) != 0
        return
    movendoJanelas := true
    WinGetPos &px, &py, , , uiGui.Hwnd
    WinGetPos , , &rw, , JANELA
    try WinMove px - rw, py, , , JANELA
    movendoJanelas := false
}

; ---------------- HTML -> AHK (postMessage "cmd<US>arg1<US>arg2...") ----------------
OnUiMsg(sender, args) {
    try {
        p := StrSplit(args.TryGetWebMessageAsString(), Chr(31))
        cmd := p.RemoveAt(1)
        switch cmd {
            case "Ready":      UiPush(true)
            case "Toggle":     AlternarMacro()
            case "Panic":      PararTudo()
            case "Fit":        AjustarRoblox(true)
            case "ResetStats": ZerarSessao()
            case "Record":     IniciarGravacao(Integer(p[1]))
            case "StopRecord": PararGravacao()
            case "DeleteRoute":
                try FileDelete PASTA_ROTAS "\fase" Integer(p[1]) ".txt"
                Log("Rota da fase " p[1] " apagada", "warn")
            case "SaveConfig": SalvarConfig(p[1], p[2], p[3], p[4], p[5])
            case "Diag":       UiJs(Map("diag", TextoDiag()))
        }
        if cmd != "Ready"
            UiPush()
    } catch as e
        Log("Erro no painel: " e.Message, "err")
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
