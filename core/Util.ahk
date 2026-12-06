; ============================================================
;  core/Util.ahk — funções pequenas usadas em todo o projeto
; ============================================================

; minúsculo e sem acentos (OCR às vezes perde acentos)
Normalizar(s) {
    s := StrLower(s)
    static mapa := Map("á","a","à","a","â","a","ã","a","ä","a","é","e","ê","e","è","e","í","i","ì","i"
        , "ó","o","ô","o","õ","o","ò","o","ú","u","ù","u","ü","u","ç","c")
    for de, para in mapa
        s := StrReplace(s, de, para)
    return s
}

; primeira palavra da lista contida no texto, ou ""
ContemAlguma(texto, lista) {
    for palavra in lista
        if palavra != "" && InStr(texto, Normalizar(palavra))
            return palavra
    return ""
}

; Map/Array -> lista AHK; aceita também string "a|b"
ComoLista(v) {
    if v is Array
        return v
    if v = ""
        return []
    return StrSplit(v, "|")
}

MapGet(m, chave, padrao := "") => (m is Map && m.Has(chave)) ? m[chave] : padrao

Agora() => FormatTime(, "HH:mm:ss")

; JSON mínimo e seguro para mandar estado ao painel
JsonUi(v) {
    if v is Map {
        s := ""
        for k, x in v
            s .= (s = "" ? "" : ",") JsonUi(String(k)) ":" JsonUi(x)
        return "{" s "}"
    }
    if v is Array {
        s := ""
        for x in v
            s .= (s = "" ? "" : ",") JsonUi(x)
        return "[" s "]"
    }
    if v is Integer || v is Float
        return String(v)
    s := StrReplace(StrReplace(String(v), "\", "\\"), '"', '\"')
    s := StrReplace(StrReplace(StrReplace(s, "`n", "\n"), "`r", ""), "`t", "\t")
    return '"' s '"'
}
