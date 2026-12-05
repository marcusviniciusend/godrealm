#Requires AutoHotkey v2.0
#SingleInstance Force
#Include lib\OCR.ahk   ; https://github.com/Descolada/OCR

; ============================================================
;  Roblox Raid Macro — aperta E com trava de compra via OCR
;  F1 = liga/desliga | F2 = debug do OCR | F12 = sair
; ============================================================

; ---------- CONFIG (Roblox em tela cheia 1920x1080) ----------
INTERVALO_MS := 400
PROMPT := [650, 480, 700, 160]   ; x, y, largura, altura: onde aparece o "E ..."
CENTRO := [480, 200, 960, 680]   ; onde a tela de compra apareceria
OCR_ESCALA := 2

BLOQ_PROMPT := ["comprar", "chave", "robux"]
BLOQ_TELA   := ["comprar", "compra", "robux", "buy", "purchase"]
BOTOES_SAIR := ["cancelar", "cancel", "fechar", "close"]
; -------------------------------------------------------------

CoordMode "Mouse", "Screen"
ativo := false

F1:: {
    global ativo := !ativo
    Aviso(ativo ? "Macro ON" : "Macro OFF")
    SetTimer Ciclo, ativo ? INTERVALO_MS : 0
}

F2:: MsgBox "PROMPT:`n" Ler(PROMPT) "`n`nCENTRO:`n" Ler(CENTRO), "Debug OCR"

F12:: ExitApp

Ciclo() {
    global ativo
    if !WinActive("ahk_exe RobloxPlayerBeta.exe")
        return

    ; 1) Trava geral: se abriu uma tela de compra, cancela e pausa
    if (p := Contem(Ler(CENTRO), BLOQ_TELA)) {
        ativo := false
        SetTimer Ciclo, 0
        ok := SairDaCompra()
        SoundBeep 1000, 300
        Aviso("PAUSADO: tela de compra (" p ")" (ok ? " — fechada" : " — FECHE MANUALMENTE"), 5000)
        return
    }

    ; 2) Só aperta E se o prompt não for de compra
    if (p := Contem(Ler(PROMPT), BLOQ_PROMPT)) {
        Aviso("Pulando: prompt de " p)
        return
    }
    Send "{e down}"
    Sleep 60
    Send "{e up}"
}

SairDaCompra() {
    Loop 3 {
        try r := OCR.FromRect(CENTRO[1], CENTRO[2], CENTRO[3], CENTRO[4], {scale: OCR_ESCALA})
        catch
            r := ""
        if r {
            for txt in BOTOES_SAIR {
                try {
                    b := r.FindString(txt)
                    ; Se o clique cair no lugar errado, some CENTRO[1] ao x e CENTRO[2] ao y
                    Click b.x + b.w // 2, b.y + b.h // 2
                    Sleep 500
                    if !Contem(Ler(CENTRO), BLOQ_TELA)
                        return true
                }
            }
        }
        ; Plano B: Esc (no Roblox pode abrir o menu do jogo)
        Send "{Esc}"
        Sleep 500
        t := Ler(CENTRO)
        if !Contem(t, BLOQ_TELA) {
            if InStr(t, "reset") || InStr(t, "leave") || InStr(t, "sair")
                Send "{Esc}"
            return true
        }
    }
    return false
}

Ler(r) {
    try return StrLower(OCR.FromRect(r[1], r[2], r[3], r[4], {scale: OCR_ESCALA}).Text)
    return ""
}

Contem(texto, lista) {
    for palavra in lista
        if InStr(texto, palavra)
            return palavra
    return ""
}

Aviso(msg, ms := 1500) {
    ToolTip msg
    SetTimer () => ToolTip(), -ms
}
