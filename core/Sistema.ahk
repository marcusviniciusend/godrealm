; ============================================================
;  core/Sistema.ahk — informações do Windows usadas no checklist
; ============================================================

class Sistema {
    ; O Roblox rodando como administrador e o GodRealm não: o Windows
    ; bloqueia as teclas e cliques enviados ao jogo.
    static RobloxComoAdmin() {
        if A_IsAdmin
            return false
        try pid := WinGetPID(Janela.Alvo)
        catch
            return false
        h := DllCall("OpenProcess", "uint", 0x1000, "int", 0, "uint", pid, "ptr")   ; QUERY_LIMITED_INFORMATION
        if !h
            return true                         ; sem acesso: quase sempre é processo elevado
        elevado := false
        if DllCall("advapi32\OpenProcessToken", "ptr", h, "uint", 0x0008, "ptr*", &tok := 0) {
            buf := Buffer(4, 0)
            if DllCall("advapi32\GetTokenInformation", "ptr", tok, "int", 20, "ptr", buf, "uint", 4, "uint*", &n := 0)
                elevado := NumGet(buf, "uint") != 0
            DllCall("CloseHandle", "ptr", tok)
        }
        DllCall("CloseHandle", "ptr", h)
        return elevado
    }

    static LayoutTeclado() {
        hkl := DllCall("GetKeyboardLayout", "uint", 0, "ptr")
        lang := hkl & 0xFFFF
        nomes := Map(0x0416, "Português (Brasil)", 0x0816, "Português (Portugal)", 0x0409, "English (US)", 0x0809, "English (UK)", 0x0C0A, "Español")
        return nomes.Has(lang) ? nomes[lang] : Format("0x{:04X}", lang)
    }

    static Windows() => "Windows " A_OSVersion (A_Is64bitOS ? " 64-bit" : "")
}
