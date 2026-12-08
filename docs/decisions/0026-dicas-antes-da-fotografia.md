# 0026 · Dicas antes da fotografia

**Estado:** aprovada a 2026-12-08 (Fase 31; plano em `planning/fase-31.md`, com A em Q1 e Q2). Ideia 3 do `planning/roteiro-ideias-supersave.md`, versão leve. Sem migração, sem RPC, sem pacotes e sem permissões.

## Contexto
A câmara abria logo, sem orientação (`_tirarFotografia` chamava `seletorFotosProvider.camera()`), embora a legibilidade do talão para o OCR dependa da fotografia. As fotografias da galeria já estão tiradas: as dicas só interessam antes de fotografar.

## Decisões

- **D1 · Quando aparecem.** Em `_tirarFotografia`, antes de `camera()`, se o utilizador ainda não escolheu "Não mostrar outra vez". Na galeria, nunca.
- **D2 · O diálogo** (`AlertDialog` com `scrollable: true`, para caber com o telemóvel deitado e o texto grande; alinhado à esquerda):
  - título "Antes de fotografar o talão";
  - 5 dicas, cada uma com um ícone decorativo e uma frase:
    1. "Estica o talão numa mesa, sobre um fundo escuro."
    2. "Usa boa luz, sem sombras. Se o papel brilhar, desliga o flash."
    3. "Segura o telemóvel por cima do talão, direito, sem o inclinar."
    4. "Apanha o talão inteiro, do nome da loja até ao total."
    5. "Talão comprido: afasta o telemóvel até caber inteiro, mas a letra tem de se ler."
  - `CheckboxListTile` "Não mostrar outra vez" (desmarcada);
  - botões "Cancelar" e "Abrir a câmara" (`FilledButton`).
  - "Cancelar" (ou fechar o diálogo) não abre a câmara. "Abrir a câmara" grava a escolha da caixa (só se estiver marcada) e abre a câmara.
- **D3 · Onde se guarda.** Tabela `estado`, chave `dicas_fotografia`, valor `nao_mostrar`. Acesso por `dicasFotografiaProvider` em `lib/features/importar_exportar/dicas_fotografia.dart`, com `mostrar` e `naoMostrar`; por omissão usa `baseLocalProvider.lerEstado`/`gravarEstado`. Os testes substituem o provider.
- **D4 · Voltar a ver.** `TextButton.icon` "Dicas para a fotografia" (ícone `Icons.lightbulb_outline`) no mesmo `Wrap` dos botões "Tirar fotografia" e "Escolher da galeria". Abre o mesmo diálogo só para ler: sem a caixa, com um só botão "Fechar"; não abre a câmara nem muda a escolha guardada.
- **D5 · Acessibilidade.** Os ícones das dicas são decorativos (`ExcludeSemantics`); cada dica é um `Text` normal; áreas de toque ≥ 48 px (o tema usa `MaterialTapTargetSize.padded`); o texto nunca encolhe (decisão 0016).

## Respostas às perguntas (2026-12-08: A em Q1 e Q2)

**Q1 · Recorte automático do talão:** **A** — só as dicas nesta fase. O recorte com `google_mlkit_document_scanner` fica em `planning/notas.md`, por medir depois de ver se as dicas chegam; não confirmei a compatibilidade com o `google_mlkit_commons` do `google_mlkit_text_recognition` 0.17.1.

**Q2 · Quantas vezes aparecem:** **A** — até se marcar "Não mostrar outra vez", com "Dicas para a fotografia" para as voltar a ver. Mais um botão no ecrã, mas não atrasa quem já sabe.

## Implementação
- `lib/features/importar_exportar/dicas_fotografia.dart`: o provider da D3, `confirmarDicasFotografia` (devolve true se a câmara deve abrir) e `mostrarDicasFotografia` (D4), com um só diálogo para os dois casos.
- `lib/features/importar_exportar/importar_exportar_page.dart`: `_tirarFotografia` chama `confirmarDicasFotografia` e só depois `camera()`, com `mounted` verificado depois de cada `await`; o botão da D4 fica no `Wrap` de `OQue.fotos`.
- O atalho "Fotografar talão" passa pelo mesmo `_tirarFotografia`, por isso também mostra as dicas.

## Testes
`test/importar_fotos_test.dart`: o helper `abrir` ganha `dicasVistas` (por omissão true, para os testes antigos não mudarem) e `naoMostrar`; testes novos para o diálogo antes da câmara, "Cancelar", "Não mostrar outra vez", o atalho, o botão de releitura (5 dicas, sem caixa, "Fechar") e o diálogo deitado (640×360) com letra ×2 sem transbordos.
