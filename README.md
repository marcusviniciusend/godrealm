# GodRealm

Macro de raid (Curse City) para Roblox, por **margod**.

Macro pessoal em AutoHotkey v2 para raids no Roblox. Ele aperta **E** em loop e usa OCR (o OCR nativo do Windows) como trava de segurança:

- **Não aperta E** se o prompt na tela falar em "comprar" ou "chave", por exemplo no Baú Grande sem chave.
- **Se uma tela de compra abrir**, procura o botão Cancelar/Fechar e clica nele (o plano B é o Esc), depois **pausa o macro** e dá um bipe.

> O uso foi liberado pela administração do jogo. O macro só lê a tela e simula teclas, sem injetar nada no cliente.

## Painel

Ao abrir o `macro.ahk`, o Roblox é ajustado para 800x600 e o painel **GodRealm** abre colado à direita dele. O painel tem as abas:

- **Main:** Start/Pause/Stop, sessão (raids, raids/hora, tempo, baús, compras barradas, fase, última carta) e log de atividade.
- **Cartas:** prioridade com ↑ ↓ ✕ para reordenar, mais o campo para adicionar cartas.
- **Rotas:** grava ou apaga a rota das fases 1 a 3, mais o tempo até o chefe.
- **Config:** lado do baú comum, espera antes de "Tentar de novo" e intervalo do OCR.
- **Diag:** o que o OCR está lendo em cada região.

As configurações ficam em `config.ini`. O painel usa o WebView2, que já vem no Windows 10/11, com a biblioteca de [thqby/ahk2_lib](https://github.com/thqby/ahk2_lib) (MIT), já incluída em `lib/`. Se o painel falhar ao abrir, o macro continua funcionando pelas teclas.

## Requisitos

- Windows 10/11
- [AutoHotkey v2](https://www.autohotkey.com/)
- **AutoHotkey 64-bit**
- A biblioteca [Descolada/OCR](https://github.com/Descolada/OCR): baixe o `OCR.ahk` e coloque em `lib/OCR.ahk`
- Roblox em **tela cheia 1920x1080**. Em outra resolução, ajuste as regiões.

## Uso

| Tecla | Ação |
|-------|------|
| F1  | Liga/desliga |
| F2  | Mostra o que o OCR está lendo (calibração) |
| F5  | Reajusta o tamanho do Roblox (também é feito ao abrir o macro) |
| F3  | Grava/para a rota de uma fase (1-3) |
| F4  | Durante a gravação: marca "esperar inimigos" |
| F12 | Fecha o macro |

## Calibração

As configurações ficam no topo do `macro.ahk`:

- `PROMPT`: região onde aparece o "E ...". Os nomes dos personagens podem sobrepor o texto, então use o F2 e ajuste.
- `CENTRO`: região onde a tela de compra aparece.
- `BLOQ_PROMPT` / `BLOQ_TELA`: palavras que acionam as travas. Acrescente aqui as variações que o OCR ler errado (por exemplo, "cornprar").
- `BOTOES_SAIR`: textos dos botões usados para sair da tela de compra.

Se o clique em "Cancelar" cair no lugar errado, a sua versão do OCR provavelmente devolve as coordenadas relativas à região. Nesse caso, some `CENTRO[1]`/`CENTRO[2]` no `Click` dentro de `SairDaCompra()`.

## Gravando as rotas (fases 1 a 3)

1. Com o macro desligado, no **início** da fase, aperte **F3** e confirme o número da fase.
2. Faça o caminho normalmente com W/A/S/D. Sempre que **parar para lutar**, aperte **F4**: na reprodução, o macro espera o DPS subir e voltar a 0 antes de seguir.
3. No fim da fase, aperte **F3** de novo. A rota fica salva em `rotas/faseN.txt`.

Depois disso, ligue o macro (F1) no início de uma fase ou na tela de fim de raid.
