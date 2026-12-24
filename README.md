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
| **Android** 7 ou mais novo (64 bits) | [Desmonta-0.7.0.apk](https://github.com/gabesvr/desmonta/releases/download/v0.7.0/Desmonta-0.7.0.apk) |
| **Windows** 64 bits | [Desmonta-0.7.0-windows.zip](https://github.com/gabesvr/desmonta/releases/download/v0.7.0/Desmonta-0.7.0-windows.zip) |
| **Linux** 64 bits | [Desmonta-0.7.0-linux.tar.gz](https://github.com/gabesvr/desmonta/releases/download/v0.7.0/Desmonta-0.7.0-linux.tar.gz) |

O jogo não está na Play Store: no Android, abra o APK e permita a instalação de fontes desconhecidas quando o celular pedir. No Windows, pode aparecer o aviso do SmartScreen, porque o programa não tem assinatura digital.

## O jogo

- **130 fases**, com dificuldade crescente e fases xadrez no caminho
- **Sem derrota por tempo**: o relógio só decide quantas estrelas você ganha
- **Dicas para quem travar**: se nenhuma peça sai há um tempo, o jogo mostra qual mexer e depois para onde levar
- **Salva sozinho**: dá para sair no meio de uma fase e continuar de onde parou
- **Gelo**, que só quebra quando outras peças saem
- **Peças de duas camadas**, **portas trancadas** e peças que só andam em uma direção
- **Chave e cadeado**, **tapete colorido**, **caixote** e **casca tripla** a partir da fase 81, onde o jogo fica difícil de verdade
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

<img src="docs/novidades.webp" alt="Fases 87, 92, 97, 116 e 130, com cadeado, tapete, caixote e casca tripla">

<img src="docs/loja.webp" alt="Loja com temas, esculturas e efeitos, e fases dentro das pinturas de Van Gogh e Hokusai">

## Para desenvolver

Feito em **Godot 4.7**, com modelos do **Blender** e contas no **Firebase**. As fases 1 a 80 saem de um gerador em C++ (`tools/gen.cpp`); as 81 a 130 são desenhadas à mão em `levels/desenhos` (o formato está no `LEIA.md` de lá). Todas vêm com uma solução, que os testes conferem.

```sh
git clone https://github.com/gabesvr/desmonta.git && cd desmonta
godot --headless --import                 # primeira vez
godot --path .                            # jogar
godot --headless -s tests/run.gd          # testes
godot --headless -s tests/hints.gd        # bagunça cada fase e sai dela só com as dicas
godot --headless -s tests/shop.gd         # loja; há também songs.gd, update.gd e themes.gd -- volta
tools/save_test.sh 28                     # mata o jogo no meio da fase e confere o save
mkdir -p build
godot --headless --export-debug Android build/desmonta.apk
godot --headless --export-release Windows build/Desmonta-windows.exe
godot --headless --export-release Linux build/Desmonta-linux.x86_64
```

Para desenhar uma fase, crie `levels/desenhos/N.fase` e rode `tools/desenho.sh N N`, que confere a solução e faz a bandeja; `tools/juntar.sh` põe as fases no jogo.

Para mexer nas fases do gerador, edite as tabelas em `tools/gen.cpp` (`sp` para as fases 1 a 40, `pack2` para as 41 a 80) e rode o que segue. O `levels.json` sai só com as 80; depois rode `tools/juntar.sh`:

```sh
g++ -O3 -march=native -std=c++20 -pthread tools/gen.cpp -o build/gen
./build/gen 5 > build/pack1.json          # fases 1 a 40
./build/gen 16 41 > build/pack2.json      # fases 41 a 80
jq -c -s add build/pack1.json build/pack2.json > levels/levels.json
tools/assets.sh --sem-icones && godot --headless --import
```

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
