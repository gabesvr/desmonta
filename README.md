<div align="center">

<img src="docs/logo.png" width="420" alt="Desmonta!">

**Puzzle de peças para celular: leve cada peça até a porta da mesma cor e veja tudo virar caquinho.**

[![Baixar](https://img.shields.io/github/v/release/gabesvr/desmonta?label=baixar&color=f0443c)](https://github.com/gabesvr/desmonta/releases/latest)
![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf)
![130 fases](https://img.shields.io/badge/fases-130-8fd9cc)

<img src="docs/jogo.gif" width="300" alt="Fase 9 sendo resolvida">

</div>

## Baixar

| Sistema | Arquivo |
|---|---|
| **Android** 7 ou mais novo (64 bits) | [Desmonta-0.7.1.apk](https://github.com/gabesvr/desmonta/releases/download/v0.7.1/Desmonta-0.7.1.apk) |
| **Windows** 64 bits | [Desmonta-0.7.1-windows.zip](https://github.com/gabesvr/desmonta/releases/download/v0.7.1/Desmonta-0.7.1-windows.zip) |
| **Linux** 64 bits | [Desmonta-0.7.1-linux.tar.gz](https://github.com/gabesvr/desmonta/releases/download/v0.7.1/Desmonta-0.7.1-linux.tar.gz) |

O jogo não está na Play Store: no Android, abra o APK e permita a instalação de fontes desconhecidas quando o celular pedir. No Windows, pode aparecer o aviso do SmartScreen, porque o programa não tem assinatura digital.

## O jogo

- **130 fases**, com dificuldade crescente e fases xadrez no caminho
- **Modo Desafio**: mais 50 fases, desenhadas à mão, para quem quer sofrer. Já vêm todas abertas, têm solução e pagam mais moedas
- **Sem derrota por tempo**: o relógio só decide quantas estrelas você ganha
- **Dicas para quem travar**: se nenhuma peça sai há um tempo, o jogo mostra qual mexer e depois para onde levar
- **Salva sozinho**: dá para sair no meio de uma fase e continuar de onde parou
- **Gelo**, que só quebra quando outras peças saem
- **Peças de duas camadas**, **portas trancadas** e peças que só andam em uma direção
- **Chave e cadeado**, **tapete colorido**, **caixote** e **casca tripla** a partir da fase 81
- **Congelar, Martelo, Ímã e Dica** para quando apertar
- Combos, moedas, estrelas e um pote que enche com os caquinhos
- **Loja** com as moedas que você ganha jogando: 5 temas com pinturas de Van Gogh e Hokusai que se mexem, 5 esculturas para a tela inicial, 4 kits de efeito e 4 músicas de vitória, tudo só visual e sonoro
- **Minha música**: escolha um trecho de uma música sua para tocar na vitória; o arquivo não sai do aparelho
- **Conta** com Google ou e-mail: o progresso fica guardado e volta quando você entra em outro aparelho
- **Presentes**: moedas e itens que chegam direto na sua conta
- **Avisa quando sai versão nova**, e dá para jogar sem internet
- Trilha **lofi**
- Sem anúncios e sem compras

<img src="docs/capturas.webp" alt="Tela inicial e fases 9, 18, 28 e 40">

<img src="docs/novidades.webp" alt="Fases 87, 92, 97, 116 e 130, com cadeado, tapete, caixote e uma fase xadrez">

<img src="docs/loja.webp" alt="Loja com temas, esculturas e efeitos, e fases dentro das pinturas de Van Gogh e Hokusai">

## Para desenvolver

Feito em **Godot 4.7**, com modelos do **Blender** e contas no **Firebase**. As fases saem de um gerador em C++ (`tools/gen.cpp`); a receita das 41 a 130 está em `levels/receita.txt`. Todas vêm com uma solução, que os testes conferem.

```sh
git clone https://github.com/gabesvr/desmonta.git && cd desmonta
godot --headless --import                 # primeira vez
godot --path .                            # jogar
tools/testar.sh                           # todos os testes, uns 40 segundos
godot --headless -s tests/run.gd          # joga a solução de todas as fases
godot --headless -s tests/hints.gd        # bagunça cada fase e sai dela só com as dicas
godot --headless -s tests/shop.gd         # loja; há também songs.gd, update.gd e themes.gd -- volta
tools/save_test.sh 28                     # mata o jogo no meio da fase e confere o save
mkdir -p build
godot --headless --export-debug Android build/desmonta.apk
godot --headless --export-release Windows build/Desmonta-windows.exe
godot --headless --export-release Linux build/Desmonta-linux.x86_64
```

Para sortear fases novas (41 a 130), rode o gerador. Ele só aceita fase com solução e já a põe no jogo:

```sh
tools/fases.sh 82 82 7      # refaz a 82; outro número no fim, outra fase
tools/fases.sh 41 130 3     # refaz todas, uns 5 minutos
```

O que cada fase tem está em `levels/receita.txt`. As 1 a 40 ficam na tabela `sp` de `tools/gen.cpp`.

| Arquivo | O que faz |
|---|---|
| `scripts/logic.gd` | regras do tabuleiro |
| `scripts/solver.gd` | acha a próxima saída para as dicas |
| `scripts/board.gd` | tabuleiro 3D e animações |
| `scripts/main.gd` | telas e fluxo do jogo |
| `scripts/jar.gd` | pote |
| `scripts/crumbs.gd` | caquinhos e partículas dos kits |
| `scripts/shop.gd`, `scripts/shop_screen.gd` | itens da loja e a tela dela |
| `scripts/themes.gd` | temas de mesa, bandeja e céu |
| `scripts/songs.gd` | músicas de vitória e "Minha música" |
| `scripts/update.gd` | aviso de versão nova |
| `scripts/cloud.gd`, `scripts/account.gd` | conta, progresso na nuvem e a tela de entrar |
| `scripts/made.gd` | itens feitos para uma pessoa, baixados como presente |
| `scripts/extras/` | chave, tapete, caixote e casca tripla |

## Créditos

Desenvolvido por **Gabriel Vieira**. Pinturas, música, sons e fontes de terceiros estão em [CREDITOS.md](CREDITOS.md).
