# Roteiro · melhorias de aspeto, solidez e funções (dezembro de 2026)

**Estado:** proposto a 2026-12-22 (main `7e8e5e7`). Nada daqui está implementado nem aprovado. Auditoria feita pelo Claude a pedido do utilizador.

**Complementa** o [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md), que continua a valer para as Fases 28 e 29. Este ficheiro não reabre nenhuma decisão de `docs/decisions/`.

## 0. Instruções para o Opus (ler primeiro)

Este ficheiro é a matéria-prima para um plano. **Não autoriza alterações ao código.**

1. Segue o "Por onde começar" do `AGENTS.md`: `docs/ESTADO.md`, depois este ficheiro, depois o graphify.
2. Volta a verificar no código cada item que fores planear. Os números de linha são do commit acima; procura pelo nome do símbolo.
3. Coloca ao utilizador as perguntas da secção 6 que bloqueiem a fase seguinte.
4. Escreve cada fase em `docs/planning/fase-N.md`, no formato das anteriores. **Os números 28 e 29 estão reservados** no roteiro SuperSave; o primeiro livre é o 32.
5. O repositório é público: nada de ids, chaves nem valores reais nos planos.

**Legenda da prova:** **Confirmado** = lido no código. **Hipótese** = provável, falta reproduzir. **Proposta** = ideia por aprovar.

Os testes Flutter não foram executados nesta auditoria e nada foi visto a correr.

## 1. Avaliação e ordem recomendada

É a mais madura das três apps analisadas: 71 ficheiros de teste, sincronização documentada, decisões registadas e chave de release própria. Não encontrei erros graves. O que falta é acabamento e a função da prateleira.

| Ordem | Fase proposta | Itens | Migração | Pacote |
|---|---|---|---|---|
| 1 | **32 · Acabamentos** | C1, V1, V2, V3 | Não | Não; talvez retire um |
| 2 | **28 · Preço visto na prateleira** (já no roteiro SuperSave) | F1, V4 | Não na origem A | A confirmar |
| 3 | **33 · A este ritmo** | F2 | Não | Não |
| 4 | **29 · O meu cabaz** (já no roteiro SuperSave) | F3 | Sim | Não |
| — | Decisões soltas | C2, C3 | Não | Não |

A Fase 32 vem primeiro por ser curta, sem servidor e visível no dia a dia. Pode trocar com a 28 se o utilizador preferir a função nova.

## 2. Correções

### C1 · As letras dependem da rede na primeira abertura
- **Confirmado:** `construirTema` (`lib/core/tema.dart:343-346`) pede a Instrument Sans e a Bricolage Grotesque ao `google_fonts`. O `pubspec.yaml` não tem secção `fonts:`.
- **Confirmado:** o único ficheiro de letra na app é `assets/fonts/InstrumentSans.ttf`, usado só para gerar PDF (`lista_page.dart:124`, `importar_exportar_page.dart:786`). A Bricolage Grotesque não está incluída.
- **Risco:** numa instalação nova sem rede, os títulos aparecem com a letra do sistema.
- **Correção mínima:** incluir as duas famílias nos assets, declará-las em `fonts:` e usar `fontFamily` diretamente. Se o `google_fonts` ficar sem uso, retirá-lo.
- **Atenção:** o `pubspec.yaml` é peça partilhada, por isso a fase tem de o nomear. Guardar as licenças OFL. Ver o peso final do APK e da web.
- **Aceitação:** abertura em modo de avião depois de limpar a cache da web, com as letras certas; os testes de tema continuam a passar.

### C2 · Cópia automática do Android
- **Confirmado:** o `AndroidManifest.xml` não define `allowBackup` nem regras de extração, por isso vale o valor por omissão do Android, que é permitir.
- **Hipótese:** ao reinstalar ou trocar de telemóvel, o Android pode repor uma cache antiga, com cursores e fila de sincronização desatualizados.
- **Proposta:** excluir a base local da cópia, já que a verdade está no servidor. Confirmar primeiro o que acontece às alterações ainda por enviar.
- **Ver:** Q1.

### C3 · "Leaked Password Protection"
- Está em "Pendentes sem fase" no `ESTADO.md`. Segundo a documentação do Supabase, só existe a partir do plano Pro. Num projeto gratuito não se pode ligar, e o pendente pode ser fechado com essa nota.

## 3. Funções

### F1 · Preço visto na prateleira (Fase 28)
- As decisões e as fotografias estão no roteiro SuperSave. Conclusão que já lá está: ler o código **da embalagem** funciona nas cinco lojas; o da etiqueta não.
- **O que falta antes do plano:** confirmar que `google_mlkit_barcode_scanning` partilha a versão do `google_mlkit_commons` com o `google_mlkit_text_recognition` 0.17.1. A pesquisa não chegou para confirmar. Verificar com `flutter pub add --dry-run`, sem alterar o `pubspec.yaml`.
- **Fluxo proposto, a uma mão:** ler o código → artigo reconhecido → escrever o preço no teclado numérico → ver logo a resposta ("o mais baixo em 6 meses", "+N %"). Sem rede tem de funcionar igual.
- **Reaproveitar:** a escala €/kg, €/L e unidade da decisão 0018 e a comparação da decisão 0023.

### F2 · "A este ritmo, acabas o mês em…"
- **Confirmado:** não existe nenhuma projeção em `lib/`. O `HeroiPainel` mostra o gasto e quanto falta para o orçamento.
- **Proposta:** uma linha junto ao anel do orçamento com o total previsto no fim do mês.
- **Cuidado com o método:** as compras vêm em blocos, por isso uma regra de três nos primeiros dias engana. Mostrar só com dados suficientes e dizer sempre que é uma estimativa.
- **Forma:** função pura em `lib/domain/orcamento.dart`, com testes para mês vazio, uma só compra grande, último dia do mês e orçamento ultrapassado.
- **Ver:** Q2.

### F3 · O meu cabaz (Fase 29)
- Inflação pessoal sobre os artigos habituais. Mantém-se depois da 28, pela razão já escrita no roteiro SuperSave: precisa de mais preços por mês.

### F4 · Preços do Open Food Facts (só experiência)
- **Facto:** o projeto Open Prices tem uma base aberta de preços por código de barras, com API e dados sob licença ODbL.
- **Não confirmado:** a cobertura em Portugal. Antes de qualquer plano, consultar à mão 20 códigos de artigos habituais. Com menos de 5 resultados recentes, abandonar.

## 4. Aspeto

**Princípio:** o "Herói com cor" (0016) e a leitura confortável (0022) estão bem resolvidos e testados. Evoluir, não substituir.

### V1 · Esqueletos em vez de círculos
- **Confirmado:** o indicador circular é a única espera em `folha_sugestao`, `folha_texto_lista`, `lista_page`, `comparar_page`, `folha_detalhe`, `painel_page`, `artigos_page`, `historico_page` e `detalhe_compra`.
- **Proposta:** um só componente de esqueleto em `lib/core/`, com a forma do conteúdo, primeiro no Painel, na Lista e no Histórico. Sem pacote novo. Manter os círculos em esperas curtas dentro de botões.
- **Aceitação:** sem saltos quando os dados chegam; parado com as animações desligadas; um só anúncio para o TalkBack.

### V2 · Anel do orçamento e total com movimento
- **Confirmado:** o `AnelOrcamento` salta diretamente para o valor. A única animação própria encontrada é a do botão flutuante que se esconde ao rolar (`shell.dart:456`).
- **Proposta:** animar o anel e o total quando o valor muda, uma vez, até meio segundo. Respeitar `MediaQuery.disableAnimationsOf`.

### V3 · Vibração ao marcar um artigo
- **Confirmado:** não há nenhum uso de `HapticFeedback`.
- **Proposta:** uma vibração leve ao marcar um artigo no modo Supermercado e outra ao concluir a compra. Nunca ao rolar.

### V4 · Etiqueta de preço como imagem de marca
- **Proposta:** um componente com a forma de uma etiqueta de prateleira: faixa com a cor da loja (`corDaLoja`), nome, preço grande, preço por kg ou litro e a posição no histórico. Usar na Fase 28 e depois em "Ver artigo" e em Comparar.
- **Regras:** algarismos tabulares, estado com ícone e texto, nunca só cor, e o texto não encolhe.

### Vidro (liquid glass)
- **Não recomendado aqui.** A app usa-se de pé, com pressa e luz forte, e o contraste já foi trabalhado em três decisões. O ganho seria decorativo.

## 5. Não fazer
- Reabrir a paleta, a barra inferior ou os menus já decididos.
- Ler o preço da etiqueta por OCR no primeiro passo da Fase 28.
- Copiar código de projetos AGPL ou GPL (KitchenOwl, por exemplo): servem só de inspiração.
- Correr qualquer comando no telemóvel fora do procedimento do `AGENTS.md`.

## 6. Perguntas ao utilizador

- **Q1 · Cópia automática do Android**
  - Opção A — excluir a base local. Vantagem: nunca se repõe uma cache antiga. Desvantagem: alterações por enviar perdem-se se o telemóvel se perder.
  - Opção B — deixar como está. Vantagem: nada muda. Desvantagem: comportamento por testar numa reinstalação.
  - Recomendação: A, depois de reproduzir o caso com um APK `.prova`.
- **Q2 · Como prever o fim do mês**
  - Opção A — proporcional aos dias. Vantagem: simples e fácil de explicar. Desvantagem: engana no início do mês e com compras grandes.
  - Opção B — comparar com a parte do mês que já costuma estar gasta neste dia, pelos meses anteriores. Vantagem: respeita o teu ritmo real. Desvantagem: precisa de histórico e de mais testes.
  - Recomendação: B, com pelo menos 3 meses completos; sem isso, não mostrar previsão.
- **Q3 · Por onde começar**
  - Opção A — Fase 32 (acabamentos). Vantagem: curta e sem risco. Desvantagem: não traz função nova.
  - Opção B — Fase 28 (prateleira). Vantagem: a função com mais valor. Desvantagem: mais longa e com um pacote por confirmar.
  - Recomendação: A e logo a seguir B.

## 7. O que não foi verificado
- Aspeto real dos ecrãs em claro e escuro, abaixo e acima de 800 px.
- Comportamento da cópia automática do Android numa reinstalação.
- Compatibilidade do leitor de códigos de barras e cobertura do Open Prices em Portugal.

## 8. Fontes
- [Palavras-passe no Supabase Auth](https://supabase.com/docs/guides/auth/password-security)
- [google_mlkit_barcode_scanning](https://pub.dev/packages/google_mlkit_barcode_scanning)
- [Open Prices](https://openfoodfacts.github.io/open-prices/) e [licença dos dados](https://wiki.openfoodfacts.org/Prices)
- Inspiração: [Grocy](https://grocy.info/) (histórico de preços por loja) e [KitchenOwl](https://github.com/TomBursch/kitchenowl) (AGPL-3.0)
