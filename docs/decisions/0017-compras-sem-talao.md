# 0017 · Compras concluídas sem talão

**Estado:** em vigor desde 2026-11-29 (Fase 18, bloco C; plano em `planning/fase-18.md`, F3, F4 e Q3 a Q6).

## Contexto
"Concluir compra" gravava uma compra que contava logo, com os preços como `manual`. Importar depois o talão deixava a compra repetida (total diferente) ou o talão de fora (total igual).

## Decisão
- `compras.espera_talao`: por omissão, uma compra concluída pela Lista espera pelo talão. Em "Concluir compra" pode escolher-se contá-la já, e no Histórico muda-se depois.
- À espera, não entra em totais nem contagens (Painel, orçamento, resumo por loja e dos dados, meses do Histórico, exportação CSV/XLSX). Aparece no Histórico, entra na cópia JSON e continua a impedir que a loja seja eliminada.
- Ao importar um talão da mesma loja com a data a ± 1 dia de uma compra da Lista (a contar ou não), o cartão propõe substituí-la, já marcado. A compra e os seus preços `lista` são eliminados na transação da importação.
- Os preços de "Concluir compra" são `lista`: servem de preço atual até ao talão.
- A compra da Lista que já existia continua a contar.

## Consequências
- As apps antigas funcionam com o servidor novo: sem o campo no payload, a compra conta como antes.
- Com duas compras da Lista no mesmo dia e loja com um artigo em comum, substituir uma elimina também o preço `lista` desse artigo da outra.
- A importação CSV/XLSX não substitui compras da Lista.
