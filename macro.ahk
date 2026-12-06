#Requires AutoHotkey v2.0
#SingleInstance Force
#Include lib\OCR.ahk   ; https://github.com/Descolada/OCR
#Include gui.ahk

; ============================================================
;  GodRealm — macro de raid (Curse City) com OCR · by margod
;  F1 = start/pause | F2 = debug do OCR | F5 = ajustar Roblox | F12 = sair
;  F3 = grava/para rota de uma fase | F4 = (gravando) marca "esperar inimigos"
;  Todas as regiões são FRAÇÕES da área da janela do Roblox
;  (funciona em janela ou tela cheia, em qualquer tamanho).
; ============================================================

; ======================== CONFIG ============================
JANELA       := "ahk_exe RobloxPlayerBeta.exe"
INTERVALO_MS := 400
OCR_ESCALA   := 2
; Se os cliques via OCR caírem no lugar errado, troque para true
OCR_COORDS_RELATIVAS := false

; Regiões [x, y, largura, altura] em fração da janela (0.0 a 1.0)
R_TOPO    := [0.25, 0.08, 0.50, 0.20]  ; "Raid - Fase X", RAID COMPLETED, botões, Próxima Fase
R_PROMPT  := [0.10, 0.45, 0.70, 0.20]  ; prompt "E Abrir" / "Comprar Chaves"
R_CENTRO  := [0.10, 0.12, 0.80, 0.76]  ; telas de compra, menu, cartas, Items Obtained
R_CARTA_E := [0.27, 0.33, 0.22, 0.38]  ; carta da esquerda
R_CARTA_D := [0.50, 0.33, 0.22, 0.38]  ; carta da direita
X_COMPRA  := [0.745, 0.205]            ; posição do X da janela "Comprar Robux e item"

; Cartas: a mais alta na lista ganha (sem acentos, minúsculo)
PRIORIDADE_CARTAS := [
    "sobrecarga",          ; habilidades de TODOS os campeões +50% dano
    "furia elemental",     ; golpes super efetivos 2x -> 4x
    "mata-gigantes",       ; +50% dano em chefes
    "conjuracao rapida",   ; magos (seus maiores DPS) com recarga 50% mais rápida
    "feridas graves",      ; inimigos sem cura
    "segundo folego",      ; daqui pra baixo é sobrevivência/suporte
    "triagem",
    "remendar",
    "segurar a linha",
]

; Baú: quando o prompt pede chave, anda de lado até achar o baú comum
TECLA_LADO      := "d"     ; lado onde fica o baú comum
PASSO_LADO_MS   := 150
MAX_PASSOS_LADO := 12
ESPERA_BAUS_S   := 8       ; espera máxima pelos baús antes de "Tentar de novo"
APOS_BAU_MS     := 1500    ; depois de abrir o baú comum, espera isso e já reinicia

; Fase do chefe: anda reto até o boss
ANDAR_CHEFE_MS := 2800     ; 2-3 s até o boss
; Tamanho do Roblox (ajustado ao abrir o macro e no F5)
ROBLOX_W := 800, ROBLOX_H := 600   ; área interna (sem barra de título)
; Roblox + painel ficam centralizados juntos; arrastar o painel leva o Roblox junto

; Rotas das fases 1-3 (gravadas com F3)
R_TITULO := [0.38, 0.00, 0.24, 0.07]  ; "Raid - Fase X"
R_DPS    := [0.00, 0.25, 0.16, 0.32]  ; "0 DPS" no canto esquerdo
PASTA_ROTAS := A_ScriptDir "\rotas"
DPS_INICIO_TIMEOUT_S := 8    ; espera a luta começar (DPS > 0)
DPS_FIM_TIMEOUT_S    := 90   ; espera máxima pela morte do grupo
; ============================================================

CoordMode "Mouse", "Screen"
ARQ_CONFIG := A_ScriptDir "\config.ini"
ativo := false, ativoDesde := 0
fimRaidEm := 0
andouChefe := false
passosLado := 0, ultimoBauEm := 0
rotasFeitas := Map()
gravando := false, gravInicio := 0, gravLinhas := [], gravFase := 0
sessao := Map("raids", 0, "baus", 0, "compras", 0, "carta", "", "fase", "", "tempoAcum", 0)

CarregarConfig()
AjustarRoblox()
AbrirPainel()

F1:: AlternarMacro()

F2:: MsgBox(TextoDiag(), "GodRealm — Debug OCR")

F5:: AjustarRoblox(true)

F12:: ExitApp

; ======================== LOOP ==============================
Ciclo() {
    global fimRaidEm, andouChefe, passosLado, ultimoBauEm
    if !WinExist(JANELA)
        return
    if !WinActive(JANELA) {          ; ex.: clicou no painel -> devolve o foco ao Roblox
        try WinActivate JANELA
        Sleep 120
    }

    centro := Ler(R_CENTRO)

    ; 1) Tela de compra do Roblox -> fecha (NUNCA clica em "Comprar")
    if EhTelaCompra(centro) {
        if !SairDaCompra()
            return Pausar("Não consegui fechar a tela de compra. FECHE MANUALMENTE.")
        sessao["compras"]++
        Aviso("Tela de compra fechada", , "warn")
        return
    }
    ; 1b) Menu do Roblox aberto (Sair / Regenerar / Continuar) -> Esc
    if EhMenuRoblox(centro) {
        Tecla("Esc")
        return
    }

    ; 1c) Confirmação "Tentar a Raid de novo?" -> botão verde
    if InStr(centro, "tentar a raid") || InStr(centro, "recomecara") {
        ClicarFrac(0.548, 0.575)
        return
    }

    ; 2) Escolha de carta
    if InStr(centro, "escolha uma carta") {
        EscolherCarta()
        return
    }

    ; 3) Items Obtained -> clicar para continuar
    if InStr(centro, "clique para continuar") || InStr(centro, "items obtained") {
        ClicarFrac(0.5, 0.65)
        return
    }

    topo := Ler(R_TOPO)

    ; 4) Próxima Fase
    if InStr(topo, "proxima fase") {
        ClicarFrac(0.50, 0.25)   ; botão verde "Próxima Fase"
        andouChefe := false
        return
    }

    ; 4b) Início das fases 1-3: toca a rota gravada
    n := FaseAtual()
    if n
        sessao["fase"] := "Fase " n
    else if InStr(topo, "chefe")
        sessao["fase"] := "Chefe"
    if n && !rotasFeitas.Has(n) {
        rotasFeitas[n] := true
        TocarRota(n)
        return
    }

    ; 5) Baús (antes de reiniciar a raid)
    prompt := Ler(R_PROMPT)
    if InStr(prompt, "comprar") || InStr(prompt, "precisa") || InStr(prompt, "chave") {
        ; Baú Grande sem chave: NÃO aperta E, anda de lado
        if passosLado = 0
            Log("Baú Grande sem chave — andando para o lado", "warn")
        if passosLado < MAX_PASSOS_LADO {
            Tecla(TECLA_LADO, PASSO_LADO_MS)
            passosLado++
        }
        return
    }
    if InStr(prompt, "abrir") {
        Tecla("e")
        sessao["baus"]++
        ultimoBauEm := A_TickCount
        Log("Baú aberto", "good")
        passosLado := 0
        return
    }

    ; 6) Fim da raid -> espera os baús e clica "Tentar de novo"
    if InStr(topo, "raid completed") || InStr(centro, "raid conclu") {
        if !fimRaidEm
            fimRaidEm := A_TickCount
        pronto := (ultimoBauEm && A_TickCount - ultimoBauEm >= APOS_BAU_MS)
               || (A_TickCount - fimRaidEm) / 1000 >= ESPERA_BAUS_S
        if pronto {
            if ClicarTexto(R_CENTRO, "Tentar") || ClicarTexto(R_TOPO, "Tentar") {
                fimRaidEm := 0, passosLado := 0, andouChefe := false, ultimoBauEm := 0
                rotasFeitas.Clear()
                sessao["raids"]++
                Aviso("Tentar de novo (raid #" sessao["raids"] ")", , "good")
            }
        }
        return
    }

    ; 7) Fase do chefe: anda reto uma vez
    if InStr(topo, "chefe") && !andouChefe {
        Tecla("w", ANDAR_CHEFE_MS)
        andouChefe := true
    }
}

; ===================== TELA DE COMPRA =======================
EhTelaCompra(t) => InStr(t, "comprar robux") || InStr(t, "r$") || InStr(t, "metodo de pagamento") || InStr(t, "robux e item")
EhMenuRoblox(t) => InStr(t, "regenerar") && InStr(t, "continuar")

SairDaCompra() {
    Loop 3 {
        ; Plano A: clicar no X da janela de compra
        ClicarFrac(X_COMPRA[1], X_COMPRA[2])
        Sleep 600
        t := Ler(R_CENTRO)
        if !EhTelaCompra(t) {
            if EhMenuRoblox(t)
                Tecla("Esc")
            return true
        }
        ; Plano B: Esc (abre o menu do Roblox -> Esc de novo)
        Tecla("Esc")
        Sleep 600
        t := Ler(R_CENTRO)
        if EhMenuRoblox(t) {
            Tecla("Esc")
            Sleep 400
            t := Ler(R_CENTRO)
        }
        if !EhTelaCompra(t)
            return true
    }
    return false
}

; ========================= CARTAS ===========================
EscolherCarta() {
    e := Ler(R_CARTA_E), d := Ler(R_CARTA_D)
    for nome in PRIORIDADE_CARTAS {
        if InStr(e, nome)
            return ClicarCarta(R_CARTA_E, nome)
        if InStr(d, nome)
            return ClicarCarta(R_CARTA_D, nome)
    }
    ; Carta desconhecida: prefere a que fala em causar dano
    if EhDano(e)
        return ClicarCarta(R_CARTA_E, "dano (desconhecida)")
    if EhDano(d)
        return ClicarCarta(R_CARTA_D, "dano (desconhecida)")
    return ClicarCarta(R_CARTA_E, "padrão (esquerda)")
}
EhDano(t) => (InStr(t, "dano") || InStr(t, "damage")) && !InStr(t, "recebe") && !InStr(t, "taken")

ClicarCarta(r, nome) {
    ClicarFrac(r[1] + r[3] / 2, r[2] + r[4] / 2)
    sessao["carta"] := StrTitle(nome)
    Aviso("Carta: " nome)
}

; ========================= ROTAS ============================
F3:: {
    if gravando
        return PararGravacao()
    f := FaseAtual()
    ib := InputBox("Gravar rota de qual fase? (1-3)`nComece no início da fase.", "Gravar rota", "w260 h130", f ? f : 1)
    if ib.Result = "OK"
        IniciarGravacao(Integer(ib.Value))
}

IniciarGravacao(n) {
    global gravando, gravInicio, gravLinhas, gravFase
    if n < 1 || n > 3
        return
    PararMacro()
    gravFase := n, gravLinhas := [], gravInicio := A_TickCount, gravando := true
    try WinActivate JANELA
    Aviso("GRAVANDO fase " n ": F4 = esperar inimigos, F3 = parar", 4000, "err")
}

PararGravacao() {
    global gravando
    if !gravando
        return
    gravando := false
    DirCreate PASTA_ROTAS
    arq := PASTA_ROTAS "\fase" gravFase ".txt"
    try FileDelete arq
    txt := ""
    for l in gravLinhas
        txt .= l "`n"
    FileAppend txt, arq, "UTF-8"
    Aviso("Rota da fase " gravFase " salva (" gravLinhas.Length " eventos)", 3000, "good")
}

#HotIf gravando
F4:: Marcar("esperar", "-")
~*w:: Marcar("down", "w")
~*w up:: Marcar("up", "w")
~*a:: Marcar("down", "a")
~*a up:: Marcar("up", "a")
~*s:: Marcar("down", "s")
~*s up:: Marcar("up", "s")
~*d:: Marcar("down", "d")
~*d up:: Marcar("up", "d")
#HotIf

Marcar(acao, k) {
    global gravLinhas, gravInicio
    static presas := Map()
    if acao = "down" {
        if presas.Has(k) && presas[k]
            return              ; ignora auto-repeat da tecla
        presas[k] := true
    } else if acao = "up"
        presas[k] := false
    if acao = "esperar"
        Aviso("Ponto de espera marcado")
    gravLinhas.Push((A_TickCount - gravInicio) "|" acao "|" k)
}

TocarRota(n) {
    global ativo
    arq := PASTA_ROTAS "\fase" n ".txt"
    if !FileExist(arq)
        return false
    Aviso("Rota da fase " n)
    presas := Map(), t0 := A_TickCount, pausa := 0
    for linha in StrSplit(FileRead(arq, "UTF-8"), "`n", "`r") {
        if linha = ""
            continue
        p := StrSplit(linha, "|")
        espera := Integer(p[1]) + pausa - (A_TickCount - t0)
        if espera > 0
            Sleep espera
        if !ativo
            break
        switch p[2] {
            case "down":
                Send "{" p[3] " down}"
                presas[p[3]] := true
            case "up":
                Send "{" p[3] " up}"
                presas[p[3]] := false
            case "esperar":
                ini := A_TickCount
                for k, v in presas
                    if v
                        Send "{" k " up}"
                EsperarInimigos()
                for k, v in presas
                    if v
                        Send "{" k " down}"
                pausa += A_TickCount - ini
        }
    }
    for k in ["w", "a", "s", "d"]
        Send "{" k " up}"
    return true
}

EsperarInimigos() {
    global ativo
    ini := A_TickCount   ; 1) espera a luta começar
    while ativo && DpsZero() && (A_TickCount - ini < DPS_INICIO_TIMEOUT_S * 1000)
        Sleep 300
    ini := A_TickCount, zeros := 0   ; 2) espera o grupo morrer (DPS = 0 estável)
    while ativo && (A_TickCount - ini < DPS_FIM_TIMEOUT_S * 1000) {
        zeros := DpsZero() ? zeros + 1 : 0
        if zeros >= 3
            break
        Sleep 400
    }
}

DpsZero() {
    t := Ler(R_DPS)
    if !InStr(t, "dps")
        return true
    return RegExMatch(t, "(^|[^\d.,k])[0o]\s*dps")
}

FaseAtual() {
    if RegExMatch(Ler(R_TITULO), "fase\s*([123])", &m)
        return Integer(m[1])
    return 0
}

; ==================== TAMANHO DO ROBLOX =====================
AjustarRoblox(avisar := false) {
    if !WinExist(JANELA) {
        if avisar
            Aviso("Roblox não encontrado")
        return false
    }
    if WinGetMinMax(JANELA) != 0
        WinRestore JANELA
    ; calcula a borda + barra de título pra deixar a ÁREA INTERNA em ROBLOX_W x ROBLOX_H
    WinGetPos , , &ow, &oh, JANELA
    WinGetClientPos , , &cw, &ch, JANELA
    WinMove , , ROBLOX_W + (ow - cw), ROBLOX_H + (oh - ch), JANELA
    Aviso("Roblox ajustado: " ROBLOX_W "x" ROBLOX_H)
    PosicionarPainel()
    return true
}

; ======================== HELPERS ===========================
RectTela(r) {
    WinGetClientPos &wx, &wy, &ww, &wh, JANELA
    return [wx + Round(r[1] * ww), wy + Round(r[2] * wh), Round(r[3] * ww), Round(r[4] * wh)]
}

Ler(r) {
    try {
        s := RectTela(r)
        return Normalizar(OCR.FromRect(s[1], s[2], s[3], s[4], {scale: OCR_ESCALA}).Text)
    }
    return ""
}

ClicarTexto(r, texto) {
    try {
        s := RectTela(r)
        res := OCR.FromRect(s[1], s[2], s[3], s[4], {scale: OCR_ESCALA})
        b := res.FindString(texto)
        ox := OCR_COORDS_RELATIVAS ? s[1] : 0
        oy := OCR_COORDS_RELATIVAS ? s[2] : 0
        Click ox + b.x + b.w // 2, oy + b.y + b.h // 2
        return true
    }
    return false
}

ClicarFrac(fx, fy) {
    WinGetClientPos &wx, &wy, &ww, &wh, JANELA
    Click wx + Round(fx * ww), wy + Round(fy * wh)
}

Tecla(k, segurar := 60) {
    Send "{" k " down}"
    Sleep segurar
    Send "{" k " up}"
}

Normalizar(s) {
    s := StrLower(s)
    for de, para in Map("á","a","à","a","â","a","ã","a","é","e","ê","e","í","i","ó","o","ô","o","õ","o","ú","u","ç","c")
        s := StrReplace(s, de, para)
    return s
}

Pausar(msg) {
    PararMacro()
    SoundBeep 1000, 300
    Aviso("PAUSADO: " msg, 6000, "err")
}

Aviso(msg, ms := 1500, cls := "") {
    ToolTip msg
    SetTimer () => ToolTip(), -ms
    UiLog(msg, cls)
}

Log(msg, cls := "") => UiLog(msg, cls)

; ===================== CONTROLE / SESSÃO ====================
AlternarMacro() => ativo ? PararMacro(true) : IniciarMacro()

IniciarMacro() {
    global ativo, ativoDesde
    if gravando
        return
    ativo := true, ativoDesde := A_TickCount
    try WinActivate JANELA
    SetTimer Ciclo, INTERVALO_MS
    Aviso("Macro ON", , "good")
    UiPush()
}

PararMacro(avisar := false) {
    global ativo, ativoDesde
    if ativo
        sessao["tempoAcum"] += A_TickCount - ativoDesde
    ativo := false
    SetTimer Ciclo, 0
    if avisar
        Aviso("Macro pausado", , "warn")
    UiPush()
}

PararTudo() {
    PararGravacao()
    PararMacro()
    for k in ["w", "a", "s", "d", "e"]
        Send "{" k " up}"
    Aviso("STOP: macro parado e teclas soltas", 2500, "err")
}

TempoSessao() => (sessao["tempoAcum"] + (ativo ? A_TickCount - ativoDesde : 0)) // 1000

ZerarSessao() {
    global ativoDesde
    for k in ["raids", "baus", "compras", "tempoAcum"]
        sessao[k] := 0
    sessao["carta"] := "", sessao["fase"] := ""
    ativoDesde := A_TickCount
    Log("Sessão zerada")
}

TextoDiag() => "TÍTULO:`n" Ler(R_TITULO) "`n`nTOPO:`n" Ler(R_TOPO) "`n`nPROMPT:`n" Ler(R_PROMPT)
    . "`n`nDPS:`n" Ler(R_DPS) "`n`nCENTRO:`n" Ler(R_CENTRO)
    . "`n`nCARTA E:`n" Ler(R_CARTA_E) "`n`nCARTA D:`n" Ler(R_CARTA_D)

; ========================= CONFIG.INI =======================
CarregarConfig() {
    global PRIORIDADE_CARTAS, TECLA_LADO, ANDAR_CHEFE_MS, ESPERA_BAUS_S, INTERVALO_MS
    if !FileExist(ARQ_CONFIG)
        return
    c := IniRead(ARQ_CONFIG, "geral", "cartas", "")
    if c != ""
        PRIORIDADE_CARTAS := StrSplit(c, "|")
    TECLA_LADO     := IniRead(ARQ_CONFIG, "geral", "lado", TECLA_LADO)
    ANDAR_CHEFE_MS := Integer(IniRead(ARQ_CONFIG, "geral", "andar", ANDAR_CHEFE_MS))
    ESPERA_BAUS_S  := Integer(IniRead(ARQ_CONFIG, "geral", "espera", ESPERA_BAUS_S))
    INTERVALO_MS   := Integer(IniRead(ARQ_CONFIG, "geral", "intervalo", INTERVALO_MS))
}

SalvarConfig(cartas, lado, andar, espera, intervalo) {
    global PRIORIDADE_CARTAS, TECLA_LADO, ANDAR_CHEFE_MS, ESPERA_BAUS_S, INTERVALO_MS
    PRIORIDADE_CARTAS := cartas = "" ? [] : StrSplit(cartas, "|")
    TECLA_LADO := (lado = "a") ? "a" : "d"
    ANDAR_CHEFE_MS := Integer(andar), ESPERA_BAUS_S := Integer(espera)
    INTERVALO_MS := Max(150, Integer(intervalo))
    IniWrite cartas, ARQ_CONFIG, "geral", "cartas"
    IniWrite TECLA_LADO, ARQ_CONFIG, "geral", "lado"
    IniWrite ANDAR_CHEFE_MS, ARQ_CONFIG, "geral", "andar"
    IniWrite ESPERA_BAUS_S, ARQ_CONFIG, "geral", "espera"
    IniWrite INTERVALO_MS, ARQ_CONFIG, "geral", "intervalo"
    if ativo
        SetTimer Ciclo, INTERVALO_MS
    Log("Configurações salvas", "good")
}
