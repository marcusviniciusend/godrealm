; ============================================================
;  core/Ajuda.ahk — aba "Ajuda" do painel
;  Checklist (com verificação automática do que dá pra verificar),
;  sintomas → soluções com correções de 1 clique, e o texto do
;  "Copiar info" para pedir ajuda no Discord/WhatsApp.
; ============================================================

class Ajuda {
    ; principais detectores que valem a pena ter padrão FindText
    static Essenciais := ["botao_proxima_fase", "dps_zero", "prompt_abrir", "tela_compra", "botao_tentar"]

    static Checklist() {
        r := []
        add := (ok, txt, dica := "", fix := "") => r.Push(Map("ok", ok, "txt", txt, "dica", dica, "fix", fix))

        add(Janela.Existe() ? (Janela.TamanhoCerto() ? 1 : 0) : 0, "Roblox aberto em 800x600"
            , Janela.Existe() ? Janela.Descricao() : "Abra o Roblox", "ajustar")
        if Janela.Existe()
            add(Sistema.RobloxComoAdmin() ? 0 : 1, "GodRealm consegue controlar o Roblox"
                , "Se o Roblox foi aberto como administrador, abra o GodRealm como administrador também")
        add(Visao.TemFindText ? 1 : 0, "FindText instalado (lib\FindText.ahk)", "Sem ele tudo usa OCR (mais lento)")

        faltam := []
        for nome in Modos.Ativo.Rotas()
            if !Gravador.Existe(nome)
                faltam.Push(nome)
        add(faltam.Length ? 0 : 1, "Rotas gravadas", faltam.Length ? "Faltam: " this._Juntar(faltam) : "")

        semPadrao := []
        for nome in this.Essenciais
            if Config.Detector(nome).Count && MapGet(Config.Detector(nome), "padrao", "") = ""
                semPadrao.Push(nome)
        add(semPadrao.Length ? 2 : 1, "Padrões FindText dos detectores principais"
            , semPadrao.Length ? "Recomendado capturar: " this._Juntar(semPadrao) : "")

        ; itens do jogo: não dá pra verificar daqui (manual = 3)
        add(3, "Auto Attack LIGADO no jogo", "Ligue toda vez que entrar no jogo (nova sessão)")
        add(3, "Gráficos em Baixa · números de dano e efeitos desligados", "Configurações do jogo → Efeitos")
        add(3, "Medidor de DPS LIGADO", "O macro usa o '0 DPS' para saber quando a luta acabou")
        add(3, "Corrida automática sempre igual", "Ligada ou desligada — igual a quando você gravou as rotas")
        return r
    }

    static Sintomas() => [
        Map("id", "nao_comeca", "titulo", "Não começa", "itens", [
            "Abra o Roblox antes do GodRealm (ou clique em ⤢ Ajustar depois).",
            "Tecla F1 não faz nada? Em notebooks pode precisar de Fn. Troque as teclas na aba Config ou use o botão Start.",
            "Roblox aberto como administrador: abra o GodRealm como administrador também."], "fixes", []),
        Map("id", "para_sozinho", "titulo", "Para sozinho", "itens", [
            "Ele pausa quando outro programa vira a janela ativa — para nunca apertar teclas fora do jogo.",
            "Não clique em outros programas enquanto ele roda; feche programas com pop-ups/notificações.",
            "Último recurso: desligar a pausa por perda de foco (ele passa a puxar o Roblox de volta)."],
            "fixes", [["nao_pausar_foco", "Não pausar sem foco"]]),
        Map("id", "cartas", "titulo", "Cartas não são escolhidas", "itens", [
            "Na tela de cartas, aba Diag: 'escolha_carta' precisa de ✓ e [carta_e]/[carta_d] devem mostrar os nomes.",
            "Se não detectar: capture um padrão do texto 'Escolha uma carta' em Visão → escolha_carta."], "fixes", []),
        Map("id", "proxima", "titulo", "Próxima Fase / Tentar de novo não são clicados", "itens", [
            "Capture os padrões em Visão: botao_proxima_fase e botao_tentar (o OCR lê mal esses botões).",
            "O Roblox precisa estar em 800x600 — os cliques usam posições da janela."],
            "fixes", [["ajustar", "Ajustar Roblox"]]),
        Map("id", "caminho", "titulo", "Anda para o lado errado", "itens", [
            "Corrida automática e câmera precisam estar iguais a quando você gravou a rota.",
            "Regrave a rota da fase que errou (aba Rotas → Apagar → Gravar).",
            "O spawn muda às vezes: grave a rota começando do spawn mais comum."], "fixes", []),
        Map("id", "luta", "titulo", "Segue antes dos inimigos morrerem", "itens", [
            "Auto Attack precisa estar LIGADO no jogo (toda sessão nova).",
            "Capture o padrão 'dps_zero' (o texto '0 DPS') — o OCR erra durante a luta.",
            "Ou dê alguns segundos extras depois de cada luta."],
            "fixes", [["luta3", "+3 s após cada luta"]]),
        Map("id", "bau", "titulo", "Baú não abre", "itens", [
            "Sem chave? Use 'Só o comum' (aba Config → Baús).",
            "Chefe ainda vivo quando ele vai até o baú: aumente o tempo de confirmação.",
            "Grave a rota 'bau' (do lugar da luta com o chefe até o baú).",
            "Mudou a tecla de interagir no jogo? Ajuste 'Tecla de abrir baú'."],
            "fixes", [["so_comum", "Só baú comum"], ["chefe2", "Chefe: +2 s de confirmação"]]),
        Map("id", "travou", "titulo", "Travou numa tela", "itens", [
            "Veja o print em logs\shots — ele mostra a tela onde travou.",
            "Na aba Visão, teste o detector daquela tela e capture um padrão se ele falhar.",
            "Use 'Copiar info' e mande junto com o print."], "fixes", [])
    ]

    static CorrecaoRapida(id) {
        switch id {
            case "ajustar":
                Janela.Ajustar(), Painel.Encaixar()
                Logger.Ok("Roblox ajustado: 800x600")
            case "luta3":
                Config.DefinirOpcao("espera_extra_luta_s", Config.Opcao("espera_extra_luta_s", 0) + 3), Config.SalvarUsuario()
                Logger.Ok("Segundos extras após cada luta: " Config.Opcao("espera_extra_luta_s"))
            case "so_comum":
                Config.DefinirOpcao("baus", "comum"), Config.SalvarUsuario()
                Logger.Ok("Baús: só o comum")
            case "chefe2":
                Config.DefinirOpcao("chefe_morto_s", Config.Opcao("chefe_morto_s", 3) + 2), Config.SalvarUsuario()
                Logger.Ok("Confirmação de chefe morto: " Config.Opcao("chefe_morto_s") " s")
            case "nao_pausar_foco":
                Config.DefinirGeral("pausar_sem_foco", 0)
                Logger.Aviso("Não vai mais pausar sem foco — ele vai puxar o Roblox de volta")
        }
    }

    ; texto para colar no Discord/WhatsApp quando pedir ajuda
    static Info() {
        rotas := ""
        for nome in Modos.Ativo.Rotas()
            rotas .= nome (Gravador.Existe(nome) ? " ✓  " : " ✗  ")
        com := [], sem := []
        for nome, d in Config.Modo["detectores"]
            (MapGet(d, "padrao", "") != "" ? com : sem).Push(nome)
        alt := Config.OpcoesAlteradas()
        g := Config.TodasGerais()
        t := "GodRealm " GodRealm.Versao " · " Sistema.Windows() (A_IsAdmin ? " · admin" : "") "`n"
        t .= "Modo: " Modos.Lista[Config.ModoId].Nome "`n"
        t .= "Roblox: " Janela.Descricao() (Janela.Existe() && Sistema.RobloxComoAdmin() ? " · COMO ADMIN" : "") "`n"
        t .= "Teclado: " Sistema.LayoutTeclado() " · teclas: start " Teclas.Nome("start") ", ponto " Teclas.Nome("ponto") "`n"
        t .= "FindText: " (Visao.TemFindText ? "ativo" : "não instalado") " · padrões: " com.Length "/" (com.Length + sem.Length)
            . (com.Length ? " (" this._Juntar(com) ")" : "") "`n"
        t .= "Rotas: " Trim(rotas) "`n"
        t .= "Opções alteradas: " (alt.Length ? this._Juntar(alt) : "nenhuma") "`n"
        t .= "Geral: pausar sem foco " (g["pausar_sem_foco"] ? "sim" : "não") ", contagem " g["contagem_s"] " s, limite " (g["limite_raids"] ? g["limite_raids"] : "∞") "`n"
        t .= "Sessão: " Sessao.raids " raid(s), " Sessao.baus " baú(s), " Sessao.compras " compra(s) barrada(s), " Sessao.travas " travamento(s)"
            . (Sessao.MediaRaid() ? ", ~" this._Tempo(Sessao.MediaRaid()) " por raid" : "") "`n"
        t .= "Última execução: " Sessao.UltimaExecucao() "`n"
        t .= "`nÚltimas linhas do log:`n" this._UltimasLinhas(15)
        return t
    }

    static ParaUi() => Map("checklist", this.Checklist(), "sintomas", this.Sintomas(), "ultima", Sessao.UltimaExecucao())

    static _UltimasLinhas(n) {
        arq := Logger.Pasta "\" FormatTime(, "yyyy-MM-dd") ".log"
        if !FileExist(arq)
            return "(sem log hoje)"
        linhas := StrSplit(Trim(FileRead(arq, "UTF-8"), "`n"), "`n")
        ini := Max(1, linhas.Length - n + 1), s := ""
        Loop linhas.Length - ini + 1
            s .= linhas[ini + A_Index - 1] "`n"
        return s
    }

    static _Juntar(lista, sep := ", ") {
        s := ""
        for x in lista
            s .= (s = "" ? "" : sep) x
        return s
    }

    static _Tempo(seg) => (seg // 60) "min " Mod(seg, 60) "s"
}
