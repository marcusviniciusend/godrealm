; ============================================================
;  core/Sessao.ahk — estatísticas da sessão e registro da última execução
; ============================================================

class Sessao {
    static raids := 0, baus := 0, compras := 0, travas := 0
    static carta := "", tela := "", fase := "", cicloMs := 0
    static _acum := 0, _desde := 0
    static _execInicio := "", _execRaids0 := 0, _execBaus0 := 0, _execCompras0 := 0, _execTravas0 := 0
    static _ultimaRaidEm := 0, _duracoes := []
    static Arq := A_ScriptDir "\config\ultima_execucao.json"

    static Rodando(sim) {
        if sim && !this._desde
            this._desde := A_TickCount
        else if !sim && this._desde
            this._acum += A_TickCount - this._desde, this._desde := 0
    }

    static Segundos() => (this._acum + (this._desde ? A_TickCount - this._desde : 0)) // 1000

    ; ---- uma "execução" = de um Start até a próxima pausa/parada ----
    static InicioExecucao() {
        this._execInicio := FormatTime(, "dd/MM HH:mm:ss")
        this._execRaids0 := this.raids, this._execBaus0 := this.baus
        this._execCompras0 := this.compras, this._execTravas0 := this.travas
        this._ultimaRaidEm := A_TickCount
    }

    static FimExecucao(motivo) {
        if this._execInicio = ""
            return
        r := Map("inicio", this._execInicio, "fim", FormatTime(, "dd/MM HH:mm:ss"), "motivo", motivo,
            "tela", this.tela, "fase", this.fase,
            "raids", this.raids - this._execRaids0, "baus", this.baus - this._execBaus0,
            "compras", this.compras - this._execCompras0, "travas", this.travas - this._execTravas0)
        this._execInicio := ""
        try {
            DirCreate A_ScriptDir "\config"
            f := FileOpen(this.Arq, "w", "UTF-8")
            f.Write(JSON.stringify(r)), f.Close()
        }
    }

    static UltimaExecucao() {
        if !FileExist(this.Arq)
            return "nenhuma ainda"
        try {
            r := JSON.parse(FileRead(this.Arq, "UTF-8"))
            return Format("{} → {} · {} raid(s), {} baú(s), {} compra(s) barrada(s), {} travamento(s) · terminou: {} (tela '{}', {})"
                , r["inicio"], r["fim"], r["raids"], r["baus"], r["compras"], r["travas"], r["motivo"], r["tela"], r["fase"])
        }
        return "ilegível"
    }

    ; ---- tempo médio por raid (últimas 5) ----
    static RaidCompleta() {
        this.raids++
        if this._ultimaRaidEm {
            this._duracoes.Push((A_TickCount - this._ultimaRaidEm) // 1000)
            if this._duracoes.Length > 5
                this._duracoes.RemoveAt(1)
        }
        this._ultimaRaidEm := A_TickCount
    }

    static MediaRaid() {
        if !this._duracoes.Length
            return 0
        t := 0
        for d in this._duracoes
            t += d
        return t // this._duracoes.Length
    }

    static Zerar() {
        this.raids := this.baus := this.compras := this.travas := 0
        this.carta := this.tela := this.fase := ""
        this._acum := 0, this._duracoes := []
        this._desde := this._desde ? A_TickCount : 0
        this._ultimaRaidEm := this._desde ? A_TickCount : 0
    }

    static ParaUi() => Map("raids", this.raids, "baus", this.baus, "compras", this.compras
        , "travas", this.travas, "tempo", this.Segundos(), "carta", this.carta
        , "fase", this.fase, "tela", this.tela, "cicloMs", this.cicloMs, "mediaRaid", this.MediaRaid())
}
