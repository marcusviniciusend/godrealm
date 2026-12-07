; ============================================================
;  modos/curse-city/Modo.ahk — Raid Curse City (4 fases)
;
;  Fases 1–3: mesmo mapa, rota gravada (fase1/fase2/fase3), escolha
;  de carta e "Próxima Fase" no fim de cada uma.
;  Fase 4 (Chefe): anda reto até o boss, abre os baús e reinicia.
;  Regiões, detectores e opções ficam em modo.json.
; ============================================================

class ModoCurseCity extends ModoBase {
    static Id := "curse-city"
    static Nome := "Curse City (Raid)"

    ; "bau" = do lugar da luta com o chefe até os baús (grave com o chefe morto)
    Rotas() => ["fase1", "fase2", "fase3", "bau"]

    AoIniciar() {
        this.fimRaidEm := 0, this.ultimoBauEm := 0, this.passosLado := 0
        this.andouChefe := false, this.rotasFeitas := Map()
        this.passosFrente := 0, this.cartaEm := 0
        this.semChefeDesde := 0, this.viuChefe := false, this.bauFeito := false
        this.bausRaid := 0
    }

    ; ordem = prioridade (a primeira tela detectada é a que age)
    Telas() => [
        this.Tela("Tela de compra",      () => Visao.Tem("tela_compra"),     () => this.SairDaCompra(), 15),
        this.Tela("Menu do Roblox",      () => Visao.Tem("menu_roblox"),     () => Entrada.Tecla("Esc")),
        this.Tela("Confirmar reinício",  () => Visao.Tem("confirmar_tentar"), () => Visao.Clicar("botao_confirmar_tentar")),
        this.Tela("Escolha de carta",    () => Visao.Tem("escolha_carta"),   () => this.EscolherCarta()),
        this.Tela("Itens obtidos",       () => Visao.Tem("itens_obtidos"),   () => Visao.Clicar("itens_obtidos")),
        this.Tela("Próxima fase",        () => Visao.Tem("botao_proxima_fase"), () => this.ProximaFase()),
        this.Tela("Após a carta",        () => this.FaltaProximaFase(),      () => this.ProximaFase()),
        this.Tela("Início de fase",      () => this.FaseSemRota(),           () => this.TocarRotaDaFase(), 300),
        this.Tela("Baú sem chave",       () => this.bausRaid = 0 && this.passosLado < 3 * Config.Opcao("max_passos_lado", 12) && (Visao.Tem("prompt_comprar_chave") || this.PularBauGrande()), () => this.PassoLado()),
        this.Tela("Abrir baú",           () => A_TickCount - this.ultimoBauEm > 2000 && Visao.Tem("prompt_abrir"), () => this.AbrirBau()),
        this.Tela("Segundo baú",         () => this.ProcurarSegundoBau(),    () => this.PassoLado()),
        this.Tela("Ir até os baús",      () => this.DeveProcurarBau(),       () => this.IrAteBaus(), 30),
        this.Tela("Fim da raid",         () => Visao.Tem("raid_completa") || Visao.Tem("painel_concluida"), () => this.FimDaRaid()),
        this.Tela("Chefe",               () => !this.andouChefe && Visao.Tem("titulo_chefe") && Visao.Tem("chefe_vivo"), () => this.AndarAteChefe()),
    ]

    ; ----------------------------------------------------------
    SairDaCompra() {
        ; nunca clica em "Comprar": só no X; plano B é Esc (+ Esc do menu)
        Loop 3 {
            Visao.Clicar("botao_fechar_compra")
            Sleep 600
            Visao.NovoQuadro()
            if !Visao.Tem("tela_compra")
                break
            Entrada.Tecla("Esc")
            Sleep 600
            Visao.NovoQuadro()
            if Visao.Tem("menu_roblox") {
                Entrada.Tecla("Esc")
                Sleep 400
                Visao.NovoQuadro()
            }
            if !Visao.Tem("tela_compra")
                break
        }
        if Visao.Tem("tela_compra") {
            Logger.SalvarPrint("compra nao fechou")
            return GodRealm.PausarPorProblema("não consegui fechar a tela de compra — FECHE MANUALMENTE", "bau")
        }
        Sessao.compras++
        Logger.Aviso("Tela de compra fechada")
    }

    EscolherCarta() {
        e := Visao.Ler("carta_e"), d := Visao.Ler("carta_d")
        for nome in ComoLista(Config.Opcao("cartas", []))
            for lado in [["e", e], ["d", d]]
                if InStr(lado[2], Normalizar(nome))
                    return this._ClicarCarta(lado[1], nome)
        ehDano := (t) => (InStr(t, "dano") || InStr(t, "damage")) && !InStr(t, "recebe") && !InStr(t, "taken")
        if ehDano(e)
            return this._ClicarCarta("e", "dano (fora da lista)")
        if ehDano(d)
            return this._ClicarCarta("d", "dano (fora da lista)")
        this._ClicarCarta("e", "esquerda (padrão)")
    }

    _ClicarCarta(lado, nome) {
        r := Config.Regiao("carta_" lado)
        Entrada.ClicarFrac(r[1] + r[3] / 2, r[2] + r[4] / 2)
        Sessao.carta := StrTitle(nome)
        Logger.Info("Carta: " StrTitle(nome))
        ; escolha de carta = fim da fase atual: a rota dela não deve tocar de novo
        if (n := this.FaseAtual())
            this.rotasFeitas[n] := true
        this.cartaEm := A_TickCount
        ; espera a tela de cartas sumir (evita clicar várias vezes)
        Loop 10 {
            Sleep 200
            Visao.NovoQuadro()
            if !Visao.Tem("escolha_carta")
                break
        }
    }

    ; depois da carta vem "Próxima Fase"; se o detector não achar o botão
    ; em 1,5 s, clica na posição fixa dele
    FaltaProximaFase() => this.cartaEm && A_TickCount - this.cartaEm > 1500

    ProximaFase() {
        Visao.Clicar("botao_proxima_fase")
        this.andouChefe := false, this.cartaEm := 0
        Sleep 800
    }

    ; ---------------- rotas das fases 1–3 ----------------
    FaseAtual() {
        ; o OCR às vezes come a palavra "Fase": aceita "raid - fase 3" e "raid - 3".
        ; se não reconhecer, tenta de novo em outra escala (cache por ciclo)
        if this.HasOwnProp("_faseCiclo") && this._faseCiclo[1] = Visao._cache
            return this._faseCiclo[2]
        n := 0
        for txt in [Visao.Ler("titulo"), "", ""] {
            if A_Index = 2
                txt := Visao.LerComEscala("titulo", 2)
            else if A_Index = 3
                txt := Visao.LerComEscala("titulo", 4)
            if RegExMatch(txt, "(?:raid|fase)\W*(?:f\w*\s*)?([123])\b", &m) {
                n := Integer(m[1])
                break
            }
            if InStr(txt, "chefe")
                break
        }
        this._faseCiclo := [Visao._cache, n]
        return n
    }

    FaseSemRota() {
        n := this.FaseAtual()
        if n
            Sessao.fase := "Fase " n
        else if Visao.Tem("titulo_chefe")
            Sessao.fase := "Chefe"
        return n && !this.rotasFeitas.Has(n)
    }

    TocarRotaDaFase() {
        n := this.FaseAtual()
        this.rotasFeitas[n] := true
        Gravador.Tocar("fase" n, () => this.EsperarLuta())
    }

    EsperarLuta() {
        ini := A_TickCount   ; 1) luta começar (DPS > 0)
        while GodRealm.ChecarFoco() && this.DpsZero() && A_TickCount - ini < Config.Opcao("dps_inicio_timeout_s", 8) * 1000
            Sleep 300
        ini := A_TickCount, zeros := 0   ; 2) grupo morrer (DPS = 0 estável)
        while GodRealm.ChecarFoco() && A_TickCount - ini < Config.Opcao("dps_fim_timeout_s", 90) * 1000 {
            zeros := this.DpsZero() ? zeros + 1 : 0
            if zeros >= 3
                break
            Sleep 400
        }
        ; segundos extras depois da luta (se ele sair andando antes de todos morrerem)
        if (extra := Config.Opcao("espera_extra_luta_s", 0)) > 0 && GodRealm.Ativo
            Sleep extra * 1000
    }

    DpsZero() {
        Visao.NovoQuadro()
        if MapGet(Config.Detector("dps_zero"), "padrao", "") != "" && Visao.TemFindText
            return Visao.Tem("dps_zero")
        t := Visao.Ler("dps")
        return !InStr(t, "dps") || RegExMatch(t, "(^|[^\d.,k])[0o]\s*dps")
    }

    ; ---------------- baús e fim ----------------
    ; Baú Grande sem chave na frente: o baú comum está ao lado, mas o lado
    ; muda com o spawn. Tenta primeiro o lado preferido; se não achar,
    ; volta e tenta o outro (o dobro de passos, pra passar do ponto inicial).
    PassoLado() {
        max := Config.Opcao("max_passos_lado", 12)
        pref := Config.Opcao("tecla_lado", "d"), outro := pref = "d" ? "a" : "d"
        if this.passosLado = 0
            Logger.Aviso("Baú Grande sem chave — procurando o baú comum ao lado")
        if this.passosLado = max
            Logger.Info("Baú comum não está à " (pref = "d" ? "direita" : "esquerda") " — tentando o outro lado")
        Entrada.Tecla(this.passosLado < max ? pref : outro, Config.Opcao("passo_lado_ms", 150))
        this.passosLado++
        Sleep 120
        if this.passosLado >= 3 * max
            Logger.Aviso("Não achei o baú comum dos dois lados")
    }

    ; Chefe morto = barra de vida sumiu e continua sumida por alguns
    ; segundos (uma leitura falha do OCR não conta como morte).
    ChefeMorto() {
        if Visao.Tem("chefe_vivo") {
            this.viuChefe := true, this.semChefeDesde := 0
            return false
        }
        if !this.semChefeDesde
            this.semChefeDesde := A_TickCount
        return (A_TickCount - this.semChefeDesde) / 1000 >= Config.Opcao("chefe_morto_s", 3)
    }

    DeveProcurarBau() {
        ; já abriu um baú: missão cumprida, não sai andando
        if this.ultimoBauEm
            return false
        ; depois da rota 'bau' (ou sem ela) ainda pode dar passos curtos, até o limite
        if this.bauFeito && this.passosFrente >= Config.Opcao("max_passos_frente", 15)
            return false
        if !Visao.Tem("titulo_chefe") || Visao.Tem("prompt_abrir") || Visao.Tem("prompt_comprar_chave")
            return false
        return this.ChefeMorto()
    }

    ; 1º: rota gravada "bau" (exata). Sem ela: passos curtos para frente.
    IrAteBaus() {
        if !this.bauFeito {
            this.bauFeito := true
            if Gravador.Existe("bau") {
                Logger.Info("Chefe derrotado — rota até os baús")
                Gravador.Tocar("bau", () => 0)
                return
            }
            Logger.Info("Chefe derrotado — sem rota 'bau', andando para frente (grave a rota 'bau' para mais precisão)")
        }
        if this.passosFrente >= Config.Opcao("max_passos_frente", 15)
            return
        Entrada.Tecla(Config.Opcao("tecla_frente", "w"), Config.Opcao("passo_frente_ms", 250))
        this.passosFrente++
        Sleep 250                   ; dá tempo do prompt aparecer antes do próximo passo
        if this.passosFrente >= Config.Opcao("max_passos_frente", 15)
            Logger.Aviso("Não encontrei os baús — grave a rota 'bau' na aba Rotas")
    }

    ; opção "só o baú comum": trata o prompt do Baú Grande como se pedisse chave
    PularBauGrande() => Config.Opcao("baus", "comum") = "comum" && Visao.Tem("prompt_abrir") && InStr(Visao.Ler("prompt"), "grande")

    ; opção "os dois": depois do primeiro, procura o outro dos lados
    ProcurarSegundoBau() => Config.Opcao("baus", "comum") = "ambos" && this.bausRaid = 1
        && this.passosLado < 3 * Config.Opcao("max_passos_lado", 12) && A_TickCount - this.ultimoBauEm > 1500
        && !Visao.Tem("prompt_abrir")

    AbrirBau() {
        grande := InStr(Visao.Ler("prompt"), "grande")
        Entrada.Tecla(Config.Opcao("tecla_bau", "e"))
        this.passosLado := 0, this.ultimoBauEm := A_TickCount, this.bausRaid++
        Sessao.baus++
        Logger.Ok(grande ? "Baú Grande aberto" : "Baú aberto")
        Sleep 300
    }

    FimDaRaid() {
        if !this.fimRaidEm
            this.fimRaidEm := A_TickCount
        precisa := Config.Opcao("baus", "comum") = "ambos" && this.passosLado < 3 * Config.Opcao("max_passos_lado", 12) ? 2 : 1
        aposBau := this.bausRaid >= precisa && A_TickCount - this.ultimoBauEm >= Config.Opcao("apos_bau_ms", 1500)
        limite := (A_TickCount - this.fimRaidEm) / 1000 >= Config.Opcao("espera_baus_s", 8)
        if !(aposBau || limite)
            return
        if Visao.Tem("painel_concluida") ? Visao.Clicar("botao_tentar_painel") : Visao.Clicar("botao_tentar") {
            this.AoIniciar()
            GodRealm.AoCompletarRaid()
            Logger.Ok("Tentar de novo (raid #" Sessao.raids ")")
            Sleep 800
        }
    }

    ; só anda se o chefe ainda estiver vivo (barra de vida no topo);
    ; com o chefe morto os baús já estão perto e andar afastaria deles
    AndarAteChefe() {
        Janela.Ativar()
        Entrada.Apertar("w")
        Sleep Config.Opcao("andar_chefe_ms", 2800)
        Entrada.Soltar("w")
        this.andouChefe := true
        Logger.Info("Andou até o chefe")
    }

    Recuperar(tela) {
        ; preso no fim da raid: força o clique em "Tentar de novo"
        if tela.nome = "Fim da raid"
            return Visao.Clicar("botao_tentar")
        ; preso pedindo chave: desiste dos baús e reinicia
        if tela.nome = "Baú sem chave"
            return this.passosLado := 999
        Entrada.Tecla("Esc")
    }
}
