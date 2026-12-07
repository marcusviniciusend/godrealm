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
        if !GodRealm.ChecarFoco()
            return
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
        if this._travasSeguidas >= 3
            GodRealm.PausarPorProblema("3 travamentos seguidos na tela '" t.nome "' (prints em logs\shots)", "travou")
    }

    static Reiniciar() => (this._tela := "", this._desde := A_TickCount, this._travasSeguidas := 0)
}

; ---------------- controle geral ----------------
class GodRealm {
    static Versao := "0.18"
    static Ativo := false
    static ContandoStart := false
    static _timer := ObjBindMethod(Motor, "Ciclo")
    static _execRaids := 0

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
        Teclas.Aplicar()
        Janela.Ajustar()
        Painel.Abrir()
        Logger.Info("GodRealm " this.Versao " · modo " Modos.Lista[id].Nome
            . (Visao.TemFindText ? "" : " · FindText não encontrado (usando só OCR)"))
        if Janela.Existe() && Sistema.RobloxComoAdmin()
            Logger.Erro("O Roblox está rodando como ADMINISTRADOR: abra o GodRealm como administrador também, senão as teclas não chegam ao jogo", false)
    }

    static Alternar(viaPainel := false) => this.Ativo || this.ContandoStart ? this.Pausar("pausado por você", true) : this.Start(viaPainel)

    static Start(viaPainel := false) {
        if this.Ativo || this.ContandoStart || Gravador.Gravando
            return
        if !Janela.Existe()
            return Logger.Aviso("Roblox não encontrado — abra o jogo primeiro")
        if Sistema.RobloxComoAdmin()
            return this._Problema("Roblox está como administrador — abra o GodRealm como administrador", "nao_comeca")
        ; contagem regressiva ao iniciar pelo painel: dá tempo de tirar a mão do mouse
        n := viaPainel ? Config.Geral("contagem_s") : 0
        if n > 0 {
            this.ContandoStart := true
            Janela.Ativar()
            Loop n {
                if !this.ContandoStart
                    return
                Painel.Contagem(n - A_Index + 1)
                Logger.Toast("GodRealm começa em " (n - A_Index + 1) "…", 1100)
                Sleep 1000
            }
            this.ContandoStart := false
            Painel.Contagem(0)
        }
        this.Ativo := true, this._execRaids := 0
        Sessao.Rodando(true), Sessao.InicioExecucao()
        Motor.Reiniciar()
        Modos.Ativo.AoIniciar()
        Janela.Ativar()
        SetTimer this._timer, Config.Opcao("intervalo_ms", 400)
        lim := Config.Geral("limite_raids")
        Logger.Ok("Macro ON" (lim ? " · limite: " lim " raid(s)" : ""))
        Painel.Atualizar()
    }

    static Pausar(motivo := "pausado", avisar := false) {
        if this.ContandoStart {
            this.ContandoStart := false
            Painel.Contagem(0)
            Logger.Aviso("Start cancelado")
            return
        }
        if !this.Ativo
            return
        this.Ativo := false
        SetTimer this._timer, 0
        Sessao.Rodando(false)
        Entrada.SoltarTudo()
        Sessao.FimExecucao(motivo)
        if avisar
            Logger.Aviso("Macro pausado")
        Painel.Atualizar()
    }

    ; pausa automática por problema: registra o motivo e abre a Ajuda no sintoma certo
    static _Problema(motivo, sintoma) {
        this.Pausar(motivo)
        SoundBeep 900, 250
        Logger.Erro("Parou: " motivo, false)
        if Config.Geral("abrir_ajuda_ao_parar")
            Painel.MostrarAjuda(sintoma)
    }

    static PausarPorProblema(motivo, sintoma := "") => this._Problema(motivo, sintoma)

    static Parar() {
        Gravador.Parar()
        this.Pausar("Stop")
        Entrada.SoltarTudo()
        Logger.Erro("STOP: macro parado e teclas soltas", false)
    }

    ; Roblox precisa estar em foco. Painel GodRealm em foco: devolve o foco ao
    ; jogo. Outro programa: pausa (opção) para nunca apertar teclas fora do jogo.
    static ChecarFoco() {
        if !this.Ativo
            return false
        if Janela.Ativa()
            return true
        if Painel.Gui && WinActive("ahk_id " Painel.Gui.Hwnd)
            return Janela.Ativar()
        if Config.Geral("pausar_sem_foco") {
            this._Problema("o Roblox deixou de ser a janela ativa", "para_sozinho")
            return false
        }
        return Janela.Ativar()
    }

    static AoCompletarRaid() {
        Sessao.RaidCompleta()
        this._execRaids++
        lim := Config.Geral("limite_raids")
        if lim && this._execRaids >= lim {
            this.Pausar("limite de " lim " raid(s) atingido")
            Logger.Ok("Limite de " lim " raid(s) atingido — pausado")
            SoundBeep 1200, 200
        }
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
