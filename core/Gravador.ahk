; ============================================================
;  core/Gravador.ahk — grava e reproduz rotas (W/A/S/D)
;  Arquivo: modos/<id>/rotas/<nome>.txt, uma linha por evento:
;     <ms desde o início>|down|w
;     <ms>|up|w
;     <ms>|esperar|-        <- ponto de luta (F4)
; ============================================================

class Gravador {
    static Gravando := false
    static Nome := "", Pontos := 0, _inicio := 0, _linhas := [], _presas := Map()

    static Pasta() => Modos.Pasta(Config.ModoId) "\rotas"
    static Arquivo(nome) => this.Pasta() "\" nome ".txt"
    static Segundos() => this.Gravando ? (A_TickCount - this._inicio) // 1000 : 0
    static Existe(nome) => FileExist(this.Arquivo(nome)) ? 1 : 0

    static Iniciar(nome) {
        if this.Gravando
            return
        GodRealm.Pausar("gravando rota")
        this.Nome := nome, this.Pontos := 0, this._linhas := [], this._presas := Map()
        this._inicio := A_TickCount, this.Gravando := true
        Janela.Ativar()
        Logger.Aviso("● Gravando rota '" nome "' — F4 marca ponto de luta, F3 para")
        Painel.Atualizar()
    }

    static Parar() {
        if !this.Gravando
            return
        this.Gravando := false
        DirCreate this.Pasta()
        txt := ""
        for l in this._linhas
            txt .= l "`n"
        arq := this.Arquivo(this.Nome)
        try FileDelete arq
        FileAppend txt, arq, "UTF-8"
        Logger.Ok("Rota '" this.Nome "' salva (" this._linhas.Length " eventos, " this.Pontos " ponto(s) de luta)")
        Painel.Atualizar()
    }

    static Apagar(nome) {
        try FileDelete this.Arquivo(nome)
        Logger.Aviso("Rota '" nome "' apagada")
    }

    static Marcar(acao, k) {
        if acao = "down" {
            if this._presas.Get(k, false)
                return                      ; ignora auto-repeat do teclado
            this._presas[k] := true
        } else if acao = "up"
            this._presas[k] := false
        else if acao = "esperar" {
            this.Pontos++
            Logger.Info("⚑ Ponto de luta " this.Pontos " marcado")
            Painel.Ponto(this.Pontos)
        }
        this._linhas.Push((A_TickCount - this._inicio) "|" acao "|" k)
    }

    ; Reproduz a rota. aoEsperar() é chamado em cada ponto de luta
    ; (o modo decide como esperar, ex.: até o DPS voltar a 0).
    ; Retorna false se o macro foi pausado no meio.
    static Tocar(nome, aoEsperar) {
        arq := this.Arquivo(nome)
        if !FileExist(arq)
            return true
        Logger.Info("Rota '" nome "'")
        presas := Map(), t0 := A_TickCount, pausa := 0, ok := true
        for linha in StrSplit(FileRead(arq, "UTF-8"), "`n", "`r") {
            if linha = ""
                continue
            p := StrSplit(linha, "|")
            if p.Length < 3
                continue
            espera := Integer(p[1]) + pausa - (A_TickCount - t0)
            if espera > 0
                Sleep espera
            if !GodRealm.Ativo || !GodRealm.ChecarFoco() {
                ok := false
                break
            }
            switch p[2] {
                case "down": Entrada.Apertar(p[3]), presas[p[3]] := true
                case "up":
                    Entrada.Soltar(p[3])
                    if presas.Has(p[3])
                        presas.Delete(p[3])
                case "esperar":
                    ini := A_TickCount
                    for k in presas
                        Entrada.Soltar(k)
                    aoEsperar()
                    for k in presas
                        Entrada.Apertar(k)
                    pausa += A_TickCount - ini
            }
        }
        Entrada.SoltarTudo()
        return ok
    }
}

; F4 (ponto de luta) é configurável: veja core\Teclas.ahk
#HotIf Gravador.Gravando
~*w:: Gravador.Marcar("down", "w")
~*w up:: Gravador.Marcar("up", "w")
~*a:: Gravador.Marcar("down", "a")
~*a up:: Gravador.Marcar("up", "a")
~*s:: Gravador.Marcar("down", "s")
~*s up:: Gravador.Marcar("up", "s")
~*d:: Gravador.Marcar("down", "d")
~*d up:: Gravador.Marcar("up", "d")
#HotIf
