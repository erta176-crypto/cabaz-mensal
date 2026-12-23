# Fase 32 · Previsão do fecho do mês no Painel

**Estado:** CONCLUÍDA a 2026-12-23 (portão confirmado pelo utilizador). Aprovada a 2026-12-22 (main `6e1e812`), com **C na Q1** (secção 2) e o texto "Deve ficar dentro do orçamento". Blocos A → B. **Sem migração, sem RPC, sem pacotes e sem permissões.** A Fase 29 ("O meu cabaz") continua reservada no [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md).

**Modelo executor (bloco A):** DeepSeek V4.1 Flash 1214 (`deepseek/deepseek-v4.1-flash-1214`): lógica pura, um widget pequeno e um provider que segue um padrão que já existe. Se falhar duas vezes, GLM-5.3 (`z-ai/glm-5.3`). **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor no relatório. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar.

**Objetivo:** no Painel, só com "Este mês" e "Todas as lojas", dizer quanto deve dar o mês no fim, com o intervalo habitual e o estado face ao orçamento total.

**Dados privados:** o repositório é público. Todos os valores deste plano são fictícios. Não escrever valores reais em nenhum ficheiro, incluindo o relatório.

## Pré-requisito 0
Cumprido. O portão da Fase 28 está parcial (falta confirmar a leitura do código de barras no telemóvel) e o utilizador aceitou-o como suficiente. **Não mexer em `lib/features/artigos/folha_preco_visto.dart`.**

## 0. O que existe (confirmado a 2026-12-22, main `6e1e812`)
- `_PainelPageState._comOrcamento` (`lib/features/painel/painel_page.dart`) é `_periodo == Periodo.esteMes && _lojaId == null`. Em `_conteudo`, o bloco `if (_comOrcamento) ...[OrcamentoCartao(...), SizedBox(height: 16)]` vem depois de `_kpis(d)`.
- `CompraResumo` (`lib/domain/estatisticas.dart`) tem `data`, `totalCent` e `esperaTalao`. A RPC `historico_compras` devolve `espera_talao` e já exclui as compras eliminadas (`supabase/migrations/20261129000000_fase18_espera_talao.sql`).
- A RPC `painel` soma `total_cent` com `not espera_talao`, sem as eliminadas, do dia 1 até hoje. É a mesma regra do `gastoAtual` (D2).
- `EstatisticasRepository.compras(filtro, …)` só funciona com rede; sem ela lança `ErroDados`. `Periodo.ultimos12Meses` começa no dia 1 de há 11 meses: chega para os 6 meses de referência.
- `painelProvider` (`lib/data/providers.dart`) devolve `ResultadoPainel`; `guardadoEm != null` quer dizer dados da cache (sem rede). O Painel (puxar para atualizar) e o Histórico (eliminar ou mudar uma compra) invalidam-no.
- `refazerQuandoVoltarARede` repete um pedido com erro quando a rede volta.
- `orcamentosProvider`: o orçamento total do mês é o `Orcamento` com `mes` igual ao dia 1 e `categoriaId == null`.
- Formatos: `formatarCent` (`lib/core/formatos.dart`); `DateFormat('MMMM', 'pt_PT')` → "dezembro"; `DateFormat('MMM', 'pt_PT')` → "jun." (com ponto; confirmado no `intl` 0.20.3).
- `lib/data/` não importa nada de `lib/features/`.
- Testes do Painel: `test/painel_page_test.dart` e `test/painel_orcamento_test.dart`, soltos em `test/`. Os repositórios falsos devolvem `const []` em `compras`: sem base, a previsão não aparece e estes testes não mudam.

## Impacto (grafo e pesquisa)
- `lib/data/providers.dart` é partilhado: só ganha um provider novo; nenhum existente muda.
- `painel_page.dart`: `PainelPage` só é usada pelo router e pelos testes. `CompraResumo` é usado no Histórico: não muda.

## 1. Decisões (registadas na decisão `0028-previsao-fecho-mes.md`)
- **D1 · Entrada:** `calcularPrevisao(List<CompraResumo> compras, DateTime hoje, {int nMeses = 6})` → `PrevisaoFecho?`. Função pura, cêntimos inteiros, sem `DateTime.now()`. As compras com `esperaTalao` não contam.
- **D2 · Gasto atual:** soma das compras do mês de `hoje` com dia ≤ dia de `hoje`.
- **D3 · Meses de referência:** os `nMeses` meses completos anteriores ao de `hoje`, sem os de total 0 (podem não estar importados; não se vão buscar meses mais antigos para os substituir). Menos de 3 → `null`.
- **D4 · O que faltou em cada mês:** soma das compras desse mês com dia > dia de `hoje` **e** dia ≤ último dia do mês de `hoje` (Q1 C). No último dia do mês dá sempre 0, sem exceção no código.
- **D5 · Previsão:** gasto atual + mediana do que faltou. Número par de meses: média dos dois do meio, com meio cêntimo para cima.
- **D6 · Intervalo:** com 5 ou mais meses, tirar um valor menor e um maior; gasto atual + menor e + maior dos que ficam. Com 3 ou 4, usar todos.
- **D7 · Resultado:** `PrevisaoFecho` imutável: `previsaoCent`, `minCent`, `maxCent`, `nMeses`, `primeiroMes`, `ultimoMes` (dia 1 do primeiro e do último mês usados).
- **D8 · Orçamento:** `estadoPrevisao(PrevisaoFecho p, int orcamentoCent)` → enum `EstadoPrevisao { dentro, podePassar, devePassar }`: `dentro` se máximo ≤ orçamento; `podePassar` se previsão ≤ orçamento < máximo; `devePassar` se previsão > orçamento.
- **D9 · Provider:** `comprasPrevisaoProvider`, `FutureProvider.autoDispose<List<CompraResumo>>`, em `providers.dart`. Devolve as **compras**, e o widget faz a conta: assim `data/` não passa a importar `features/`. Observa `painelProvider((periodo: Periodo.esteMes, lojaId: null))` com `.select((p) => p.value)`:
  - sem valor, ou com `guardadoEm != null` (sem rede) → `const []`, sem pedir nada;
  - com dados frescos → `refazerQuandoVoltarARede(ref, …compras((periodo: Periodo.ultimos12Meses, lojaId: null)))`.

  Assim a previsão atualiza-se sempre com o Painel (puxar para atualizar, eliminar uma compra, a rede voltar), sem mexer no `onRefresh`.
- **D10 · Widget:** `PrevisaoFechoCartao({required DateTime hoje})`, um `Card` com o aspeto dos outros. A carregar pela primeira vez, com erro ou sem base: `SizedBox.shrink()`. Ao atualizar o Painel com rede, a previsão fica no ecrã até chegar a nova (`skipLoadingOnReload`; correção da revisão); se a atualização falhar ou vier da cache, sai. A margem de 16 por baixo faz parte do widget, para não ficar um espaço vazio.
- **D11 · Textos:**
  1. "Previsão para o fim de dezembro: ≈ 262,50 €" (valor a negrito);
  2. "Normalmente entre 235,00 € e 300,00 € · com base em 6 meses (jun.–nov.)"; se mínimo = máximo, só "Com base em 6 meses (jun.–nov.)";
  3. só com orçamento total: ícone e texto.
     - `dentro`: `Icons.check_circle_outline`, `CoresCabaz.ok`, "Deve ficar dentro do orçamento";
     - `podePassar`: `Icons.warning_amber`, `colorScheme.tertiary`, "Pode passar o orçamento";
     - `devePassar`: `Icons.error_outline`, `colorScheme.error`, "Deve passar o orçamento em ≈ 12,50 €" (previsão − orçamento).
- **D12 · Acessibilidade:** um só nó `Semantics(container: true, excludeSemantics: true, label: …)`: "Previsão para o fim de dezembro, cerca de 262,50 euros, normalmente entre 235,00 euros e 300,00 euros, com base em 6 meses. Deve ficar dentro do orçamento." (sem "≈" nem "€"; no `devePassar`, "em cerca de 12,50 euros"). Valores com algarismos tabulares. Sem `FittedBox`, `maxLines` nem `ellipsis` (decisão 0016).

## 2. Pergunta respondida (2026-12-22: C na Q1)
**Q1 · O último dia do mês.** A regra inicial ("dia > min(dia de hoje, último dia do mês de referência)") contava dias que o mês atual não tem: a 30 de novembro, uma compra de 31 de outubro ainda era "faltou".
- **Opção C (escolhida pelo utilizador)** — Contar só as compras com dia > dia de hoje **e** dia ≤ último dia do mês atual. No último dia do mês dá sempre 0, sem exceção, e a véspera de um mês curto também fica certa.
- Opção A (rejeitada) — Regra inicial, com a exceção de o que faltou ser 0 no último dia do mês. Na véspera de um mês curto ainda contava os dias a mais.
- Opção B (rejeitada) — Regra inicial à letra. No último dia de um mês curto ainda previa compras num mês que acabou.

## 3. Blocos

### A · Lógica, provider e cartão [x]
**Ficheiros:**
- novo `lib/features/painel/previsao_logica.dart` (D1 a D8);
- novo `lib/features/painel/previsao_fecho.dart` (D10 a D12);
- `lib/data/providers.dart` (D9, a seguir a `painelProvider`);
- `lib/features/painel/painel_page.dart` (o import e `PrevisaoFechoCartao(hoje: DateTime.now())` dentro de `if (_comOrcamento)`, antes do `OrcamentoCartao`; mais nada);
- novos `test/painel/previsao_logica_test.dart` e `test/painel/previsao_fecho_test.dart`;
- `docs/architecture/mapa.md` (ficheiros e provider novos), `docs/ESTADO.md` e este plano (marcar o bloco).

**Tarefas:**
1. Escrever `previsao_logica_test.dart` e mostrar no relatório que falha antes da implementação:
   - **exemplo completo:** hoje 22/12; gasto até hoje 180,00 €; faltou de junho a novembro 30,00 / 120,00 / 75,00 / 210,00 / 55,00 / 90,00 € → previsão 262,50 €, de 235,00 € a 300,00 €, 6 meses, junho a novembro;
   - **dias:** hoje = dia 31 com referências de 28, 30 e 31 dias → faltou 0 (fevereiro conta inteiro); hoje a meio de janeiro → referências de julho a dezembro do ano anterior; uma compra de um mês de referência no mesmo dia do mês que `hoje` não conta como "faltou";
   - **meses curtos (Q1 C):** hoje = 29/11 e hoje = 30/11, com uma compra a 31/10 → não conta; hoje = 27/02 e hoje = 28/02 (ano não bissexto), com compras nos dias 29 a 31 dos meses de referência → não contam; a 27/02, uma compra no dia 28 de um mês de referência conta; a 30/11 e a 28/02, previsão = mínimo = máximo = gasto atual;
   - **mediana:** número ímpar de meses; número par; par com meio cêntimo (60,01 e 90,00 → 75,01);
   - **intervalo:** com 3 e 4 meses usa todos; com 5 e 6 corta um de cada lado; com valores repetidos corta só um;
   - **base:** mês com total 0 excluído; mês só com compras `esperaTalao` excluído; 2 meses → `null`; mês com compras mas nada depois do dia de `hoje` conta com 0;
   - **não contam:** `esperaTalao`; compras do mês atual depois de `hoje`; compras com mais de 6 meses;
   - **orçamento:** com o exemplo, 300,00 → `dentro`; 299,99 e 262,50 → `podePassar`; 262,49 → `devePassar`.
2. Implementar `previsao_logica.dart`.
3. Provider (D9) e widget (D10 a D12); inserir no Painel.
4. `previsao_fecho_test.dart`:
   - no `PrevisaoFechoCartao` com `hoje` fixo: as linhas 1 e 2; as três frases do orçamento com o ícone; sem orçamento total (nenhum, ou só por categoria) não há linha 3; o nó de semântica com a frase completa; claro e escuro; 360 px com `TextScaler.linear(2)` sem overflow;
   - na `PainelPage`, com datas relativas a hoje: aparece com "Este mês" e "Todas as lojas", acima do Orçamento; desaparece com outro período e com uma loja;
   - sem base e com `compras` a lançar `ErroDados`: não aparece e o resto do Painel fica igual, sem mensagem de erro;
   - Painel com `guardadoEm` preenchido: não aparece e `compras` não é chamado;
   - invalidar o `painelProvider` volta a pedir as compras.
5. Correr a verificação, atualizar a documentação e escrever o relatório.

**Critérios de aceitação:**
- os testes da lógica falhavam antes e passam depois; os testes que já existiam passam sem mudanças;
- a previsão só aparece com "Este mês", "Todas as lojas", rede e 3 ou mais meses de base;
- estado do orçamento em texto e ícone;
- `HeroiPainel` e `OrcamentoCartao` sem alterações;
- só mudaram os ficheiros da lista; `dart format`, `flutter analyze` e `flutter test` passam sem avisos;
- nenhum valor real em ficheiros do repositório.

### B · Revisão e portão [x]
**Revisor e utilizador.**
1. Revisor: diff completo, os três comandos, `flutter build web` e APK release. Refaz a conta com SQL só de leitura no dia da revisão, compara-a com o Painel e mostra-a **só na conversa**.
2. **Feito a 2026-12-23** (build web release servido em `localhost`; valores iguais aos do SQL). Correção feita: o "≈" ficava sozinho no fim da linha em ecrã de telemóvel; passou a ter um espaço que não parte a linha (`\u00A0`), com os testes ajustados. Web (`flutter run -d chrome`): claro e escuro, abaixo e acima de 800 px, letra grande; mudar o período e a loja e confirmar que desaparece.
3. Utilizador, no telemóvel (APK por cima, `adb install -r`): ver a previsão; em modo avião, abrir o Painel e confirmar que mostra os dados guardados sem a previsão e sem erro novo; voltar a ligar a rede e confirmar que reaparece. Confirmar o portão; só depois o push.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro e `docs/ESTADO.md`; depois só os ficheiros indicados. `graphify explain`/`query` antes de pesquisar.
- Proibido alterar ficheiros fora da lista, salvo se indispensável para os critérios de aceitação (justificar no relatório).
- Não mudar as decisões da secção 1. Não mexer em `HeroiPainel`, `OrcamentoCartao` nem no aspeto do resto do Painel.
- Proibido: pacotes, migrações, RPC ou permissões novas; `git commit`/`push`/`reset`; mudar de branch; qualquer comando com `-d <telemóvel>`; SQL no servidor.
- Não inventar APIs. Se o código não bater certo com este plano, PARAR e registar.

## 5. Verificação
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 6. Relatório obrigatório
Escrever `docs/planning/fase-32-A-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros criados e alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada, incluindo a falha dos testes antes da implementação;
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs vistos fora do âmbito (só listar).

Sem valores reais: a comparação com os dados reais é do revisor e fica na conversa.
