# Estado do projeto

*Atualizado em 2026-12-01. Manter curto; o detalhe está nos ficheiros ligados.*

## Fase atual
**Fase 22 · bloco A feito; a seguir a revisão (bloco B).**

## Feito
- **Fase 21 · Leitura confortável:** concluída (portão confirmado pelo utilizador a 2026-12-01; [`planning/fase-21.md`](planning/fase-21.md); decisão 0022). Cartões e superfícies do tema claro em creme `#FDFBF5` (âmbar e verde das categorias escurecidos para manter os contrastes); ✓ na opção atual das pílulas do cabeçalho, contorno na compra aberta do Histórico largo e menu lateral a negrito; "Espaço do texto" nas Definições (Normal/Amplo: linhas a 1,5, +1,5 px entre letras e +3 px entre palavras), guardado no aparelho. Executada pelo Kilo Code (DeepSeek V4.1 Flash e GLM 5.3) e revista pelo Claude Opus, bloco a bloco.
- **Fase 20 · "Gasto por mês" em lista legível:** concluída (portão confirmado pelo utilizador a 2026-12-01; [`planning/fase-20.md`](planning/fase-20.md); decisão 0021). O gráfico de barras do Painel passou a lista de meses: o mais recente em cima, mês por extenso, valor à direita, barra horizontal, 12 meses com botão "Ver os N meses", um nó de semântica por linha. Executada pelo DeepSeek V4.1 Flash e revista pelo Claude Opus.
- **Comparação de preços · P2 · Ecrã Comparar:** concluído (portão confirmado pelo utilizador a 2026-12-01; [`comparacao-precos/P2-ecra-comparar.md`](comparacao-precos/P2-ecra-comparar.md); decisão 0020). "Comparar preços" no menu lateral: pesquisa por nome sobre os meus últimos registos e os preços online do Pingo Doce (RPC `produtos_online_atuais`), secções por kg/litro/unidade, "Mais barata" e "+N %", preços antigos a cinzento e sem contar, promoção no subtítulo, aviso sem rede; o leitor do Pingo Doce passou a ler "N X preço" (béchamel corrigido no servidor). Executado pelo Kilo Code (DeepSeek V4.1 Flash e GLM 5.3) e revisto pelo Claude Opus, bloco a bloco.
- **Fase 19 · Sugerir a lista do mês pela média:** concluída (portão confirmado pelo utilizador a 2026-11-29; [`planning/fase-19.md`](planning/fase-19.md); decisão 0019). Botão ✨ na Lista que abre uma folha com a média das compras de 20 a 27 dos últimos 4 meses (artigos comprados em pelo menos 2 deles), agrupada pela loja mais frequente, com quantidade editável e "Juntar à lista" e "Anular". RPC `sugestao_lista` (só leitura, só com rede), verificada no servidor: 41 artigos. Executada pelo DeepSeek V4.1 Flash e revista pelo Claude Opus, bloco a bloco.
- **Fase 18 · Mais lista, compras sem talão e preço por kg:** concluída (portão confirmado pelo utilizador a 2026-11-29; [`planning/fase-18.md`](planning/fase-18.md)). Título na linha do ☰ e Lista com cabeçalho que sai ao rolar; dica do gráfico sem cortes; compra da Lista à espera do talão, que o talão substitui (decisão 0017); preço por kg ou litro e tamanhos das embalagens (decisão 0018). No servidor, painel, histórico, resumo por loja e detalhe sem diferenças; advisors sem avisos novos de segurança.
- **Fase 17 · Aspeto "Herói com cor":** concluída (portão a 2026-11-29; [`planning/fase-17.md`](planning/fase-17.md); decisão 0016). Fundo e cartões novos, cabeçalho compacto, "Importar talão" no Painel e Histórico, total e anel do orçamento no Painel, mini-gráfico e cartão por mês no Histórico, progresso e grupos em cartões na Lista. Visto na inspeção: Lidl e Intermarché têm a mesma cor guardada (`#2a78d6`); mudar em Artigos → Lojas, se quiseres.
- **Comparação de preços · P1 · Conector do Pingo Doce:** concluído (portão a 2026-11-29, publicado). Agendamento diário desde 26/11; 12 produtos seguidos, todos com preço; decisão 0015. [`comparacao-precos/P1-conector-pingo-doce.md`](comparacao-precos/P1-conector-pingo-doce.md)
- **Fase 16 · Leitor do Intermarché:** concluída (portão a 2026-11-25; [`planning/fase-16.md`](planning/fase-16.md)). Talões em papel do Intermarché por fotografia (feito com um só exemplo; casos por ver em `notas.md`).
- **Fase 15 · Eliminar talão:** concluída (portão a 2026-11-25; [`planning/fase-15.md`](planning/fase-15.md)). "⋮ → Eliminar talão" no Histórico e no detalhe, com confirmação e "Anular" (só com rede); `compras.apagado_em` (migração aplicada) e todas as leituras sem as compras eliminadas. Fecha o pedido de 2026-11-25 (Fases 13 a 15).
- **Fase 14 · Detalhe no Painel:** concluída (portão a 2026-11-25; [`planning/fase-14.md`](planning/fase-14.md)). Tocar numa loja, categoria, "Sem categoria" ou "Outras" abre a folha com os artigos (RPC `artigos_do_painel`, migração aplicada), com a soma igual à barra. A seguir, do mesmo pedido: Fase 15 (eliminar talão).
- **Fase 13 · Categorias:** concluída (portão a 2026-11-25; [`planning/fase-13.md`](planning/fase-13.md)). Renomear para um nome existente (maiúsculas, acentos, eliminadas) oferece juntar ou recuperar e nunca chega ao servidor; tocar numa categoria mostra os seus artigos; mensagem legível para o 23505. A seguir, do mesmo pedido: Fase 14 (detalhe no Painel) e Fase 15 (eliminar talão).
- **Fase 12 · Botão "+" e Mercadona em PDF:** concluída (portão a 2026-11-25; [`planning/fase-12.md`](planning/fase-12.md)). "+" ao centro da barra com atalhos de importação, "Importar talão" no menu lateral, botão do Painel nas páginas sem barra, leitor da fatura simplificada do Mercadona.
- **Fase 11 · Alias sem rede e talão E.Leclerc:** concluída (portão a 2026-11-24; [`planning/fase-11.md`](planning/fase-11.md)). Falhas sem rede nunca ficam com erro; "Tentar agora" volta a tentar as alterações com erro; o leitor do E.Leclerc aceita NBSP. Intermarché sem leitor: em `notas.md`.
- **Fase 10 · Assinatura e ícone:** concluída (portão a 2026-11-19; [`planning/fase-10.md`](planning/fase-10.md)). Build APK do CI verde, APK do CI instalado por cima com `adb install -r` sem perder dados. Secrets do CI: comandos na decisão 0014.
- **Fase 9b · Limite de tempo por página:** a cópia JSON, a exportação de compras e a abertura de talões deixam de dar "Sem rede" por o conjunto das páginas passar de 10 s ([`planning/fase-9b.md`](planning/fase-9b.md); 2026-11-15).
- **Fase 9 · Correções:** concluída (portão a 2026-11-02; [`planning/fase-9.md`](planning/fase-9.md)). Cópia JSON com loja eliminada, `ErroSemResposta` e limites de tempo no Supabase, mensagens certas nas importações, CI da web com análise e testes, abertura no Painel, cores da web. Verificado no telemóvel.
- **Notas · rede volta:** Painel, Histórico e detalhe da compra voltam a pedir sozinhos quando a rede volta (com erro ou dados da cache); verificado no telemóvel (2026-10-31).
- **Notas · diálogos deitado:** "Ligar a um artigo" e "Nome do artigo novo" cabem com o telemóvel deitado e o teclado aberto (rolam inteiros; a lista encolhe com o espaço livre); verificado no telemóvel (2026-10-31).
- **Notas · cor da loja:** uma só regra (`corDeHex`, `#rrggbb`) em `estatisticas/cores.dart`, usada na Lista, Artigos, Painel e Histórico (2026-10-31).
- **Fase 8 · Entrada (mostrar palavra-passe, bloqueio com biometria):** concluída e publicada (portão a 2026-10-31; [`planning/fase-8.md`](planning/fase-8.md)). Botão para ver a palavra-passe; bloqueio local com a biometria ou o PIN do telemóvel (`local_auth`, decisão 0013), ao abrir e ao voltar depois de 5 min, ligado nas Definições (só Android). Os testes apanharam um erro: o `Navigator` do ecrã de bloqueio partilhava o `HeroController` da app.
- **Fase 7 · Talões por fotografia (OCR):** concluída e publicada (portão a 2026-10-31; [`planning/fase-7.md`](planning/fase-7.md)). OCR no aparelho (ML Kit, só Android, decisão 0012), as quatro lojas (leitor novo do Mercadona; E.Leclerc e Pingo Doce também em papel), correção das linhas na pré-visualização. No telemóvel: o APK release precisava de regras do R8; os diálogos não cabiam deitado com o teclado; as provas com `flutter test` no telemóvel desinstalavam a app real (agora só APK `.prova`).
- **Fase 6 · Tema azul:** concluída e publicada (portão a 2026-10-28; [`planning/fase-6.md`](planning/fase-6.md)). Paleta azul e `CoresCabaz` (decisão 0011, substitui a 0008), cabeçalho alto em gradiente com os filtros em pílulas e a pesquisa (D6, revoga a D4), gaveta e barra inferior, cartões e orçamento com verde/âmbar/vermelho e percentagem. No portão: o gradiente do cabeçalho tinha altura 0, as pílulas no escuro tinham pouco contraste e os cartões do Painel tinham alturas diferentes na mesma linha — corrigidos com testes.
- **Fase 0 · Fundações:** concluída e publicada ([`planning/fase-0.md`](planning/fase-0.md)).
- **Fase 1A · Lista e offline:** concluída e publicada ([`planning/fase-1a.md`](planning/fase-1a.md)).
- **Comparação de preços · P0 · EAN e fonte do preço:** concluído (portão a 2026-10-25; [`comparacao-precos/P0-modelo-dados.md`](comparacao-precos/P0-modelo-dados.md)). No portão: GTIN-14 com 0 à frente passa a EAN-13, código repetido é recusado e a pesquisa de Artigos procura também pelo código.
- **Fase 5 · Talões em PDF:** concluída e publicada (portão a 2026-10-28; [`planning/fase-5.md`](planning/fase-5.md)). Pingo Doce, Lidl e E.Leclerc em Importar e exportar (vários PDFs, pré-visualização por talão, ligar linhas a artigos, categoria sugerida, aliases); 91/91 talões reais leem certo. `excel` trocado por `excel_community` para permitir o `pdfrx` (decisão 0010). No portão: os aliases não eram usados na importação (erro anterior) — corrigido.
- **Fase 4 · Orçamento mensal:** concluída e publicada (portão a 2026-10-27; [`planning/fase-4.md`](planning/fase-4.md)). Orçamento por mês (total e categorias, cópia do mês anterior), cartão no Painel, linha no rodapé da Lista, sincronizado (decisão 0009). No portão: correções do telemóvel deitado (menu fixo, filtros que rolam com pouca altura, duas colunas pela largura disponível) e Painel em primeiro no menu.
- **Fase 3 · Tema:** concluída e publicada (portão a 2026-10-26; [`planning/fase-3.md`](planning/fase-3.md)). Paleta violeta/azul/castanho claro (decisão 0008), tema Sistema/Claro/Escuro guardado no aparelho, botão sol/lua no menu lateral.
- **Fase 2 · Painel, estatísticas e histórico:** concluída e publicada (portão a 2026-10-26; [`planning/fase-2.md`](planning/fase-2.md)). No portão: limite de 10 s por pedido (no Android, sem rede, o pedido ficava preso), cartões do Painel com largura igual, eixo do gráfico do preço sem rótulos soltos. O tema escuro não foi verificado (a app não tem opção de tema; segue o sistema).
- **Fase 1B · Importar e exportar:** concluída e publicada (portão a 2026-10-25; [`planning/fase-1b.md`](planning/fase-1b.md)). No portão, a cópia JSON recusava compras com origem `lista`; corrigido com teste.
- **Regras e documentação:** regras unificadas em `AGENTS.md` e documentação em `docs/` (2026-10-21).
- **Repositório público:** entram `.claude/settings.json` e `AGENTS.md`; ficam só locais `.claude/skills/`, `.codex/` e `.vscode/`.

## Ecrãs
- Tema azul com escolha Sistema/Claro/Escuro (Definições e botão sol/lua no menu lateral).
- Feitos: Entrada, Lista do mês, Concluir compra, Artigos, categorias e lojas, Importar e exportar, Definições, Painel e estatísticas, Histórico (com detalhe da compra), Ver artigo com evolução do preço, Comparar preços.

## Próximo
Um ponto de [`planning/notas.md`](planning/notas.md). Do portão do P2, se o TalkBack ler as linhas do Comparar aos pedaços: correção pequena com `MergeSemantics`.

## Pendentes sem fase
- Ligar a "Leaked Password Protection" no Supabase (Authentication → Policies). É o único aviso que os advisors ainda dão.
- Fazer uma cópia JSON mensal para `dados-privados/`.
- Talões de exemplo (reais) em `dados-privados/talões/` (fora do git); os testes usam talões fictícios.

## Decisões em aberto
- Nenhuma. Plugins Flutter do Claude Code: ficam o `flutter` e o `dart-flutter` (este traz o MCP Dart); o `flutter-skills` foi desligado nas definições do utilizador (2026-11-29).

## Referências
- Arquitetura: [`architecture/visao-geral.md`](architecture/visao-geral.md), [`architecture/mapa.md`](architecture/mapa.md), [`architecture/sincronizacao.md`](architecture/sincronizacao.md)
- Decisões: [`decisions/`](decisions/)
- Portões: [`testing/portoes.md`](testing/portoes.md)
- Fora do âmbito: [`planning/notas.md`](planning/notas.md)
