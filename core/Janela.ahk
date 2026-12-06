; ============================================================
;  core/Janela.ahk — a janela do Roblox
;  Todas as regiões do projeto são frações (0.0–1.0) da ÁREA
;  INTERNA da janela; aqui elas viram coordenadas de tela.
; ============================================================

class Janela {
    static Alvo := "ahk_exe RobloxPlayerBeta.exe"
    static LarguraPadrao := 800, AlturaPadrao := 600

    static Existe() => WinExist(this.Alvo)
    static Ativa()  => WinActive(this.Alvo)

    static Ativar() {
        if !this.Existe()
            return false
        if !this.Ativa() {
            try WinActivate this.Alvo
            WinWaitActive this.Alvo, , 1
        }
        return this.Ativa()
    }

    ; área interna (sem borda/barra de título) em coordenadas de tela
    static RetanguloTela() {
        WinGetClientPos &x, &y, &w, &h, this.Alvo
        return {x: x, y: y, w: w, h: h}
    }

    static TamanhoCerto() {
        if !this.Existe()
            return false
        r := this.RetanguloTela()
        return r.w = this.LarguraPadrao && r.h = this.AlturaPadrao
    }

    static RegiaoTela(frac) {
        r := this.RetanguloTela()
        return {x: r.x + Round(frac[1] * r.w), y: r.y + Round(frac[2] * r.h)
              , w: Round(frac[3] * r.w), h: Round(frac[4] * r.h)}
    }

    static PontoTela(fx, fy) {
        r := this.RetanguloTela()
        return {x: r.x + Round(fx * r.w), y: r.y + Round(fy * r.h)}
    }

    ; deixa a área interna exatamente em Largura x Altura
    static Ajustar() {
        if !this.Existe()
            return false
        if WinGetMinMax(this.Alvo) != 0
            WinRestore this.Alvo
        WinGetPos , , &ow, &oh, this.Alvo
        WinGetClientPos , , &cw, &ch, this.Alvo
        WinMove , , this.LarguraPadrao + (ow - cw), this.AlturaPadrao + (oh - ch), this.Alvo
        return true
    }

    static Descricao() {
        if !this.Existe()
            return "não encontrado"
        r := this.RetanguloTela()
        return r.w "x" r.h (this.TamanhoCerto() ? " ✓" : " (Ajustar)")
    }
}
