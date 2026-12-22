# 0028 · Previsão do fecho do mês

**Estado:** aprovada a 2026-12-22 (Fase 32; plano em `planning/fase-32.md`, com C na Q1). Sem migração, RPC, pacotes ou permissões.

## Contexto
O Painel mostra o gasto do mês até hoje e o orçamento, mas não diz onde o mês deve fechar. As compras não se repartem por igual: há uma compra grande entre os dias 20 e 27 (decisão 0019).

## Decisão
- **Regra:** previsão = gasto até hoje + **mediana** do que faltou gastar depois deste dia nos meses anteriores.
- **Meses:** os 6 completos anteriores, sem os de total 0 (podem não estar importados). Com menos de 3, não se mostra nada.
- **Dia:** em cada mês de referência contam as compras com dia maior que o de hoje e até ao último dia do mês atual (Q1 C). No último dia do mês, o que falta é sempre 0, sem exceção.
- **Arredondamento:** com um número par de meses, média dos dois do meio, com meio cêntimo para cima.
- **Intervalo:** gasto até hoje + menor e + maior valor em falta; com 5 ou mais meses, sem o menor e o maior de todos.
- **O que conta:** as mesmas compras do Painel, sem as eliminadas nem as que esperam o talão. Os preços vistos na loja não são compras (decisão 0027).
- **Onde:** só com "Este mês" e "Todas as lojas", com rede. Sempre com "≈" e o intervalo.
- **Orçamento total, em texto e ícone:** "Deve ficar dentro do orçamento" se o máximo couber; "Pode passar o orçamento" se só a previsão couber; "Deve passar o orçamento em ≈ X" se a previsão não couber.
- **Cálculo no aparelho:** função pura sobre a RPC `historico_compras`. O provider devolve as compras e o widget faz a conta, para `lib/data/` não importar `lib/features/`.

## Alternativas rejeitadas
- **Regra linear (gasto ÷ dias passados × dias do mês):** supõe um gasto igual todos os dias. Antes da compra grande dá um valor baixo demais; depois dela, alto demais.
- **Média em vez de mediana:** um só mês fora do normal muda muito o resultado.
- **Q1 A · Contar os dias a mais e forçar 0 no último dia:** contava as compras depois de min(dia de hoje, último dia do mês de referência), com uma exceção no último dia do mês atual. É uma exceção na regra, e na véspera de um mês curto ainda contava dias que ele não tem.
- **Q1 B · A mesma regra sem a exceção:** no último dia de um mês curto ainda previa compras (a 30 de novembro, as de 31 de outubro).
- **RPC nova:** o histórico de 12 meses já traz o que é preciso, e evita uma migração.

## Consequências
- O intervalo não é um limite: com 5 ou 6 meses deixa de fora os dois extremos. "Deve ficar dentro do orçamento" quer dizer "num mês habitual", não é uma garantia.
- Um mês importado só em parte conta como completo e baixa a previsão.
- O gasto até hoje é somado à parte do total do herói, com a mesma regra. Se os dois não coincidirem, é um erro a investigar, não a esconder.
- Sem rede não há previsão, mesmo que o Painel mostre os dados guardados.
