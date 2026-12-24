# Conta, save na nuvem e presentes (0.6.0)

Estado: aprovado pelo Gabriel em 2026-12-24, com conta obrigatória. Projeto `desmonta-jogo` no ar com regras, logins e página. Telas, sincronização e presentes prontos e ligados no código. `REQUIRED` em `scripts/cloud.gd` diz se a conta é obrigatória.

**Por quê:** hoje o progresso vive só no aparelho; trocar ou perder o celular é começar de novo. Com a conta ele acompanha a pessoa, e o administrador pode dar presentes a alguém específico.

## Regras
- **A conta é obrigatória.** O jogo abre na tela de entrar; sem conta não se joga. A internet só é necessária para entrar: depois o jogo funciona sem ela. (Foi recomendada conta opcional; a escolha foi obrigatória.)
- O save fica sempre no aparelho; a nuvem é uma cópia que se junta a ele.
- Juntar nunca apaga fase, estrela ou item.
- Quem protege os dados são as regras do Firestore, não o jogo.
- Plano gratuito (Spark), sem cartão e sem faturamento.

Fora desta versão: ranking, amigos, troca de itens, proteção contra quem altera o próprio save.

## Entrar na conta

**E-mail e senha:** a API REST do Firebase, com `HTTPRequest`. Sem plugin, igual no Android, Windows e Linux. A confirmação do e-mail e a troca de senha são links que o próprio Firebase envia.

**Google:** o Google proíbe a tela de login dentro do jogo; tem de ser no navegador. O difícil é voltar ao jogo.

| Caminho | Resultado |
|---|---|
| **1. Página nossa no Firebase Hosting + "Copiar e voltar" (recomendado)** | O jogo abre a página, a pessoa entra com o Google, toca em Copiar e volta; o jogo reconhece o código copiado e termina sozinho. Mesmo código nos três sistemas, nenhum segredo no jogo. Desvantagem: um toque a mais. |
| 2. Navegador devolve para `localhost` | Bom no Windows e no Linux. No Android, o Google bloqueia clientes Android nesse método, e o sistema pode congelar o jogo cerca de 10 s depois de ir para segundo plano e fechar as conexões dele. |
| 3. Código de dispositivo (`google.com/device`) | Funcionaria nos três, mas é feito para TVs e pede um `client_secret`, que o Google proíbe em repositório público. |
| 4. Login nativo do Android | O mais suave, mas exige plugin e só serve ao Android. |

O que se copia é um comprovante do Google, válido por cerca de 1 hora e só para este projeto. O jogo o troca pela sessão (`accounts:signInWithIdp`) e limpa a área de transferência. Só lê a área de transferência enquanto espera o login, e só aceita texto com o prefixo próprio. Se a leitura automática falhar, há um botão Colar.

Enquanto a marca não for verificada no Google, a tela de login mostra o endereço do projeto em vez de "Desmonta!".

## O que é guardado

| Onde | Conteúdo | Quem lê | Quem grava |
|---|---|---|---|
| `saves/{uid}` | versão, fase, estrelas, moedas, ajudas, itens, itens em uso | a pessoa | a pessoa |
| `accounts/{uid}` | e-mail confirmado, para achar quem recebe o presente | a pessoa e o admin | a pessoa, só com o e-mail do próprio login |
| `gifts/{uid}/items/{id}` | tipo, item, recado, data | a pessoa e o admin | só o admin; a pessoa pode apagar os seus ao excluir a conta |
| `admins/{uid}` | marca de administrador | ninguém pelo jogo | ninguém pelo jogo; criado uma vez no painel |

Tudo o que não está na tabela é negado. As regras também limitam campos, tipos e tamanho.

Ficam só no aparelho: som, música, vibração, partidas pela metade e o arquivo de "Minha música". A senha nunca é gravada. A sessão fica em `user://`, na área privada do jogo no Android e como arquivo comum do usuário no computador.

## Juntar aparelho e conta
O aparelho guarda também uma cópia do último estado sincronizado (a **base**).

| Dado | Como junta |
|---|---|
| Fase e estrelas | o maior valor |
| Itens | a soma dos dois lados |
| Moedas e ajudas | nuvem + (aparelho − base), nunca abaixo de zero |
| Itens em uso | o do aparelho, se mudou desde a base; senão, o da nuvem |

- Exemplo: base 300; no celular ganhou 50, no PC gastou 100: fica 250. Pegar só o maior valor devolveria moedas gastas.
- Mesmo item comprado nos dois aparelhos sem internet: um dos preços é devolvido.
- **Quem já joga:** ao atualizar, entra ou cria a conta, e o progresso do aparelho passa para ela uma única vez. A base é o save inicial (300 moedas e as ajudas de início), para não duplicar o que todos recebem.
- **Dois aparelhos ao mesmo tempo:** a gravação só vale se a nuvem não mudou desde a leitura; se mudou, lê e junta de novo. Cada gravação tem um identificador, para uma resposta perdida não somar duas vezes.
- **Sair da conta:** sincroniza, tira o progresso do aparelho e volta à tela de entrar, para ele não passar à próxima pessoa. Se não deu para sincronizar, avisa antes.

## Sem internet
Quem já entrou uma vez joga normalmente, por quanto tempo quiser. O jogo sincroniza ao abrir, no máximo uma vez a cada 30 s quando algo mudou, e ao ir para segundo plano. Falha de rede não mostra erro durante o jogo; a tela da conta diz quando foi a última sincronização. Presentes já recebidos continuam valendo sem internet.

- **Primeira vez sem internet:** a tela diz que é preciso internet para entrar e oferece tentar de novo.
- **Quem já tinha progresso e atualizou sem internet:** joga normalmente e a tela de entrar aparece quando houver conexão, para ninguém ficar trancado fora do próprio progresso.
- **Sessão vencida ou senha trocada:** o jogo continua pelo aparelho e pede para entrar de novo quando houver internet.
- E-mail não confirmado não impede de jogar; só é exigido para receber presentes.

## Excluir a conta
Botão na tela da conta, com confirmação e novo login. Apaga presentes, save e registro de e-mail, e por último a conta. Se falhar no meio, dá para repetir. O progresso também sai do aparelho e o jogo volta à tela de entrar; a confirmação diz isso com clareza. A página do Hosting traz um texto curto de privacidade: o que é guardado, para quê e como apagar.

## Presentes
O item exclusivo entra no catálogo com `gift: true`. O administrador roda:

    firebase/presente.sh pessoa@exemplo.com theme/aurora "Feito para você"

O script (shell, curl, jq) pede o login do administrador na hora, acha a conta pelo e-mail confirmado e grava o presente. Passa pelas mesmas regras do jogo: não usa chave de serviço, e a senha não é salva. Na próxima sincronização o jogo mostra o presente. `--remover` desfaz.

- **Painel (0.6.1):** `firebase/painel.sh` abre `painel.html` no navegador do dono do jogo, direto do disco. Mostra quem tem conta, fase e moedas, e envia moedas, itens da loja e itens feitos para uma pessoa. Quem pode é decidido pelas regras, não pela página.
- **Item feito para uma pessoa (0.6.1):** não vem no jogo nem no repositório. A ficha fica em `gifts/{uid}/items/{tipo_id}` (`name`, `look`, `files`) e as imagens ou a música em `gifts/{uid}/files/{sha256}`, até 900 KB cada; só a pessoa e o administrador leem. O jogo baixa uma vez, confere o sha256 e guarda no aparelho. `scripts/made.gd` descreve os campos; `tools/presente.sh` empacota.
- **Moedas (0.6.1):** ficam em `gifts/{uid}/coins/{id}`. O jogo soma ao save e apaga o presente na mesma gravação, então não se repetem entre aparelhos nem quando a resposta se perde.
- **Quem está na 0.6.0:** não vê as moedas nem o item até atualizar; nada se perde.
- A conta de administrador é separada, por e-mail e senha forte, só para isso. Se vazar, dá acesso à lista de e-mails e aos presentes, não ao projeto.
- Alternativa descartada: chave de conta de serviço. Dispensa o login, mas ignora as regras e abre o projeto inteiro se vazar.

## Limites do plano gratuito
50 mil leituras, 20 mil gravações e 20 mil exclusões por dia; 1 GiB guardado; 3 mil pessoas ativas por dia; 100 contas novas por hora por rede; 1.000 e-mails de confirmação e 150 de troca de senha por dia. Se a cota acabar, a nuvem para até renovar; quem já entrou segue jogando, mas gente nova pode não conseguir entrar.

Alguém pode alterar as próprias moedas mexendo no jogo. Como tudo é visual e só afeta a própria pessoa, não vale o custo de um servidor (que exigiria o plano pago).

## Ligação direta com o Firebase
Verificado no `firebase-tools` 16.0.1 (ajuda dos comandos, código e documentação), sem login:

| Passo | Pelo CLI |
|---|---|
| Entrar | `firebase login`, no navegador, feito pelo dono da conta |
| Projeto e app web | `projects:create`, `apps:create WEB` |
| Banco | `firestore:databases:create "(default)" --location southamerica-east1` |
| Login por e-mail e Google | `firebase.json` + `deploy --only auth` |
| Regras e página | `deploy --only firestore:rules,hosting` |

No painel ficam: aceitar os termos do Firebase (se a conta nunca aceitou) e criar o documento em `admins`.

O que será criado, só depois do sim: um projeto com nome público "Desmonta!", um app web (que gera a chave web, pública), um banco em São Paulo (a região não muda depois), os dois tipos de login e uma página. O e-mail de suporte do login do Google pode aparecer para quem entra; ele não vai para o repositório.

## Partes e testes
- `scripts/cloud.gd`: login, sincronização, presentes. A função de juntar é pura, sem rede.
- `firebase/`: `firebase.json`, regras, página de login, `presente.sh`.
- `tests/cloud.gd`: junção (dois aparelhos, resposta perdida, primeiro login), sem internet, exclusão.
- `firebase/testar.sh` roda tudo contra o emulador: outra pessoa não lê nem grava; ninguém cria presente para si; só o admin cria. Pede Java 25 ou mais novo.
- No aparelho, antes de lançar: login do Google no Android, Windows e Linux de verdade.

- `scripts/account.gd`: tela de entrar, janela da conta, sair, excluir e aviso de presente. `firebase/testar.sh telas` passa por todas e salva imagens. `save.gd` não precisou mudar.

## Por confirmar
- O login do Google de ponta a ponta com uma conta real, e o "Copiar e voltar" num Android real.
- A conta de administrador: criar com `firebase/presente.sh --criar-admin` e marcar em `admins`.

## Fontes
- CLI: https://firebase.google.com/docs/cli
- Login pelo CLI: https://firebase.google.com/docs/auth/configure-providers-cli
- Planos: https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
- Limites: https://firebase.google.com/docs/auth/limits e https://firebase.google.com/docs/firestore/quotas
- API REST: https://firebase.google.com/docs/reference/rest/auth
- Regras do Google para login: https://developers.google.com/identity/protocols/oauth2/policies
- `localhost` no Android: https://developers.google.com/identity/protocols/oauth2/resources/loopback-migration
- Congelamento de apps: https://source.android.com/docs/core/perf/cached-apps-freezer
