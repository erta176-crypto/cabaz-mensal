# P2 · Bloco D · Portão (guião)

*Preparado pelo revisor a 2026-11-30, depois de aprovar o bloco C (commit `5432b7c`). O portão é feito pelo revisor (Claude Code) e pelo utilizador; o Kilo Code não entra aqui. Critérios do portão no bloco "D · Portão" de [`P2-ecra-comparar.md`](P2-ecra-comparar.md) e em [`../testing/portoes.md`](../testing/portoes.md).*

Segurança (`AGENTS.md`): nada de `flutter run`, `flutter install` nem `flutter test` no telemóvel. O APK instala-se só com `adb install -r`, sem desinstalar primeiro. Push só depois de o utilizador confirmar o portão.

## 1. Revisor · arranque
1. `git status --porcelain` vazio e `git log --oneline -3` (o último commit é o desta preparação, logo depois do `5432b7c`).
2. Verificação (mostrar a saída real):
   ```
   dart format --set-exit-if-changed lib test
   flutter analyze
   flutter test --reporter compact
   ```
3. Supabase, só leituras (MCP `execute_sql` e `get_advisors`):
   ```sql
   -- Preços online: há dados de hoje? (para ver "online · hoje")
   select count(*) as produtos,
          max(obtido_em) as mais_recente,
          count(*) filter (where promocao is not null) as com_promocao
   from public.produtos_online
   where preco_cent is not null and obtido_em is not null;

   -- Produtos com promoção agora (para o caso "pão de forma" ou outro)
   select nome, preco_cent, promocao, obtido_em
   from public.produtos_online
   where promocao is not null
   order by obtido_em desc;
   ```
   Advisors: sem avisos novos (o único conhecido é a "Leaked Password Protection").
   Se não houver nenhum produto com promoção, o caso 3 da secção 3 vê-se com o que existir, e fica registado.

## 2. Revisor · builds e instalação
No Git Bash, a partir da raiz do projeto:
```
MSYS_NO_PATHCONV=1 flutter build web --release --base-href /cabaz-mensal/ --dart-define-from-file=env/local.json
flutter build apk --release --dart-define-from-file=env/local.json
```
Instalação no telemóvel (o `adb` está em `%LOCALAPPDATA%\Android\Sdk\platform-tools`):
1. `adb devices`: o telemóvel aparece como `device`.
2. `adb shell pm list packages | grep cabaz`: `pt.cabazmensal.app` está instalado.
3. `MSYS_NO_PATHCONV=1 adb install -r build/app/outputs/flutter-apk/app-release.apk` → `Success`.
4. Repetir o passo 2: `pt.cabazmensal.app` continua instalado.

Web, para o utilizador ver: `flutter run -d chrome --dart-define-from-file=env/local.json`.

## 3. Utilizador · o que ver
Abrir pelo menu lateral (☰ → "Comparar preços"; a partir de 800 px, o menu fixo à esquerda). A barra inferior continua com 4 destinos.

| # | Pesquisa / situação | O que deve aparecer |
|---|---|---|
| 1 | "atum" | Secções "Por kg" e "Por unidade". Em "Por kg", o online do Pingo Doce ("online · hoje") primeiro e os meus registos depois, por preço por kg, marcados " · antigo" e em cinzento. À direita, o €/kg e o preço pago por baixo. **Nenhum texto "null".** |
| 2 | "béchamel" | Secção "Por litro": o meu Pingo Doce a 4,45 €/L (3 × 0,89 €, corrigido no bloco 0) e o online. |
| 3 | "pão de forma" (ou o produto com promoção da query da secção 1) | O subtítulo do online acaba em " · <texto da promoção>". |
| 4 | Com 2 ou mais ofertas que contam (por exemplo, uma fruta ao kg) | A primeira tem o ícone 🏷 e "Mais barata"; as outras que contam têm "+N %". |
| 5 | "zzz" | `Nada encontrado para "zzz".` |
| 6 | Campo vazio ou 1 letra | "Escreve o nome de um produto, por exemplo atum." |
| 7 | Modo avião (no telemóvel), pesquisa "atum" | Os meus preços aparecem e, por cima, "Sem rede: sem os preços online." (pode alternar por momentos com "A procurar preços online…", enquanto o Riverpod volta a tentar). |
| 8 | Tocar numa oferta minha | Abre o "Ver artigo" desse artigo. Tocar numa oferta online não faz nada. |
| 9 | TalkBack ligado, numa linha | Anotar se lê a oferta (nome, loja, data, preço) de uma vez ou em vários pedaços. Se for aos pedaços, fica registado para uma correção pequena (`MergeSemantics`), não bloqueia o portão. |

Repetir os casos 1, 4 e 5:
- em claro e em escuro;
- na web, abaixo e acima de 800 px de largura (redimensionar a janela do Chrome);
- no telemóvel, com o tamanho de letra no máximo nas definições do Android: nada cortado nem sobreposto, e os preços não encolhem.

## 4. Fecho (revisor, depois de o utilizador confirmar)
1. `docs/`: o bloco D marcado `[x]` com a data no plano, `ESTADO.md` (P2 concluído; próximo passo), memória das fases. `mapa.md`, `sincronizacao.md` e a nota da D6 no `P0-modelo-dados.md` já estão atualizados.
2. Commit dos docs e `git push` (só com a confirmação do utilizador). O CI corre o `analyze`, os testes e os builds.
3. `/clear` depois do portão.

Se algum caso falhar: registar aqui o que se viu, e o revisor escreve um bloco de correção (`P2-prompt-bloco-D-fix.md`) ou, se for trivial, propõe-se a corrigir.
