# 0015 · Conector do Pingo Doce: páginas de produto, poucos pedidos, risco aceite

**Estado:** em vigor desde 2026-11-29 (comparação de preços, P1; plano em `comparacao-precos/P1-conector-pingo-doce.md`).

## Contexto
Para comparar preços é preciso o preço atual de produtos de uma loja. O Pingo Doce não tem API pública. O `robots.txt` permite `/home/produtos/…` e proíbe a pesquisa, as APIs e as listas filtradas; os termos proíbem a cópia de conteúdos sem autorização e não falam de robôs. O preço está no HTML inicial da página de produto.

## Opções consideradas
- **A — ler só as páginas de produto de uma lista curta de produtos seguidos**, uma vez por dia, numa Edge Function do Supabase, com limites apertados.
- **B — ler o `sitemap` inteiro e todos os produtos:** dá a pesquisa por nome, mas são ≈25 000 páginas e o primeiro ficheiro do `sitemap` tem ≈10 MB (arrisca os 2 s de CPU da função no plano gratuito).
- **C — não ter preços online.**

## Decisão
Opção A. Risco dos termos aceite pelo utilizador (uso pessoal).
- Só URLs de `/home/produtos/…` da tabela `produtos_online_seguidos` (preenchida à mão), verificados antes de cada pedido.
- Um pedido de cada vez, ≥ 3 s entre pedidos, no máximo 20 páginas por execução, 1 execução por dia (`pg_cron` às 04:30 UTC); `User-Agent` com o nome da app e "uso pessoal"; sem imagens nem outros recursos.
- Com HTTP 403 ou 429 a execução para e fica registada no produto. A função recusa correr se a última tentativa foi há menos de 12 h (quem tiver a chave pública não a põe a pedir mais).
- Publicação: as migrações e o Vault são do utilizador (decisão 0002); a função foi publicada com o MCP a pedido do utilizador (versão 1, `verify_jwt` ligado). O agendamento usa a chave `anon`, guardada no Vault.

## Consequências
- Dados globais (sem `user_id`), só de leitura para `authenticated`; a app não depende deles (se a função falhar, nada muda na app).
- Verificado a 2026-11-29: 4 execuções agendadas seguidas sem erros; 18 pedidos em 66,6 s, 89 ms de CPU, 3,3 s de intervalo mínimo; preços iguais aos do site. Produtos "Indisponível" no site ficam com `erro` e sem preço.
- Fica para o P2: ligar a `precos_atuais` (precisa da ligação produto → artigo, pela pesquisa por nome), histórico, outras lojas e ler o `sitemap` noutra função, por partes.
- Se o Pingo Doce mudar a estrutura da página, os produtos ficam com `erro` "Preço não encontrado" e o preço anterior mantém-se.
