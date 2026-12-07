; ============================================================
;  core/Teclas.ahk — atalhos configuráveis (aba Config do painel)
;  Úteis em notebooks onde F1–F12 exigem Fn.
; ============================================================

class Teclas {
    static Ativas := Map()      ; acao -> tecla registrada

    static Acoes := Map(
        "start",   () => GodRealm.Alternar(),
        "diag",    () => MsgBox(Visao.Diagnostico(), "GodRealm — diagnóstico"),
        "gravar",  () => Teclas._Gravar(),
        "ponto",   () => (Gravador.Gravando ? Gravador.Marcar("esperar", "-") : 0),
        "ajustar", () => (Janela.Ajustar(), Painel.Encaixar(), Logger.Info("Roblox ajustado: 800x600")),
        "sair",    () => ExitApp())

    static Aplicar() {
        for acao, tecla in this.Ativas
            try Hotkey tecla, "Off"
        this.Ativas := Map()
        for acao, tecla in Config.Geral("teclas") {
            if tecla = "" || !this.Acoes.Has(acao)
                continue
            try {
                Hotkey tecla, this._Chamar.Bind(this, acao), "On"
                this.Ativas[acao] := tecla
            } catch
                Logger.Aviso("Tecla inválida para '" acao "': " tecla)
        }
    }

    static Definir(acao, tecla) {
        tecla := Trim(tecla)
        if tecla != "" {
            try Hotkey tecla, (*) => 0, "Off"     ; valida a sintaxe
            catch
                return Logger.Aviso("Tecla inválida: " tecla " (ex.: F8, ^F1, Numpad1, XButton1)")
        }
        t := Config.Geral("teclas")
        t[acao] := tecla
        Config.DefinirGeral("teclas", t)
        this.Aplicar()
        Logger.Ok("Tecla de '" acao "': " (tecla = "" ? "nenhuma" : tecla))
    }

    static Nome(acao) => this.Ativas.Get(acao, "—")

    static _Chamar(acao, *) => this.Acoes[acao].Call()

    static _Gravar() {
        if Gravador.Gravando
            return Gravador.Parar()
        rotas := Modos.Ativo.Rotas()
        if !rotas.Length
            return Logger.Aviso("Este modo não usa rotas")
        lista := ""
        for r in rotas
            lista .= (lista = "" ? "" : ", ") r
        ib := InputBox("Qual rota gravar? (" lista ")`nComece no início do trecho.", "Gravar rota", "w300 h130", rotas[1])
        if ib.Result = "OK" && ib.Value != ""
            Gravador.Iniciar(Trim(ib.Value))
    }
}
