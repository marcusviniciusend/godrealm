; ============================================================
;  core/Sessao.ahk — estatísticas da sessão atual
; ============================================================

class Sessao {
    static raids := 0, baus := 0, compras := 0, travas := 0
    static carta := "", tela := "", fase := "", cicloMs := 0
    static _acum := 0, _desde := 0

    static Rodando(sim) {
        if sim && !this._desde
            this._desde := A_TickCount
        else if !sim && this._desde
            this._acum += A_TickCount - this._desde, this._desde := 0
    }

    static Segundos() => (this._acum + (this._desde ? A_TickCount - this._desde : 0)) // 1000

    static Zerar() {
        this.raids := this.baus := this.compras := this.travas := 0
        this.carta := this.tela := this.fase := ""
        this._acum := 0
        this._desde := this._desde ? A_TickCount : 0
    }

    static ParaUi() => Map("raids", this.raids, "baus", this.baus, "compras", this.compras
        , "travas", this.travas, "tempo", this.Segundos(), "carta", this.carta
        , "fase", this.fase, "tela", this.tela, "cicloMs", this.cicloMs)
}
