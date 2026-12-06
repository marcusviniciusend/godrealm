; ============================================================
;  input/Entrada.ahk — teclado e mouse
;  Toda entrada passa por aqui: garante foco no Roblox, tempos
;  padronizados e que nenhuma tecla fique presa no Stop.
; ============================================================

class Entrada {
    static Presas := Map()

    static Tecla(k, segurarMs := 60) {
        if !Janela.Ativar()
            return false
        this.Apertar(k)
        Sleep segurarMs
        this.Soltar(k)
        return true
    }

    static Apertar(k) {
        Send "{" k " down}"
        this.Presas[k] := true
    }

    static Soltar(k) {
        Send "{" k " up}"
        if this.Presas.Has(k)
            this.Presas.Delete(k)
    }

    static SoltarTudo() {
        for k in ["w", "a", "s", "d", "e", "LButton"]
            try Send "{" k " up}"
        this.Presas := Map()
    }

    ; clique em coordenada de tela; volta o mouse para onde estava
    static Clicar(x, y) {
        if !Janela.Ativar()
            return false
        MouseGetPos &mx, &my
        MouseMove x, y, 0
        Sleep 40                      ; o Roblox ignora cliques sem hover antes
        Click
        Sleep 40
        MouseMove mx, my, 0
        return true
    }

    ; clique em fração da área interna da janela
    static ClicarFrac(fx, fy) {
        p := Janela.PontoTela(fx, fy)
        return this.Clicar(p.x, p.y)
    }
}
