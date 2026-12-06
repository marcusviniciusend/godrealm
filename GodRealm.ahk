#Requires AutoHotkey v2.0 64-bit
#SingleInstance Force
; ============================================================
;  GodRealm — automação de raids no Roblox · by margod
;  https://github.com/marcusviniciusend/godrealm
;
;  F1 start/pause · F2 diagnóstico · F3 gravar/parar rota
;  F4 (gravando) ponto de luta · F5 ajustar Roblox · F12 sair
;
;  Estrutura:
;    core/    motor, configuração, log, sessão, gravador de rotas
;    vision/  FindText + OCR atrás de detectores com nome
;    input/   teclado e mouse
;    modos/   um modo por pasta (Modo.ahk + modo.json + rotas/)
;    ui/      painel (WebView2)
; ============================================================
SetWorkingDir A_ScriptDir
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
SendMode "Input"

#Include lib\JSON.ahk
#Include lib\OCR.ahk
#Include *i lib\FindText.ahk     ; opcional (baixe do fórum do AHK) — sem ele usa só OCR

#Include core\Util.ahk
#Include core\Log.ahk
#Include core\Config.ahk
#Include core\Janela.ahk
#Include input\Entrada.ahk
#Include vision\Visao.ahk
#Include core\Sessao.ahk
#Include core\Gravador.ahk
#Include core\Motor.ahk
#Include ui\Painel.ahk
#Include modos\_modos.ahk

GodRealm.Iniciar()

F1:: GodRealm.Alternar()
F2:: MsgBox(Visao.Diagnostico(), "GodRealm — diagnóstico")
F3:: {
    if Gravador.Gravando
        return Gravador.Parar()
    rotas := Modos.Ativo.Rotas()
    if !rotas.Length
        return Logger.Aviso("Este modo não usa rotas")
    lista := ""
    for r in rotas
        lista .= (lista = "" ? "" : ", ") r
    ib := InputBox("Qual rota gravar? (" lista ")`nComece no início do trecho.", "Gravar rota", "w300 h130", rotas[1])
    if ib.Result = "OK" && ib.Value != ""
        Gravador.Iniciar(Trim(ib.Value))
}
F5:: (Janela.Ajustar(), Painel.Encaixar(), Logger.Info("Roblox ajustado: 800x600"))
F12:: ExitApp
