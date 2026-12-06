; ============================================================
;  core/Motor.ahk — motor de estados, registro de modos e controle
;
;  A cada ciclo o motor pergunta às TELAS do modo ativo, em ordem
;  de prioridade, "você está na tela?" (detectar) e executa a ação
;  da primeira que responder sim (agir). Se ficar preso na mesma
;  tela por tempo demais, chama a recuperação do modo e registra
;  um print no log.
; ============================================================

; ---------------- registro de modos ----------------
class Modos {
    static Lista := Map()      ; id -> classe
    static Ativo := 0          ; instância do modo ativo

    static Registrar(cls) => this.Lista[cls.Id] := cls
    static Pasta(id) => A_ScriptDir "\modos\" id

    static Ativar(id) {
        if !this.Lista.Has(id)
            throw Error("Modo desconhecido: " id)
        Config.CarregarModo(id)
        this.Ativo := this.Lista[id]()
        Config.SalvarUsuario()
    }

    static ParaUi() {
        r := []
        for id, cls in this.Lista
            r.Push(Map("id", id, "nome", cls.Nome))
        return r
    }
}

; ---------------- base de todo modo ----------------
; Um modo novo: copie modos\curse-city, troque Id/Nome, ajuste o
; modo.json e as telas. Registre em modos\_modos.ahk.
class ModoBase {
    static Id := "", Nome := ""

    __New() {
        this._telas := this.Telas()
        this.AoIniciar()
    }

    ; [Tela(nome, detectar, agir, maxSeg?), ...] em ordem de prioridade
    Telas() => []

    ; nomes das rotas que este modo usa (para o painel e o F3)
    Rotas() => []

    AoIniciar() {
    }

    ; chamado quando o motor fica preso numa tela
    Recuperar(tela) {
        Entrada.Tecla("Esc")
    }

    ; helper para declarar telas
    Tela(nome, detectar, agir, maxSeg := 0) => {nome: nome, detectar: detectar, agir: agir, maxSeg: maxSeg}
}

; ---------------- motor ----------------
class Motor {
    static _tela := "", _desde := 0, _travasSeguidas := 0, _avisouNada := false

    static Ciclo() {
        if !GodRealm.Ativo
            return
        if !Janela.Existe() {
            Sessao.tela := "Roblox não encontrado"
            return
        }
        Janela.Ativar()
        Visao.NovoQuadro()
        t0 := A_TickCount
        try {
            for t in Modos.Ativo._telas {
                if t.detectar.Call() {
                    Sessao.cicloMs := A_TickCount - t0
                    this._Entrou(t)
                    t.agir.Call()
                    this._ChecarTrava(t)
                    return
                }
            }
            Sessao.cicloMs := A_TickCount - t0
            this._Entrou({nome: "—", maxSeg: 0})
            if A_TickCount - this._desde > 15000 && !this._avisouNada {
                this._avisouNada := true
                Logger.Aviso("Nenhuma tela reconhecida há 15 s — veja a aba Diag (ou capture um padrão em Visão)")
                Logger.SalvarPrint("nenhuma tela")
            }
        } catch as e {
            Logger.Erro("Erro no ciclo (" Sessao.tela "): " e.Message " @ linha " e.Line)
            Sleep 500
        }
    }

    static _Entrou(t) {
        if t.nome != this._tela {
            this._tela := t.nome, this._desde := A_TickCount, this._avisouNada := false
            Sessao.tela := t.nome
            if t.nome != "—"
                this._travasSeguidas := 0
        }
    }

    static _ChecarTrava(t) {
        limite := t.maxSeg ? t.maxSeg : Config.Opcao("trava_seg", 30)
        if (A_TickCount - this._desde) / 1000 < limite
            return
        Sessao.travas++, this._travasSeguidas++
        Logger.Erro("Preso na tela '" t.nome "' há " limite " s — tentando recuperar")
        try Modos.Ativo.Recuperar(t)
        this._desde := A_TickCount
        if this._travasSeguidas >= 3 {
            GodRealm.Pausar()
            SoundBeep 900, 400
            Logger.Erro("Pausado: 3 travamentos seguidos. Veja os prints em logs\shots.", false)
        }
    }

    static Reiniciar() => (this._tela := "", this._desde := A_TickCount, this._travasSeguidas := 0)
}

; ---------------- controle geral ----------------
class GodRealm {
    static Versao := "0.16"
    static Ativo := false
    static _timer := ObjBindMethod(Motor, "Ciclo")

    static Iniciar() {
        Visao.Iniciar()
        Config.Carregar()
        id := Config.Usuario["modo"]
        if !Modos.Lista.Has(id)
            for primeiro in Modos.Lista {
                id := primeiro
                break
            }
        Modos.Ativar(id)
        Janela.Ajustar()
        Painel.Abrir()
        Logger.Info("GodRealm " this.Versao " · modo " Modos.Lista[id].Nome
            . (Visao.TemFindText ? "" : " · FindText não encontrado (usando só OCR)"))
    }

    static Alternar() => this.Ativo ? this.Pausar(true) : this.Start()

    static Start() {
        if this.Ativo || Gravador.Gravando
            return
        if !Janela.Existe()
            return Logger.Aviso("Roblox não encontrado — abra o jogo primeiro")
        this.Ativo := true
        Sessao.Rodando(true)
        Motor.Reiniciar()
        Modos.Ativo.AoIniciar()
        Janela.Ativar()
        SetTimer this._timer, Config.Opcao("intervalo_ms", 400)
        Logger.Ok("Macro ON")
        Painel.Atualizar()
    }

    static Pausar(avisar := false) {
        if !this.Ativo
            return
        this.Ativo := false
        SetTimer this._timer, 0
        Sessao.Rodando(false)
        Entrada.SoltarTudo()
        if avisar
            Logger.Aviso("Macro pausado")
        Painel.Atualizar()
    }

    static Parar() {
        Gravador.Parar()
        this.Pausar()
        Entrada.SoltarTudo()
        Logger.Erro("STOP: macro parado e teclas soltas", false)
    }

    static TrocarModo(id) {
        if this.Ativo
            return Logger.Aviso("Pause o macro antes de trocar de modo")
        Modos.Ativar(id)
        Logger.Info("Modo: " Modos.Lista[id].Nome)
        Painel.Atualizar(true)
    }

    static AplicarIntervalo() {
        if this.Ativo
            SetTimer this._timer, Config.Opcao("intervalo_ms", 400)
    }
}
