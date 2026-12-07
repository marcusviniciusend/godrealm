; ============================================================
;  ui/Painel.ahk — painel GodRealm (WebView2 + ui/index.html)
;  Roblox à esquerda + painel à direita, centralizados; arrastar
;  o painel leva o Roblox junto. Se o painel falhar, o macro
;  segue pelas teclas F1–F12.
;  HTML -> AHK: postMessage(JSON {cmd, args})   AHK -> HTML: gr.push({...})
; ============================================================
#Include ..\lib\WebView2\WebView2.ahk

class Painel {
    static Largura := 440
    static Gui := 0, Ctl := 0, Wv := 0, _token := 0, _movendo := false

    static Abrir() {
        try {
            this.Gui := Gui("+Resize +MinSize360x480" (Config.Geral("painel_no_topo") ? " +AlwaysOnTop" : ""), "GodRealm")
            this.Gui.BackColor := "0b0b10"
            this.Gui.OnEvent("Close", (*) => ExitApp())
            this.Gui.OnEvent("Size", (g, mm, *) => (mm != -1 && this.Ctl) ? this.Ctl.Fill() : 0)
            this.Encaixar(true)
            dll := A_ScriptDir "\lib\WebView2\" (A_PtrSize = 8 ? "64bit" : "32bit") "\WebView2Loader.dll"
            this.Ctl := WebView2.CreateControllerAsync(this.Gui.Hwnd, , A_ScriptDir "\.webview", , dll).await2()
            this.Wv := this.Ctl.CoreWebView2
            this._token := this.Wv.add_WebMessageReceived(ObjBindMethod(this, "_AoMensagem"))
            OnMessage(0x0003, ObjBindMethod(this, "_AoMover"))   ; WM_MOVE
            this.Wv.Navigate("file:///" StrReplace(A_ScriptDir, "\", "/") "/ui/index.html")
            SetTimer ObjBindMethod(this, "Atualizar"), 1000
        } catch as e {
            this.Wv := 0
            Logger.Toast("Painel indisponível: " e.Message " — use F1–F12", 6000)
        }
    }

    ; ---------------- layout ----------------
    static Encaixar(mostrar := false) {
        if !this.Gui
            return
        if !Janela.Existe() {
            this.Gui.Show(Format("w{} h{}", this.Largura, 640) (mostrar ? "" : " NA"))
            return
        }
        WinGetPos , , &rw, &rh, Janela.Alvo
        MonitorGetWorkArea MonitorGetPrimary(), &L, &T, &R, &B
        x0 := L + ((R - L) - (rw + this.Largura)) // 2
        y0 := T + ((B - T) - rh) // 2
        this._movendo := true
        WinMove x0, y0, , , Janela.Alvo
        this.Gui.Show(Format("x{} y{} w{} h{}", x0 + rw, y0, this.Largura, rh - 40) (mostrar ? "" : " NA"))
        this._movendo := false
    }

    static _AoMover(wParam, lParam, msg, hwnd) {
        if !this.Gui || hwnd != this.Gui.Hwnd || this._movendo || !Janela.Existe()
            return
        if WinGetMinMax(this.Gui.Hwnd) != 0
            return
        this._movendo := true
        WinGetPos &px, &py, , , this.Gui.Hwnd
        WinGetPos , , &rw, , Janela.Alvo
        try WinMove px - rw, py, , , Janela.Alvo
        this._movendo := false
    }

    ; ---------------- HTML -> AHK ----------------
    static _AoMensagem(sender, args) {
        try {
            m := JSON.parse(args.TryGetWebMessageAsString())
            cmd := m["cmd"], a := MapGet(m, "args", [])
            switch cmd {
                case "ready":        this.Atualizar(true)
                case "toggle":       GodRealm.Alternar(true)
                case "stop":         GodRealm.Parar()
                case "fit":          Janela.Ajustar(), this.Encaixar(), Logger.Info("Roblox ajustado: 800x600")
                case "reset":        Sessao.Zerar(), Logger.Info("Sessão zerada")
                case "record":       Gravador.Iniciar(a[1])
                case "stopRecord":   Gravador.Parar()
                case "markFight":
                    if Gravador.Gravando
                        Gravador.Marcar("esperar", "-"), Janela.Ativar()   ; devolve o foco pra continuar andando
                case "deleteRoute":  Gravador.Apagar(a[1])
                case "setMode":      GodRealm.TrocarModo(a[1])
                case "saveOptions":  this._SalvarOpcoes(a[1])
                case "restoreDefaults":
                    Config.RestaurarPadrao(), GodRealm.AplicarIntervalo(), Logger.Aviso("Opções restauradas para o padrão do modo")
                    this.Atualizar(true)
                case "diag":         this._Js(Map("diag", Visao.Diagnostico()))
                case "captureTool":  this._AbrirCaptura()
                case "savePattern":  this._SalvarPadrao(a[1], a[2])
                case "testDetector": this._TestarDetector(a[1])
                case "setGeral":     this._SetGeral(a[1], a[2])
                case "setKey":       Teclas.Definir(a[1], a[2]), this.Atualizar(true)
                case "copyInfo":     A_Clipboard := Ajuda.Info(), Logger.Ok("Informações copiadas — cole no Discord/WhatsApp")
                case "quickFix":     Ajuda.CorrecaoRapida(a[1]), this.Atualizar(true)
                case "help":         this._Js(Map("ajuda", Ajuda.ParaUi()))
                case "openFolder":   Run A_ScriptDir "\" (a[1] = "logs" ? "logs" : "modos\" Config.ModoId)
            }
            if cmd != "ready"
                this.Atualizar()
        } catch as e
            Logger.Erro("Erro no painel: " e.Message, false)
    }

    static _SetGeral(k, v) {
        if !Config.GeralPadrao.Has(k) || k = "teclas"
            return
        Config.DefinirGeral(k, v)
        if k = "painel_no_topo" && this.Gui
            WinSetAlwaysOnTop v ? 1 : 0, this.Gui.Hwnd
        Logger.Ok("Configuração salva")
        this.Atualizar(true)
    }

    static Contagem(n) {
        if this.Wv
            this._Js(Map("contagem", n))
    }

    ; abre a aba Ajuda já no sintoma do problema
    static MostrarAjuda(sintoma := "") {
        if !this.Wv
            return
        try WinActivate "ahk_id " this.Gui.Hwnd
        this._Js(Map("ajuda", Ajuda.ParaUi(), "abrirAjuda", sintoma))
    }

    static _SalvarOpcoes(opcoes) {
        for k, v in opcoes
            Config.DefinirOpcao(k, v)
        Config.SalvarUsuario()
        GodRealm.AplicarIntervalo()
        Logger.Ok("Configurações salvas")
        this.Atualizar(true)
    }

    static _AbrirCaptura() {
        if !Visao.TemFindText
            return Logger.Aviso("FindText não encontrado: coloque FindText.ahk em lib\")
        GodRealm.Pausar()
        FindText().Gui("Show")
        Logger.Info("Captura aberta: selecione a área no Roblox, clique em Capture e copie o texto do padrão (|<...>...)")
    }

    static _SalvarPadrao(nome, texto) {
        texto := Trim(texto)
        if texto != "" && !RegExMatch(texto, "\|<.*>")
            return Logger.Aviso("Isso não parece um padrão do FindText (deve começar com |<nome>)")
        ; aceita a linha inteira copiada do FindText: Text:="|<...>..."
        if RegExMatch(texto, '"(\|<[^"]+)"', &mm)
            texto := mm[1]
        Config.DefinirPadrao(nome, texto)
        Logger.Ok(texto = "" ? "Padrão de '" nome "' removido" : "Padrão de '" nome "' salvo em modo.json")
        this.Atualizar(true)
    }

    static _TestarDetector(nome) {
        Visao.NovoQuadro()
        a := Visao.Achar(nome)
        if a {
            Logger.Ok("'" nome "' encontrado via " a.metodo " em (" a.x "," a.y ")")
            if Visao.TemFindText
                FindText().MouseTip(a.x, a.y)
        } else
            Logger.Aviso("'" nome "' NÃO encontrado na tela agora")
    }

    ; ---------------- AHK -> HTML ----------------
    static Atualizar(completo := false) {
        if !this.Wv
            return
        st := Map(
            "status", Gravador.Gravando ? "rec" : GodRealm.Ativo ? "on" : (Sessao.Segundos() > 0 ? "paused" : "off"),
            "sessao", Sessao.ParaUi(),
            "roblox", Janela.Descricao(),
            "gravando", Gravador.Gravando ? Gravador.Nome : "",
            "gravPontos", Gravador.Pontos, "gravTempo", Gravador.Segundos(),
            "rotas", this._Rotas())
        if completo {
            st["versao"] := GodRealm.Versao
            st["modo"] := Map("id", Config.ModoId, "nome", Modos.Lista[Config.ModoId].Nome)
            st["modos"] := Modos.ParaUi()
            st["opcoes"] := Config.TodasOpcoes()
            st["opcoesUi"] := MapGet(Config.Modo, "opcoes_ui", [])
            st["findtext"] := Visao.TemFindText ? 1 : 0
            st["detectores"] := this._Detectores()
            st["geral"] := Config.TodasGerais()
            st["ajuda"] := Ajuda.ParaUi()
        }
        this._Js(st)
    }

    static Ponto(n) {
        if this.Wv
            this._Js(Map("ponto", n, "gravPontos", n))
    }

    static Log(msg, cls := "") {
        if this.Wv
            this._Js(Map("log", [Map("t", Agora(), "m", msg, "c", cls)]))
    }

    static _Rotas() {
        r := []
        for nome in Modos.Ativo.Rotas()
            r.Push(Map("nome", nome, "existe", Gravador.Existe(nome)))
        return r
    }

    static _Detectores() {
        r := []
        for nome, d in Config.Modo["detectores"]
            r.Push(Map("nome", nome, "padrao", MapGet(d, "padrao", "") != "" ? 1 : 0
                , "ocr", MapGet(d, "ocr", []).Length ? 1 : 0, "clique", MapGet(d, "clique", "") is Array ? 1 : 0))
        return r
    }

    static _Js(obj) {
        try this.Wv.ExecuteScriptAsync("window.gr&&gr.push(" JsonUi(obj) ")")
    }
}
