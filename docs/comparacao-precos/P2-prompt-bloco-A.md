# P2 · Prompt do bloco A (para colar no executor)

*Escrito pelo revisor a 2026-11-30, depois de aprovar o bloco 0. O bloco A está no plano `P2-ecra-comparar.md`.*

**Modelo executor:** GLM 5.3 — o bloco tem uma migração de base de dados (critério do fluxo); o SQL já vem fechado no plano.

```text
Retomar o Cabaz Mensal: comparação de preços, P2, bloco A (RPC
produtos_online_atuais e decisão 0020). Tu és o executor; o Claude Code revê
no fim e faz o commit. Responde em português de Portugal.

## Antes de alterar qualquer ficheiro
- Correr `git rev-parse HEAD` e `git status --porcelain` e pôr a saída no
  relatório (commit base). Se o working tree não estiver limpo, PARAR e dizer.

## Ler antes de alterar (por esta ordem)
1. AGENTS.md (regras obrigatórias; sobretudo "Segurança" e "Regras do
   executor": não fazes commit, push, SQL no Supabase nem nada no telemóvel).
2. docs/comparacao-precos/P2-ecra-comparar.md: as secções 0, 1 (D1 a D8),
   2 (Q1 a Q5), 4 e 5 e o bloco "A · RPC produtos_online_atuais".
3. supabase/migrations/20261127000000_p1_produtos_online.sql (a tabela
   produtos_online e a política de leitura) e
   supabase/migrations/20261201000000_fase19_sugestao_lista.sql (o estilo de
   uma RPC só de leitura neste projeto).
4. docs/decisions/0019-sugestao-lista.md (o formato de uma decisão).
Antes de grep ou de ler outros ficheiros, usar graphify (query / explain).

## Já confirmado pelo revisor (2026-11-30)
- Os tipos de produtos_online batem com o returns table do plano: cadeia,
  codigo, nome, marca, medida e promocao são text; preco_cent e
  preco_antes_cent são integer; por_kg é boolean; obtido_em e valido_ate são
  timestamptz.
- A última migração é 20261201000000_fase19_sugestao_lista.sql; o nome
  20261202000000_p2_produtos_online_atuais.sql fica a seguir.
- O bloco 0 está fechado: o béchamel de 22/11/2026 já está a 3 × 0,89 € no
  servidor.

## Tarefa
T1. Criar supabase/migrations/20261202000000_p2_produtos_online_atuais.sql
    com o SQL do bloco A do plano, tal como está (função, revoke e grant).
    Se, ao confirmares a migração do P1, algum tipo não bater, PARA e diz:
    não ajustes sem dizer.
T2. Criar docs/decisions/0020-ecra-comparar.md no formato da 0019:
    - Estado: aprovada a 2026-11-29 (P2, blocos 0 a D; plano em
      comparacao-precos/P2-ecra-comparar.md). A migração do bloco A fica
      "por aplicar" (o revisor atualiza depois de a verificar);
    - Contexto: curto, a partir da secção 0 do plano (artigos quase sempre
      de uma só loja; 12 produtos online; o bug do "3 X 0,89");
    - Decisão: D1 a D8, copiadas do plano sem mudar o sentido;
    - Respostas às perguntas: Q1 a Q5, só a opção escolhida (A) numa linha
      cada.
T3. docs/architecture/sincronizacao.md: a seguir à linha "sugestao_lista é
    uma RPC só de leitura e só com rede (Fase 19, decisão 0019).", uma linha
    igual para produtos_online_atuais (P2, decisão 0020), a dizer também que
    não tem cache.
T4. Marcar no plano o bloco A como "[x] migração escrita (data); falta o
    utilizador aplicar e o revisor verificar", e atualizar docs/ESTADO.md
    (bloco A entregue, migração por aplicar) e docs/architecture/mapa.md
    (a migração nova, se o mapa listar as migrações).

## Proibido
- Mexer em lib/, test/, noutras migrações ou nos ficheiros dos blocos B, C e
  D; pacotes novos; pubspec.yaml.
- Correr SQL no Supabase ou `supabase db push`: o utilizador aplica a
  migração no SQL Editor.
- git commit, git push, git reset, mudar de branch, nada no telemóvel.
- Inventar colunas ou mudar o SQL do plano sem dizer.

## Verificação e fim
- dart format --set-exit-if-changed lib test, flutter analyze (sem avisos) e
  flutter test --reporter compact; mostra as últimas linhas reais de cada um
  (não há Dart novo, mas correm na mesma).
- graphify update . (mostra que correu).
- Para aqui. Não comeces o bloco B.

## Relatório final
0. Commit base (git rev-parse HEAD e git status --porcelain, antes de
   começar).
1. Ficheiros alterados.
2. A migração que o utilizador tem de aplicar (caminho).
3. Validações executadas, com a saída real; as não executadas e porquê.
4. Desvios ao plano.
5. Dúvidas e bugs encontrados (não corrigir, só registar).
```
