; ============================================================
;  vision/Visao.ahk — "o que está na tela?"
;
;  O resto do código só faz perguntas por NOME de detector:
;     Visao.Tem("tela_compra")      -> true/false
;     Visao.Achar("botao_tentar")   -> {x, y, metodo} ou 0
;     Visao.Clicar("botao_tentar")  -> true/false
;
;  Cada detector fica no modo.json:
;     "botao_tentar": {
;        "regiao":  "topo",                  // nome de uma região
;        "padrao":  "|<Tentar>*140$...",     // FindText (preferido)
;        "err":     [0.10, 0.10],            // tolerância do FindText
;        "ocr":     ["tentar de novo"],      // plano B: palavras via OCR
;        "clique":  [0.48, 0.21]             // plano C: posição fixa
;     }
;  FindText é rápido e exato; o OCR cobre o que ainda não tem padrão.
; ============================================================

class Visao {
    static TemFindText := false
    static _FT := 0
    static _cache := Map()
    static Escala := 2

    static Iniciar() {
        try {
            this._FT := %"FindText"%       ; existe só se lib\FindText.ahk foi incluído
            this.TemFindText := true
        }
    }

    ; chamado no início de cada ciclo: descarta leituras antigas
    static NovoQuadro() => this._cache := Map()

    ; ------------------------- OCR -------------------------
    static Ler(nomeRegiao) {
        res := this._OcrRegiao(nomeRegiao)
        return res ? Normalizar(res.Text) : ""
    }

    ; lê a região com outra escala (sem cache) — útil como segunda tentativa
    static LerComEscala(nomeRegiao, esc) {
        try {
            r := Janela.RegiaoTela(Config.Regiao(nomeRegiao))
            return Normalizar(OCR.FromRect(r.x, r.y, r.w, r.h, {scale: esc}).Text)
        }
        return ""
    }

    static _OcrRegiao(nomeRegiao) {
        if this._cache.Has(nomeRegiao)
            return this._cache[nomeRegiao]
        res := 0
        if Janela.Existe() {
            try {
                r := Janela.RegiaoTela(Config.Regiao(nomeRegiao))
                esc := MapGet(MapGet(Config.Modo, "escalas", Map()), nomeRegiao, this.Escala)
                res := OCR.FromRect(r.x, r.y, r.w, r.h, {scale: esc})
            }
        }
        this._cache[nomeRegiao] := res
        return res
    }

    ; ----------------------- detectores ----------------------
    static Tem(nome) => this.Achar(nome) ? true : false

    static Achar(nome) {
        chave := "@" nome
        if this._cache.Has(chave)
            return this._cache[chave]
        d := Config.Detector(nome)
        achado := 0
        if d.Count {
            regiao := MapGet(d, "regiao", "")
            padrao := MapGet(d, "padrao", "")
            if padrao != "" && this.TemFindText && regiao != ""
                achado := this._FindText(regiao, padrao, MapGet(d, "err", [0.1, 0.1]))
            if !achado && regiao != "" && (palavras := MapGet(d, "ocr", [])).Length
                achado := this._AcharOcr(regiao, palavras)
        }
        this._cache[chave] := achado
        return achado
    }

    static Clicar(nome) {
        if (p := this.Achar(nome))
            return Entrada.Clicar(p.x, p.y)
        c := MapGet(Config.Detector(nome), "clique", "")
        if c is Array && c.Length = 2
            return Entrada.ClicarFrac(c[1], c[2])
        return false
    }

    static _FindText(nomeRegiao, padrao, err) {
        try {
            r := Janela.RegiaoTela(Config.Regiao(nomeRegiao))
            X := "", Y := ""
            ok := this._FT.Call(&X, &Y, r.x, r.y, r.x + r.w - 1, r.y + r.h - 1, err[1], err[2], padrao)
            if ok
                return {x: ok[1].x, y: ok[1].y, metodo: "findtext"}
        }
        return 0
    }

    static _AcharOcr(nomeRegiao, palavras) {
        res := this._OcrRegiao(nomeRegiao)
        if !res
            return 0
        for palavra in palavras {
            p := Normalizar(palavra)
            for linha in res.Lines
                if InStr(Normalizar(linha.Text), p)
                    return {x: linha.x + linha.w // 2, y: linha.y + linha.h // 2, metodo: "ocr"}
        }
        return 0
    }

    ; texto de diagnóstico: todas as regiões + todos os detectores
    static Diagnostico() {
        this.NovoQuadro()
        s := "FindText: " (this.TemFindText ? "ativo" : "não encontrado (lib\FindText.ahk)") "`n"
        s .= "Roblox: " Janela.Descricao() "`n`n── DETECTORES ──`n"
        for nome in Config.Modo["detectores"] {
            a := this.Achar(nome)
            s .= Format("{:-18} {}`n", nome, a ? "✓ " a.metodo " (" a.x "," a.y ")" : "·")
        }
        s .= "`n── TEXTO POR REGIÃO (OCR) ──`n"
        for nome in Config.Modo["regioes"]
            s .= "[" nome "] " StrReplace(this.Ler(nome), "`n", " ⏎ ") "`n"
        return s
    }
}
