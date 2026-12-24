# Lojinha, efeitos, músicas e atualização (0.5.0)

**Por quê:** as moedas só compram ajudas. A lojinha dá outro uso a elas e deixa cada um personalizar o jogo. O aviso de atualização acaba com o reenvio do APK a cada versão.

## Regras
- Tudo é só visual ou sonoro: nenhum item dá vantagem.
- O que foi comprado fica para sempre. Dá para ver ou ouvir antes de comprar.
- As cores das peças não mudam: é por elas que se acha a porta.
- Sem internet o jogo funciona igual e não mostra erro.

## Itens
| Aba | Itens (preço) |
|---|---|
| Temas | Clássico (0), Sakura (400), Noite lofi (600), Doceria (800), Espaço (1000) |
| Mascote | Nada (0), Laço (150), Boné (200), Óculos (250), Fones (300), Coroa (400) |
| Efeitos | Clássico (0), Bolhas (300), Doce (400), Estrelas (500), Arcade (600) |
| Músicas | Clássica (0), Lofi (150), Caixinha (150), 8-bit (200), Festa (250), Minha música (500) |

Tema: mesa, bandeja, céu do menu e o que cai na tela. Clássico mantém a troca de mesa a cada dez fases.
Kit de efeito: rastro ao mover, partículas ao sair e sons de pegar, soltar, sair e combo.
Minha música: a pessoa escolhe um arquivo do aparelho (mp3, ogg ou wav) e o ponto em que começa; o arquivo é copiado para a pasta do jogo e nunca sai do aparelho.

## Caminhos considerados
1. **Catálogo único em código (escolhido):** `scripts/shop.gd` descreve todos os itens; o jogo pergunta a ele o que está em uso. Item novo é uma linha.
2. Um arquivo de recurso por item: mais arquivos para o mesmo resultado neste tamanho.
3. Uma cena por tema: liberdade maior, mas repete mesa, luz e bandeja em cada uma.

## Atualização
O jogo consulta a última versão publicada no GitHub ao abrir, no máximo uma vez a cada 15 minutos. Se for mais nova, mostra a janela com as novidades, **Atualizar** (abre o download do sistema da pessoa) e **Agora não** (só volta a avisar no dia seguinte). O link só é aceito se for do próprio repositório.

## Preparado para depois (0.6.0)
Itens podem ser marcados como exclusivos (`gift`): só aparecem para quem ganhou. A conta, o save na nuvem e o envio de presentes ficam para a 0.6.0.
