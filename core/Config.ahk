; ============================================================
;  core/Config.ahk — configuração em duas camadas
;
;  modos/<id>/modo.json   -> padrão do modo (vai pro repositório,
;                            vale para todo mundo: regiões, detectores,
;                            padrões FindText, opções padrão)
;  config/usuario.json    -> escolhas pessoais (fica fora do repo):
;                            modo ativo e opções sobrescritas por modo
; ============================================================

class Config {
    static ArqUsuario := A_ScriptDir "\config\usuario.json"
    static Usuario := Map()
    static Modo := Map()
    static ModoId := ""

    static Carregar() {
        this.Usuario := this._Ler(this.ArqUsuario, Map("modo", "", "modos", Map()))
        if !this.Usuario.Has("modos")
            this.Usuario["modos"] := Map()
    }

    static CarregarModo(id) {
        arq := Modos.Pasta(id) "\modo.json"
        if !FileExist(arq)
            throw Error("modo.json não encontrado: " arq)
        this.Modo := this._Ler(arq, Map())
        this.ModoId := id
        for chave in ["regioes", "detectores", "opcoes"]
            if !this.Modo.Has(chave)
                this.Modo[chave] := Map()
        this.Usuario["modo"] := id
        if !this.Usuario["modos"].Has(id)
            this.Usuario["modos"][id] := Map()
    }

    ; ---------- opções (usuário sobrescreve o padrão do modo) ----------
    static Opcao(chave, padrao := "") {
        u := MapGet(this.Usuario["modos"], this.ModoId, Map())
        if u.Has(chave)
            return u[chave]
        return MapGet(this.Modo["opcoes"], chave, padrao)
    }

    static DefinirOpcao(chave, valor) {
        this.Usuario["modos"][this.ModoId][chave] := valor
    }

    static TodasOpcoes() {
        r := Map()
        for k, v in this.Modo["opcoes"]
            r[k] := v
        for k, v in MapGet(this.Usuario["modos"], this.ModoId, Map())
            r[k] := v
        return r
    }

    static RestaurarPadrao() {
        this.Usuario["modos"][this.ModoId] := Map()
        this.SalvarUsuario()
    }

    ; ---------- regiões e detectores (do modo) ----------
    static Regiao(nome) {
        r := MapGet(this.Modo["regioes"], nome, "")
        if !(r is Array) || r.Length != 4
            throw Error("Região não definida no modo.json: " nome)
        return r
    }

    static Detector(nome) => MapGet(this.Modo["detectores"], nome, Map())

    static DefinirPadrao(nomeDetector, texto) {
        d := this.Modo["detectores"]
        if !d.Has(nomeDetector)
            d[nomeDetector] := Map()
        d[nomeDetector]["padrao"] := texto
        this.SalvarModo()
    }

    ; ---------- gravação ----------
    static SalvarUsuario() => this._Gravar(this.ArqUsuario, this.Usuario)
    static SalvarModo()    => this._Gravar(Modos.Pasta(this.ModoId) "\modo.json", this.Modo)

    static _Ler(arq, padrao) {
        if !FileExist(arq)
            return padrao
        try return JSON.parse(FileRead(arq, "UTF-8"))
        catch as e {
            MsgBox "Erro lendo " arq ":`n" e.Message "`n`nUsando valores padrão.", "GodRealm", "Icon!"
            return padrao
        }
    }

    static _Gravar(arq, obj) {
        SplitPath arq, , &pasta
        DirCreate pasta
        tmp := arq ".tmp"
        try FileDelete tmp
        FileAppend JSON.stringify(obj, , "  "), tmp, "UTF-8"
        FileMove tmp, arq, 1          ; troca atômica: nunca deixa o arquivo pela metade
    }
}
