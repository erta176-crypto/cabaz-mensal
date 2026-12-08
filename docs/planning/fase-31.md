# Fase 31 · Dicas antes de fotografar o talão

**Estado:** CONCLUÍDA a 2026-12-08 (portão confirmado pelo utilizador). Aprovada a 2026-12-08. Respostas do utilizador: **A em Q1 e Q2** (secção 2). Ideia 3 do [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md), versão leve. Blocos A → B, um por conversa. **Sem migração, sem RPC, sem pacotes e sem permissões.**

**Executor:** DeepSeek V4.1 Flash (A). Se falhar a revisão, repete-se com GLM 5.3. **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Objetivo:** antes de a câmara abrir para um talão, mostrar 5 dicas curtas para a fotografia sair legível para o OCR, com "Não mostrar outra vez" e uma forma de as voltar a ver.

## Pré-requisito 0
Nenhum.

## 0. O que existe (confirmado a 2026-12-08, main `443ec78`)
- A câmara abre logo, sem orientação: `_tirarFotografia()` em `lib/features/importar_exportar/importar_exportar_page.dart:292-293` chama `ref.read(seletorFotosProvider).camera()`.
- Há dois caminhos até lá, e ambos passam por `_tirarFotografia`:
  - o botão "Tirar fotografia" (`importar_exportar_page.dart:981-985`, no `Wrap` de `_oQue == OQue.fotos`);
  - o atalho "Fotografar talão" do "+" e do menu (`lib/features/shell/shell.dart:197-200`), que abre `/importar?tipo=camera` e chama `_tirarFotografia` num `addPostFrameCallback` (`importar_exportar_page.dart:195-209`).
- A galeria (`_escolherFotografias`) escolhe fotografias já tiradas: as dicas não se aplicam.
- Cada fotografia é um talão (`lib/import/taloes/ler_fotos.dart`; teste "duas fotografias com o mesmo nome dão dois talões"): um talão comprido **não** se pode dividir em duas fotografias.
- Preferências só deste aparelho: tabela `estado` com `lerEstado(chave)`/`gravarEstado(chave, valor)` em `lib/data/local/base_local.dart:213-217`, usada pelo tema e pelo espaço do texto através do `baseLocalProvider` (`lib/data/providers.dart`).
- Os testes de `test/importar_fotos_test.dart` **não** substituem o `baseLocalProvider`; substituem o `seletorFotosProvider` (`:107-113`). O teste "Fotografar talão: Talões (fotografia) e abre a câmara" (`:229-236`) espera `pedidos == ['camera']`. Ler o `baseLocalProvider` diretamente no ecrã partiria estes testes; por isso a leitura vai num provider próprio que os testes substituem (D3).

## 1. Decisões (registar numa decisão nova `0026-dicas-antes-da-fotografia.md`)

- **D1 · Quando aparecem:** em `_tirarFotografia`, antes de `camera()`, se o utilizador ainda não escolheu "Não mostrar outra vez". Na galeria, nunca.
- **D2 · O diálogo** (`AlertDialog` com `scrollable: true`, para caber com o telemóvel deitado e o texto grande; alinhado à esquerda):
  - título "Antes de fotografar o talão";
  - 5 dicas, cada uma com um ícone e uma frase:
    1. "Estica o talão numa mesa, sobre um fundo escuro."
    2. "Usa boa luz, sem sombras. Se o papel brilhar, desliga o flash."
    3. "Segura o telemóvel por cima do talão, direito, sem o inclinar."
    4. "Apanha o talão inteiro, do nome da loja até ao total."
    5. "Talão comprido: afasta o telemóvel até caber inteiro, mas a letra tem de se ler."
  - `CheckboxListTile` "Não mostrar outra vez" (desmarcada);
  - botões "Cancelar" e "Abrir a câmara" (`FilledButton`).
  - "Cancelar" (ou fechar o diálogo) não abre a câmara. "Abrir a câmara" grava a escolha da caixa (só se estiver marcada) e abre a câmara.
- **D3 · Onde se guarda:** tabela `estado`, chave `dicas_fotografia`, valor `nao_mostrar`. Acesso por um provider novo no ficheiro das dicas:
  `final dicasFotografiaProvider = Provider<({Future<bool> Function() mostrar, Future<void> Function() naoMostrar})>(...)`, que por omissão usa `ref.read(baseLocalProvider).lerEstado/gravarEstado`. Os testes substituem-no.
- **D4 · Voltar a ver:** `TextButton.icon` "Dicas para a fotografia" (ícone `Icons.lightbulb_outline`) no mesmo `Wrap` dos botões "Tirar fotografia" e "Escolher da galeria". Abre o mesmo diálogo só para ler: sem a caixa, com um só botão "Fechar"; não abre a câmara nem muda a escolha guardada.
- **D5 · Acessibilidade:** os ícones das dicas são decorativos (`ExcludeSemantics`); cada dica é um `Text` normal; áreas de toque ≥ 48 px; o texto nunca encolhe (decisão 0016).

## 2. Perguntas respondidas (2026-12-08: A em Q1 e Q2)
As decisões D1 a D5 já seguem as respostas A. O executor não as muda.

**Q1 · Recorte automático do talão**
- Opção A — Só as dicas nesta fase (D1 a D5). Vantagem: sem pacote, sem risco no OCR que já funciona, pequeno. Desvantagem: a fotografia continua sem recorte nem correção da perspetiva.
- Opção B — Juntar também o recorte com `google_mlkit_document_scanner`. Vantagem: talão recortado e direito. Desvantagem: pacote nativo novo, sem web, e não confirmei que é compatível com o `google_mlkit_commons` do `google_mlkit_text_recognition` 0.17.1; seria uma fase à parte (GLM 5.3) depois de o confirmar.
- **Recomendação: A.** O recorte fica em `notas.md` como ideia, para medir primeiro se as dicas chegam.

**Q2 · Quantas vezes aparecem**
- Opção A — Até se marcar "Não mostrar outra vez", e com o botão "Dicas para a fotografia" para as voltar a ver (D1 a D4). Vantagem: ajuda nas primeiras vezes e depois não atrasa. Desvantagem: mais um botão no ecrã.
- Opção B — Sempre, antes de cada fotografia, sem caixa. Vantagem: mais simples. Desvantagem: um toque a mais em cada talão, para sempre.
- **Recomendação: A.**

## 3. Blocos

### A · Dicas antes da câmara [x]
**Modelo:** DeepSeek V4.1 Flash — 1 ficheiro novo de UI, 1 ecrã e os seus testes; sem peças partilhadas (o `providers.dart` não muda).

**Ficheiros:**
- novo `lib/features/importar_exportar/dicas_fotografia.dart` (provider da D3, diálogo da D2 e versão só de leitura da D4);
- `lib/features/importar_exportar/importar_exportar_page.dart` (`_tirarFotografia` e o botão da D4);
- `test/importar_fotos_test.dart`;
- novo `docs/decisions/0026-dicas-antes-da-fotografia.md`;
- `docs/architecture/mapa.md` (o ficheiro novo);
- `docs/planning/notas.md` (Q1: recorte automático por medir);
- `docs/planning/fase-31.md` (marcar o bloco).

**Tarefas:**
1. **Primeiro os testes que falham** (`test/importar_fotos_test.dart`):
   - no helper `abrir` (linha 78), parâmetro opcional novo `bool dicasVistas = true` e uma lista `naoMostrar` para contar as gravações; substituir `dicasFotografiaProvider` com `mostrar: () async => !dicasVistas`. Por omissão, os testes que já existem ficam como hoje (a câmara abre logo) e **não mudam**;
   - teste novo: `dicasVistas: false`, tocar "Tirar fotografia" → aparece "Antes de fotografar o talão" e `pedidos` está vazio; "Abrir a câmara" → `pedidos == ['camera']` e nada gravado;
   - teste novo: `dicasVistas: false`, "Cancelar" → `pedidos` vazio;
   - teste novo: `dicasVistas: false`, marcar "Não mostrar outra vez" e "Abrir a câmara" → `naoMostrar` chamado uma vez e `pedidos == ['camera']`;
   - teste novo: atalho `AtalhoImportar.camera` com `dicasVistas: false` → aparece o diálogo antes da câmara;
   - teste novo: "Dicas para a fotografia" mostra as 5 dicas e "Fechar", sem a caixa, e `pedidos` fica vazio;
   - teste novo: com 360 × 640 deitado (640 × 360) e `textScaler: TextScaler.linear(2)`, o diálogo não dá overflow;
   - correr e mostrar no relatório que os testes novos falham antes da alteração.
2. `dicas_fotografia.dart`: o provider da D3; `Future<bool> confirmarDicasFotografia(BuildContext context, WidgetRef ref)` que devolve true se a câmara deve abrir (já vistas, ou "Abrir a câmara"); `Future<void> mostrarDicasFotografia(BuildContext context)` para a D4. Textos exatamente como na D2.
3. `importar_exportar_page.dart`: `_tirarFotografia` chama `confirmarDicasFotografia` e só depois `camera()`; verificar `mounted` depois de cada `await`. O botão da D4 no `Wrap`, só quando `_oQue == OQue.fotos`.
4. Correr todos os testes. Se algum outro teste que passa pela câmara falhar (ex.: `test/importar_gravacao_test.dart:123`), PARAR e registar no relatório antes de mexer.
5. Decisão 0026, `mapa.md` e a linha do recorte em `notas.md`.

**Critérios de aceitação:** os testes novos falhavam antes e passam depois; os testes que já existem passam sem mudanças (só o helper `abrir` ganha o parâmetro); só os ficheiros da lista mudaram; os três comandos passam sem avisos.

### B · Revisão e portão [x]
**Revisor e utilizador.**
1. Revisor: diff, os três comandos, build do APK release (a fotografia de talões só existe no Android), `adb install -r` por cima (confirmar antes e depois que `pt.cabazmensal.app` está instalado).
2. Utilizador: no telemóvel, "+" → "Fotografar talão": ver as dicas, "Cancelar", voltar, "Abrir a câmara" e fotografar um talão; marcar "Não mostrar outra vez" e confirmar que da vez seguinte a câmara abre logo; "Dicas para a fotografia" mostra-as outra vez. Confirmar o portão.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro (secções 0, 1 e o bloco atual) e `docs/ESTADO.md`; depois só os ficheiros e as linhas indicados. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco atual e só nos ficheiros listados. Proibido alterar ficheiros fora da lista, salvo se for indispensável para os critérios de aceitação (justificar no relatório). Não alterar `providers.dart`, `base_local.dart` nem `shell.dart`.
- Não mudar D1 a D5 nem as respostas Q1 e Q2.
- Proibido: pacotes novos, mudanças no `pubspec.yaml`, migrações, `git commit`/`push`/`reset`, mudar de branch, qualquer comando com `-d <telemóvel>`, ids ou valores reais do utilizador no repositório.
- Não inventar APIs. Se um símbolo, campo ou linha não estiver como este plano diz, PARAR e registar.

## 5. Verificação
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 6. Relatório obrigatório
Escrever `docs/planning/fase-31-a-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada (não resumir "passou"), incluindo a falha dos testes novos antes da alteração;
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs encontrados fora do âmbito (não corrigir, só registar).
