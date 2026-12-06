# Sincronização

A app funciona sem rede. Toda a escrita passa pela cache local (drift) e por uma fila; a fila é enviada ao Supabase quando há ligação.

## Escrita (`lib/data/sync/escrita.dart`)
- Grava na cache e põe a operação na fila `pendentes`.
- Criar envia a linha completa; editar envia só as colunas alteradas.

## Envio e receção (`lib/data/sync/sincronizador.dart`)
- Envio por ordem, com espera crescente entre tentativas.
- Erros (`classificarErro`, `ErroSync`): permanente (o servidor recusa: RLS, chave repetida, sessão inválida) → a alteração fica com erro e a fila anda; transitório do servidor (5xx, timeout do Postgres) → conta uma tentativa e, à 20.ª, fica com erro; sem rede (`semRede`: o pedido não chegou ou a resposta perdeu-se, incluindo a renovação da sessão) → não conta tentativa e nunca fica com erro (Fase 11, D1). "Tentar agora" (`SyncRepository.tentarDeNovo`) limpa `erro` e `tentativas` de toda a fila e sincroniza; o que o servidor voltar a recusar fica outra vez com erro (Fase 11, T1b).
- Receção por `atualizado_em`, com margem de 5 min.
- O cursor da receção nunca fica atrás de `agora()` do servidor menos a margem.

## Regras
- `itens_lista` e `aliases` sincronizam pela chave natural.
- `orcamentos` sincroniza pelo `id`, que é determinístico (uuid v5 de utilizador, mês e categoria; decisão 0009): dois aparelhos que criam o mesmo orçamento sem rede geram o mesmo id e o upsert junta-os.
- Eliminar marca `apagado_em`. Voltar a criar algo apagado reativa a mesma linha (mesmo id), nunca cria uma linha nova.
- Índices únicos sempre completos.
- Nomes de categoria: o repositório compara sem espaços nas pontas, maiúsculas e acentos, contra todas as categorias, incluindo as eliminadas (o índice `categorias_user_id_nome_key` inclui-as). Um nome repetido nunca vai para a fila: lança `ErroNomeRepetido` e a UI oferece juntar (`juntar`: reativa o destino, move os artigos, elimina a origem). Fase 13.
- Chave repetida vinda do servidor (23505): erro permanente com mensagem legível; a alteração fica com erro até ser descartada ou tentada de novo.
- `preferencias.reiniciado_em` manda limpar a cache (`limparCache`: registos, cursores `cursor:%` e painéis guardados `painel:%`).
- `recarregarTudo` (depois de uma importação) só limpa os cursores `cursor:%`: puxa tudo outra vez sem apagar a cache nem os painéis guardados. Com `descartarPendentes` ("Apagar todos os dados"), apaga a fila e a cache antes (Fase 25).
- Vence a última escrita a chegar ao servidor.
- Compras e linhas não estão na fila nem na cache (só no servidor). Eliminar um talão marca `compras.apagado_em` diretamente no servidor (só com rede; "Anular" volta a pôr `null`); as linhas seguem a compra. As RPCs, a vista `resumo_por_loja` e as leituras da app ignoram as eliminadas (Fase 15).
- Compras da Lista à espera do talão (`compras.espera_talao`; Fase 18, decisão 0017): "Concluir compra" vai pela fila com o campo no payload (sem ele, o servidor assume `false`) e grava os preços com `origem = 'lista'`, no servidor e na cache. O `painel`, o `artigos_do_painel` e o `resumo_por_loja` não as contam; o `historico_compras` devolve-as. "Contar sem talão" / "Esperar pelo talão" muda o campo diretamente no servidor (só com rede). Ao importar o talão, o `importar_lote` recebe `substitui` e, na mesma transação, marca `apagado_em` nessas compras `lista` e nos preços `lista` da mesma loja e data dos seus artigos; a cache recebe-os pela sincronização.
- Tamanhos das embalagens (`artigos.embalagens`; Fase 18, decisão 0018): `definirEmbalagem` lê o mapa da cache, muda uma chave e envia a coluna inteira pela fila (vence a última escrita). `Artigo.toMap` não a leva, por isso editar o artigo não a toca, e o upsert do `importar_lote` também não. `registos_preco.texto` vem das importações (talões, CSV/XLSX e cópia JSON); os registos criados à mão ou pela Lista não têm texto.
- `importar_lote` não grava um preço igual a um preço ativo que já existe (mesmo artigo, loja, data, valor e origem), nem duas vezes o mesmo preço no mesmo lote (Fase 26).
- sugestao_lista é uma RPC só de leitura e só com rede (Fase 19, decisão 0019).
- produtos_online_atuais é uma RPC só de leitura e só com rede, sem cache (P2, decisão 0020).
- As chaves `tema` e `espacamento` em `estado` são do aparelho: não sincronizam e `limparTudo` mantém-nas (decisão 0022).
- A cache do Painel (`estado`, chaves `painel:%`) não sincroniza; é apagada por `limparCache` (reinício) e por `limparTudo` (sair).
- `produtos_online` e `produtos_online_seguidos` são globais (sem `user_id`) e só a Edge Function `precos-pingo-doce` escreve nelas: ficam fora da fila, da cache local e do `apagar_todos_dados`. A app lê `produtos_online` pela RPC `produtos_online_atuais` (só com rede, sem cache; decisão 0020).

## Limites de tempo (pedidos ao Supabase)
- Leituras curtas (`contarCompras`, `comprasDaLoja`, `locaisUsados`, `temDados`, `resumoPorLoja`, `resumoDados`): 10 s para a leitura. Esgotado ou erro de rede → "sem rede" (`lerComRede`).
- Leituras por páginas (`lerTudo`, `comprasExistentes`): 10 s **por página** (`buscarPaginas`), sem limite para o conjunto, que cresce com o histórico. Página esgotada ou erro de rede → "sem rede".
- RPCs de escrita (`importar`, `importarLote`, `apagarTudo`): 60 s. Esgotado → `ErroSemResposta` (`escreverComLimite`). O `.timeout()` só faz o cliente deixar de esperar: o Postgres pode acabar a transação, por isso a interface diz "a operação pode ter ficado gravada" e fecha a pré-visualização, em vez de deixar repetir.
- Importações: se a RPC responde com êxito, os dados contam como gravados; erros a seguir (recarregar, aliases, resumo por loja) dizem "Os dados foram gravados, mas …".

## Testes
`test/sync/`: servidor falso em memória e drift em memória.
