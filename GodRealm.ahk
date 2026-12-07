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
#Include core\Sistema.ahk
#Include core\Teclas.ahk
#Include core\Ajuda.ahk
#Include core\Gravador.ahk
#Include core\Motor.ahk
#Include ui\Painel.ahk
#Include modos\_modos.ahk

GodRealm.Iniciar()
; as teclas (F1, F2…) são registradas em core\Teclas.ahk e podem ser trocadas no painel
