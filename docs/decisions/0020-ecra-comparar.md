# 0020 · Ecrã Comparar (comparação de preços)

**Estado:** aprovada a 2026-11-29 (P2, blocos 0 a D; plano em `comparacao-precos/P2-ecra-comparar.md`, secções 1 e 2). A migração do bloco A (RPC `produtos_online_atuais`) foi aplicada e verificada a 2026-11-30.

## Contexto
Os artigos são quase sempre de uma só loja: de 793 ativos, só 44 têm preço em 2 ou mais lojas (15 nos últimos 6 meses), por isso comparar "o mesmo artigo em várias lojas" daria muito pouco. O P1 segue 12 produtos online do Pingo Doce, todos com preço, atualizados todos os dias às 04:30 UTC. E o talão de 22/11/2026 trouxe uma linha "N X preço" ("BECHAMEL PD 200ML 3 X 0,89"), gravada como 1 unidade a 2,67 €; o bloco 0 corrigiu o leitor e os dados.

## Decisão
- **D1** — Uma **oferta** é: o preço atual de um artigo numa loja (o último registo dessa loja), ou um produto online com preço. A pesquisa procura no nome do artigo e, nos produtos online, no nome e na marca. Bate quando todas as palavras da pesquisa (com `normalizar`) estão no nome. Começa a partir de 2 letras.
- **D2** — **Escala de cada oferta** (nunca se misturam escalas, como na Fase 18): artigo 'kg' → €/kg (o preço já é por kg) • artigo 'un' com tamanho (`medidaDoRegisto`) → €/kg ou €/L • produto online com `por_kg` → €/kg • produto online com tamanho (`medidaDeTexto(medida)`) → €/kg ou €/L • o resto → "por unidade". O resultado divide-se em secções "Por kg", "Por litro" e "Por unidade", por esta ordem, e só aparecem as que têm ofertas.
- **D3** — Em cada secção, a ordem é do mais barato para o mais caro, no preço da escala. A oferta "Mais barata" é a primeira que conta (Q3), e só se marca com ≥ 2 ofertas que contam na secção. As outras que contam mostram "+N %" em relação a ela (arredondado ao inteiro). Marcas sempre com texto ou ícone, nunca só com cor.
- **D4** — Preço online desatualizado (`valido_ate < now()`, calculado no servidor) mostra-se com "desatualizado" e não conta para a mais barata. Produtos com `erro` e sem preço não aparecem.
- **D5** — Os preços online leem-se por uma RPC só de leitura (`produtos_online_atuais`), só com rede e sem cache. Sem rede, o ecrã mostra só os meus preços (que estão na cache) e uma linha "Sem rede: sem os preços online.".
- **D6** — Os preços online **não** entram em `precos_atuais` nem na Lista nesta fase: isso precisa da ligação artigo ↔ produto online, que fica para o P5. Revê-se a nota do P0 (secção 3.2) que dizia que a vista juntaria as duas origens.
- **D7** — Tocar numa oferta minha abre o `DialogoVerArtigo` desse artigo, que já existe. Uma oferta online não abre nada (não há `url_launcher`).
- **D8** — Sem pacotes novos. Tabelas novas e alterações às existentes também não: só a RPC.

## Respostas às perguntas (2026-11-29)
- **Q1 A** — Pesquisa por nome sobre todas as ofertas; a ligação artigo ↔ produto online fica para o P5.
- **Q2 A** — Não se seguem produtos online novos a partir da app nesta fase; ficam os 12 do P1.
- **Q3 A** — As ofertas com mais de 6 meses aparecem, mas não contam para a mais barata nem para o "+N %".
- **Q4 A** — Destino novo "Comparar preços" no menu lateral (☰), fora da barra inferior.
- **Q5 A** — Bloco 0: corrigir o leitor do talão e a linha de 22/11/2026 (3 × 0,89 €).
