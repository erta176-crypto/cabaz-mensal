# 0018 · Tamanho da embalagem e preço por kg ou litro

**Estado:** em vigor desde 2026-11-29 (Fase 18, bloco D; plano em `planning/fase-18.md`, F5, Q7 e Q8).

## Contexto
O mesmo artigo tem embalagens de tamanhos diferentes, e o gráfico por unidade misturava-as. Só o texto do talão as distingue, às vezes sem peso ("ARROZ BASMATI XXL"), por isso um tamanho por artigo não chega.

## Decisão
- A medida é um só tipo no domínio (`lib/domain/medida.dart`: quantidade inteira em g ou ml), calculada na leitura. Só se guarda o que o utilizador define à mão.
- `registos_preco.texto` guarda o texto do talão.
- `artigos.embalagens` (jsonb) guarda os tamanhos definidos, com a chave `<loja>|<texto normalizado>` (sem texto, `<loja>|`) e o valor `{"qtd": 1000, "medida": "g"}`. Na cópia JSON a chave leva o slug da loja.
- Ordem: definido à mão → medida no texto → medida no nome do artigo → desconhecido. Nos artigos ao peso o preço já é por kg.
- A leitura exige a unidade e ignora, por unidade, mais de 25 kg ou 10 L ("OVOS 12L" é o calibre).
- Ver artigo: com 2 ou mais registos com tamanho, o gráfico é em €/kg ou €/L só com a medida (g ou ml) mais frequente, e diz quantos ficaram de fora; senão é por unidade.

## Consequências
- `Artigo.toMap` não leva `embalagens` (editar o artigo apagava-as); só `definirEmbalagem` e a importação da cópia as escrevem.
- `definirEmbalagem` envia a coluna inteira: se dois aparelhos definirem tamanhos do mesmo artigo antes de sincronizar, fica a última escrita.
- Definir um tamanho vale para os registos antigos e novos com a mesma loja e texto.
- Doses e unidades não são medidas. O P2 usa o mesmo leitor para `produtos_online.medida`.
