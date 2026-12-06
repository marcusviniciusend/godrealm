; ============================================================
;  core/Log.ahk — log no painel, em arquivo e prints de erro
;  logs/AAAA-MM-DD.log  e  logs/shots/HHMMSS_motivo.png
; ============================================================

class Logger {
    static Pasta := A_ScriptDir "\logs"

    static Info(msg)  => this._Escrever(msg, "")
    static Ok(msg)    => this._Escrever(msg, "good")
    static Aviso(msg) => this._Escrever(msg, "warn")

    ; erro: também salva um print da janela do Roblox
    static Erro(msg, comPrint := true) {
        if comPrint
            msg .= this.SalvarPrint(msg)
        this._Escrever(msg, "err")
    }

    ; tooltip curto perto do mouse (além do log)
    static Toast(msg, ms := 1500) {
        ToolTip msg
        SetTimer () => ToolTip(), -ms
    }

    static SalvarPrint(motivo) {
        if !Visao.TemFindText || !Janela.Existe()
            return ""
        try {
            DirCreate this.Pasta "\shots"
            r := Janela.RetanguloTela()
            nome := FormatTime(, "yyyyMMdd_HHmmss") "_" RegExReplace(SubStr(Normalizar(motivo), 1, 30), "[^a-z0-9]+", "-") ".png"
            FindText().SavePic(this.Pasta "\shots\" nome, r.x, r.y, r.x + r.w - 1, r.y + r.h - 1)
            return " [print: logs\shots\" nome "]"
        }
        return ""
    }

    static _Escrever(msg, cls) {
        try {
            DirCreate this.Pasta
            FileAppend Format("{} [{}] {}`n", FormatTime(, "HH:mm:ss"), cls = "" ? "info" : cls, msg)
                , this.Pasta "\" FormatTime(, "yyyy-MM-dd") ".log", "UTF-8"
        }
        Painel.Log(msg, cls)
    }
}
