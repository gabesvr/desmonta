# Fases 81 a 200: desenhadas à mão

Nada de sorteio. Cada fase é um arquivo `levels/antigas/desenhos/N.fase`, pensado por quem desenha: um mapa próprio, uma ideia própria, e nome. `tools/gen.cpp` fez as fases 1 a 80 e não é usado aqui; `tools/conferir.cpp` só prova que o desenho tem solução.

    tools/desenho.sh 81 110                 confere, grava levels/antigas/json/N.json; depois rode `tools/desafio.sh`
    SEM_BANDEJA=1 tools/desenho.sh 81 81    só confere, para ajustar o desenho

Exemplo:

    nome Prova do conferidor
    mapa
    #.AA.#
    .BBA..
    .BC...
    2.CDD.
    #.CD.#
    
    A vermelho dentro=verde,amarelo
    B azul deita
    C verde chave=B
    D amarelo gelo=1
    tapete azul 1,2 1,3
    
    porta cima 3,1 2 vermelho
    porta esquerda 1,2 2 azul
    porta direita 6,2 3 verde
    porta baixo 2,5 3 amarelo
    porta baixo 5,5 1 verde

- **mapa**: `#` fora, `.` chão, letra = peça (células juntas com a mesma letra; vale maiúscula e minúscula), `1` a `9` = caixote que quebra depois desse tanto de saídas. Até 9 de largura, 12 de altura e 120 células. Linha vazia encerra o mapa.
- **peça**: `LETRA cor` e, se quiser, `dentro=cor` (casca dupla), `dentro=cor,cor` (tripla: a segunda é a última), `gelo=N`, `deita` (só anda para os lados), `levanta` (só para cima e para baixo), `chave=X` (está trancada; a peça X carrega a chave).
- **tapete** `cor coluna,linha ...`: só a cor passa. Contagem começa em 1.
- **porta** `cima|direita|baixo|esquerda coluna,linha tamanho cor [tranca=N]`: a posição é a primeira célula de dentro, tamanho de 1 a 4.
- `dificil 1` ou `dificil 2` põe a etiqueta. `;` no começo da linha é comentário.
- Cores: vermelho laranja amarelo verde azul roxo rosa ciano (e branco, preto).

O conferidor diz a ordem de saída, onde trava quando não tem solução, a dificuldade, e se a novidade muda alguma coisa ou está só de enfeite. Um mapa igual a outro (também no espelho) é recusado.
A peça sai quando encosta na porta da cor dela, cabe inteira na largura e não tem nada na frente. Peça de casca dupla ou tripla nunca usa a cor de um tapete da fase. Formato de peça novo é livre: rode `blender -b --factory-startup -P tools/blender/blocks.py -- --novos` depois de gravar a fase; peça com mais de 4 de lado não cabe em porta nesse sentido.

Regra que sustenta tudo: tirar uma peça nunca pode piorar o tabuleiro, e todo arraste pode ser desfeito. Assim ninguém fica preso e as dicas sempre acham saída.

## Dificuldade

`tools/curva.sh DE ATÉ` reprova fase abaixo do piso: 120 na 81 e subindo até 220 na 200, sem fase leve no caminho. A novidade se ensina nos primeiros arrastes de uma fase que já é difícil. Quem travar tem as dicas.
