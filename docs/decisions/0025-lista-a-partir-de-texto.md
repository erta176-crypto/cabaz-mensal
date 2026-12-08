# 0025 · Lista a partir de texto

**Estado:** aprovada a 2026-12-08 (Fase 30; plano em `planning/fase-30.md`, com A em Q1, Q2 e Q3). Ideia 4 do `planning/roteiro-ideias-supersave.md`. Sem migração, sem RPC, sem pacotes.

## Contexto
Escrever ou colar uma lista em texto ("2 leite", "bananas 1 kg", "pão") obrigava a procurar e juntar cada artigo à mão. A app já sabe pesquisar artigos por nome e aliases (`normalizar`/`correspondeA`) e juntar linhas à Lista do mês (`ListaRepository.incluir`), com "Anular" pelo padrão da Fase 19.

## Decisões

- **D1 · Partir o texto.** Uma entrada por linha, e também por `;` e por `,` que não esteja entre dois dígitos ("1,5 kg" fica inteiro). Espaços à volta cortados; entradas vazias ignoradas. No máximo 60 entradas; as seguintes ficam de fora e a folha diz "Só li as primeiras 60 linhas."
- **D2 · Marcas no início.** Tiram-se antes de ler a quantidade: `-`, `*`, `•`, `·`, `☐`, `☑`, `✓`, `✔`, `[ ]`, `[x]`/`[X]` e numeração `1.` ou `1)` seguida de espaço. As marcas podem repetir-se ("- [x] ovos").
- **D3 · Quantidade** (a primeira regra que bater; o resto é o nome):
  1. peso, no início ou no fim: número (vírgula ou ponto) + `kg` ou `g`, com ou sem espaço ("1 kg bananas", "bananas 1,5kg", "500 g queijo") → `pesoG`;
  2. no início: número + espaço, ou número + `x`/`un`/`unid`/`unidades` ("2 leite", "2x leite", "3 un iogurte") → `qtd`;
  3. no fim: `x` + número, ou número + `x`/`un`/`unid`/`unidades` ("leite x2", "ovos 12 un") → `qtd`.
  - Um número no fim sem `x` nem unidade **não** é quantidade ("Coca-Cola 2" fica no nome). `l`, `ml` e `cl` não são quantidade: ficam no nome.
- **D4 · Achar o artigo** (só `a.ativo`; a primeira tentativa que der pelo menos um artigo ganha):
  1. `correspondeA(nome, [a.nome, ...aliases[a.id]])`;
  2. o mesmo com o plural tirado em cada palavra de 4 ou mais letras: termina em `oes` ou `aes` → `ao`; senão, termina em `s` → sem o `s` (depois de normalizar: "limões" → "limao", "pães" → "pao", "bananas" → "banana", "leites" → "leite");
  3. o mesmo sem as palavras que têm dígitos ("leite 1l" → "leite"). Um termo sem palavras não é tentado, para não devolver todos os artigos.
- **D5 · Ordem dos candidatos** (no máximo 6): nome normalizado igual ao texto do pedido; depois os que já têm linha na lista da loja escolhida (incluída ou não); depois os que têm preço nessa loja (`precosAtuais`); depois o nome mais curto; depois a ordem alfabética. O primeiro fica escolhido.
- **D6 · Quantidade final por artigo:**
  - artigo `kg`: `pesoG / 1000` se houver peso; senão a habitual;
  - artigo `un`: `qtd` se houver (inteiro; um número com casas decimais arredonda para cima, mínimo 1); senão a habitual. Um peso escrito num artigo à unidade não conta ("queijo 500 g" fica com a habitual, 1 se não houver linha).
  - "a habitual" = `qtdPadrao` da linha que já existe nessa loja, ou 1.
- **D7 · Estado na lista:** se a linha já está incluída e por comprar, mostra "na lista: N"; se está no carrinho (`incluido` e `comprado`), mostra "no carrinho: N" e começa **desmarcada** (juntar tirava-a do carrinho). As outras começam marcadas.
- **D8 · Juntar:** para cada linha marcada, `incluir(lojaId, artigoId, qtd)`. Duas linhas com o mesmo artigo somam as quantidades e juntam-se uma vez. SnackBar "N artigos juntos à lista." com "Anular", igual ao `_sugerir` da Fase 19 (repor a linha anterior ou `definirIncluido(false)`).
- **D9 · Textos** (pt-PT, por extenso, alinhados à esquerda): título "Lista a partir de texto"; campo "Um artigo por linha" com o exemplo "2 leite / bananas 1 kg / pão"; botões "Procurar artigos", "Voltar ao texto" e "Juntar N à lista"; linha sem artigo: "Não encontrei «texto escrito»" (fica de fora); escrito à frente de cada linha: "Escreveste: «2 leites»".

## Respostas às perguntas (2026-12-08: A em Q1, Q2 e Q3)

**Q1 · Para que loja vão os artigos:** **A** — uma loja para a lista toda, num menu no topo da folha. Começa na loja escolhida na Lista; com "Todas as lojas", na primeira loja ativa. Vantagem: simples e igual a "Adicionar artigo". Desvantagem: para dividir por lojas, faz-se duas vezes. (B, a loja mais frequente de cada artigo, precisa do histórico por loja e é mais difícil de conferir.)

**Q2 · Linhas sem artigo:** **A** — mostrar "Não encontrei «…»" e não as juntar; o artigo cria-se depois com "Adicionar artigo". Vantagem: nunca cria artigos repetidos por um erro de escrita. Desvantagem: um artigo novo dá um passo a mais. (B, criar o artigo na própria linha, trazia categoria, unidade e o risco de "leit" criar um artigo novo.)

**Q3 · Onde fica o botão:** **A** — no cabeçalho da Lista, ao lado do ✨, com o ícone `Icons.edit_note` e a dica "Lista a partir de texto". Vantagem: à vista, como a sugestão. Desvantagem: três ícones no cabeçalho. (B, dentro de "Adicionar artigo", ficava mais escondido.)

## Implementação
- A lógica pura está em `lib/features/lista/texto_lista_logica.dart` (bloco A): `PedidoTexto`, `lerTextoLista`, `candidatosPara` e `qtdParaArtigo`. A folha está em `lib/features/lista/folha_texto_lista.dart` (bloco B): `abrirFolhaTextoLista` devolve `List<LinhaTextoJuntar>?`, já somada por artigo, e o botão chama `_juntarTexto` em `lista_page.dart`.
- Nos artigos à unidade sem quantidade lida usa-se a habitual (D6), e não o 1 literal; é o que faz o "Pão com a habitual" e continua a dar 1 quando não há linha.
- A folha tem a loja e o título a rolar com o conteúdo; o rodapé fica fixo, para não transbordar com letra ×2 em 360×640.

## Testes
`test/texto_lista_logica_test.dart` (bloco A): partir, marcas, quantidade, achar (incluindo plurais e a terceira tentativa), ordem e quantidade final. `test/folha_texto_lista_test.dart` (bloco B): abrir a folha, o botão desligado com o campo vazio, "2 leites/pão/xyz", artigo no carrinho, troca de artigo no `DropdownMenu`, soma de linhas do mesmo artigo, "Anular" com `repor`/`definirIncluido(false)` e 360×640 com letra ×2 sem transbordos.
