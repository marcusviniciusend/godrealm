# GodRealm

Automação de raids no Roblox em AutoHotkey v2, feita por **margod**. O primeiro modo é a raid **Curse City**.

O GodRealm detecta em que tela do jogo você está (fase, escolha de carta, baú, fim da raid…) e age de acordo: repete as rotas gravadas, escolhe as cartas pela sua prioridade, abre os baús e reinicia a raid. A **trava de compra** está sempre ativa: o macro nunca clica em "Comprar". Se uma tela de compra abrir, ele fecha e registra no log.

## Instalação

1. Instale o [AutoHotkey v2](https://www.autohotkey.com/) (64 bits): `winget install AutoHotkey.AutoHotkey`.
2. Clone o repositório:
   ```
   git clone https://github.com/marcusviniciusend/godrealm C:\dev\godrealm
   ```
3. **Recomendado:** baixe o [FindText](https://www.autohotkey.com/boards/viewtopic.php?f=83&t=116471) (botão *Download* do primeiro post) e salve como `lib\FindText.ahk`. Sem ele, tudo funciona só com OCR.
4. Abra o Roblox e rode o **`GodRealm.ahk`**.

## Teclas

| Tecla | Ação |
|---|---|
| F1 | Start/Pause |
| F2 | Diagnóstico (o que ele está vendo) |
| F3 | Gravar/parar uma rota |
| F4 | Durante a gravação: marca um ponto de luta |
| F5 | Ajustar o Roblox (800x600) |
| F12 | Sair |

Todas as teclas podem ser trocadas em **Opções → Teclas**. Isso é útil em notebooks onde as teclas F precisam de Fn.

## Painel

- **Main:** sessão (raids, raids/hora, baús, compras barradas, travamentos), tela atual e log.
- **Rotas:** grava ou apaga as rotas do modo.
- **Opções:** opções do modo, como a prioridade de cartas e os tempos. Ficam salvas em `config\usuario.json`.
- **Visão:** captura padrões do FindText e testa cada detector.
- **Diag:** o que cada detector e cada região estão lendo.
- **Ajuda:** checklist da primeira execução (com verificação automática), sintomas → soluções com correções de 1 clique, a última execução e o botão **Copiar info**, que gera um texto pronto pra pedir ajuda.

**Segurança:** se outro programa virar a janela ativa, o macro pausa, pra nunca apertar teclas fora do jogo. O Start pelo painel tem contagem regressiva. Dá pra limitar o número de raids.

## Estrutura

```
GodRealm.ahk        ponto de entrada + teclas
core/               Motor (estados), Config, Logger, Sessao, Gravador, Janela
vision/Visao.ahk    detectores por nome: FindText → OCR → clique fixo
input/Entrada.ahk   teclado e mouse (foco, tempos, soltar tudo)
modos/<id>/         Modo.ahk (telas e ações) + modo.json (regiões, detectores, opções) + rotas/
ui/                 painel (WebView2): Painel.ahk + index.html
lib/                bibliotecas de terceiros (MIT): OCR, JSON, WebView2
logs/               log diário + prints automáticos quando algo dá errado
```

### Como funciona

A cada ciclo, o **Motor** percorre as *telas* do modo ativo em ordem de prioridade. Cada tela tem um `detectar` e um `agir`, e a primeira que for detectada executa a sua ação. Se o macro ficar preso na mesma tela por mais que `trava_seg`, o Motor chama `Recuperar()` do modo, salva um print em `logs\shots` e, depois de 3 travamentos seguidos, pausa.

A **Visão** responde perguntas por nome, como `Visao.Tem("tela_compra")`. Cada detector, definido no `modo.json`, tenta nesta ordem:
1. um **padrão FindText** (rápido e exato);
2. **palavras via OCR** numa região;
3. uma **posição fixa** pra clicar, quando é um botão.

Assim, dá pra começar só com OCR e ir trocando por padrões FindText, um detector por vez, pela aba Visão.

### Criando um modo novo

1. Copie `modos\curse-city` para `modos\<novo-id>`.
2. No `Modo.ahk`, renomeie a classe e troque `Id`/`Nome`. Depois ajuste `Telas()` e as ações.
3. No `modo.json`, ajuste as regiões (frações da janela de 800x600), os detectores, as opções e o `opcoes_ui` (o painel monta os campos sozinho).
4. Em `modos\_modos.ahk`, adicione `#Include <novo-id>\Modo.ahk` e `Modos.Registrar(SuaClasse)`.

## Licenças

- [Descolada/OCR](https://github.com/Descolada/OCR) e [thqby/ahk2_lib](https://github.com/thqby/ahk2_lib) (JSON, WebView2, ComVar, Promise): MIT, incluídos em `lib/`.
- O FindText (FeiYue) não é distribuído aqui. Cada usuário baixa o seu.
