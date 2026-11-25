// Edge Function: preços dos produtos seguidos do Pingo Doce (comparação de
// preços, P1). Chamada 1 vez por dia pelo pg_cron. Limites aceites pelo
// utilizador (docs/comparacao-precos/P1-conector-pingo-doce.md, D3): só
// páginas de produto, uma de cada vez, ≥ 3 s entre pedidos, no máximo 20 por
// execução; com 403 ou 429 para.
import {
  escolherPorAtualizar,
  lerProduto,
  linhaParaGravar,
  podeCorrer,
  type Seguido,
  urlPermitido,
} from './ler.ts';

const AGENTE = 'CabazMensal/1.0 (uso pessoal; 1 vez por dia)';
const MAXIMO = 20;
const PAUSA_MS = 3000;

const BASE = Deno.env.get('SUPABASE_URL')!;

/** Chave secreta da função (nunca vai para a app nem para o repositório). */
function chaveSecreta(): string {
  const chaves = Deno.env.get('SUPABASE_SECRET_KEYS');
  if (chaves) return JSON.parse(chaves)['default'];
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

async function rest(
  caminho: string,
  init: RequestInit = {},
): Promise<Response> {
  const chave = chaveSecreta();
  const r = await fetch(`${BASE}/rest/v1/${caminho}`, {
    ...init,
    headers: {
      apikey: chave,
      Authorization: `Bearer ${chave}`,
      'Content-Type': 'application/json',
      ...(init.headers ?? {}),
    },
  });
  if (!r.ok) throw new Error(`${caminho}: HTTP ${r.status} ${await r.text()}`);
  return r;
}

async function gravar(linha: Record<string, unknown>): Promise<void> {
  await rest('produtos_online?on_conflict=cadeia,codigo', {
    method: 'POST',
    headers: { Prefer: 'resolution=merge-duplicates,return=minimal' },
    body: JSON.stringify(linha),
  });
}

const pausa = (ms: number) => new Promise((r) => setTimeout(r, ms));

Deno.serve(async () => {
  const seguidos: Seguido[] = await (await rest(
    'produtos_online_seguidos?select=codigo,url&cadeia=eq.pingo-doce',
  )).json();
  const lidos: { codigo: string; tentado_em: string | null }[] = await (
    await rest(
      'produtos_online?select=codigo,tentado_em&cadeia=eq.pingo-doce',
    )
  ).json();
  if (!podeCorrer(lidos.map((l) => l.tentado_em), new Date())) {
    // Já correu há menos de 12 h: não se fazem pedidos ao site.
    const recusado = { recusado: 'Já correu há menos de 12 horas' };
    console.log(JSON.stringify(recusado));
    return new Response(JSON.stringify(recusado), {
      headers: { 'Content-Type': 'application/json' },
    });
  }
  const tentados = Object.fromEntries(
    lidos.filter((l) => l.tentado_em).map((l) => [l.codigo, l.tentado_em!]),
  );

  const resumo = {
    pedidos: 0,
    atualizados: 0,
    erros: 0,
    parou: null as string | null,
  };
  const escolhidos = escolherPorAtualizar(seguidos, tentados, MAXIMO);
  for (const [i, s] of escolhidos.entries()) {
    if (i > 0) await pausa(PAUSA_MS);
    if (!urlPermitido(s.url)) {
      await gravar({
        cadeia: 'pingo-doce',
        codigo: s.codigo,
        url: s.url,
        tentado_em: new Date().toISOString(),
        erro: 'URL não permitido',
      });
      resumo.erros++;
      continue;
    }
    resumo.pedidos++;
    const r = await fetch(s.url, {
      headers: { 'User-Agent': AGENTE },
      redirect: 'manual',
    });
    if (r.status === 403 || r.status === 429) {
      // O site pediu para parar: não se insiste nesta execução.
      // Fica registado, para a proteção das 12 h valer também neste caso.
      resumo.parou = `HTTP ${r.status}`;
      await r.body?.cancel();
      await gravar({
        cadeia: 'pingo-doce',
        codigo: s.codigo,
        url: s.url,
        tentado_em: new Date().toISOString(),
        erro: `HTTP ${r.status}: o site pediu para parar`,
      });
      resumo.erros++;
      break;
    }
    if (r.status !== 200) {
      await r.body?.cancel();
      await gravar({
        cadeia: 'pingo-doce',
        codigo: s.codigo,
        url: s.url,
        tentado_em: new Date().toISOString(),
        erro: `HTTP ${r.status}`,
      });
      resumo.erros++;
      continue;
    }
    const linha = linhaParaGravar(
      s.codigo,
      s.url,
      lerProduto(await r.text()),
      new Date(),
    );
    await gravar(linha);
    if (linha.erro) resumo.erros++;
    else resumo.atualizados++;
  }

  console.log(JSON.stringify({ seguidos: seguidos.length, ...resumo }));
  return new Response(JSON.stringify(resumo), {
    headers: { 'Content-Type': 'application/json' },
  });
});
