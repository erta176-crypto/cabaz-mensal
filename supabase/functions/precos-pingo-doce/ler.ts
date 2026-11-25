// Leitura das páginas de produto do Pingo Doce (comparação de preços, P1).
// Funções puras, sem pacotes. Estrutura vista a 2026-11-25 em 3 páginas:
// docs/comparacao-precos/P1-conector-pingo-doce.md (D4).

export interface ProdutoLido {
  /** Id do produto no Pingo Doce (sku do JSON-LD). */
  codigo: string | null;
  nome: string | null;
  marca: string | null;
  /** Preço atual em cêntimos (por kg quando [porKg]). */
  precoCent: number | null;
  porKg: boolean;
  /** Preço riscado de uma promoção, em cêntimos. */
  precoAntesCent: number | null;
  /** Ex.: "1 L | 1,35 €/L" ou "0.16 Kg". */
  medida: string | null;
  /** Ex.: "Promoção até 30/11". */
  promocao: string | null;
  erro: string | null;
}

const _entidades: Record<string, string> = {
  amp: '&',
  lt: '<',
  gt: '>',
  quot: '"',
  apos: "'",
  nbsp: ' ',
  euro: '€',
  ccedil: 'ç',
  Ccedil: 'Ç',
  atilde: 'ã',
  otilde: 'õ',
  aacute: 'á',
  eacute: 'é',
  iacute: 'í',
  oacute: 'ó',
  uacute: 'ú',
  agrave: 'à',
  acirc: 'â',
  ecirc: 'ê',
  ocirc: 'ô',
  Aacute: 'Á',
  Eacute: 'É',
};

/** Tira as etiquetas, resolve as entidades e junta os espaços. */
function texto(html: string): string | null {
  const t = html
    .replace(/<[^>]+>/g, ' ')
    .replace(/&#(\d+);/g, (_, n) => String.fromCharCode(Number(n)))
    .replace(/&([a-zA-Z]+);/g, (m, n) => _entidades[n] ?? m)
    .replace(/\s+/g, ' ')
    .trim();
  return t === '' ? null : t;
}

/** "9.89" → 989; "0.995" → 100. */
function cent(valor: string | undefined): number | null {
  if (valor === undefined) return null;
  const n = Number(valor);
  return Number.isFinite(n) ? Math.round(n * 100) : null;
}

/** JSON-LD do tipo Product (o primeiro). */
function produtoLd(html: string): Record<string, unknown> | null {
  const blocos = html.matchAll(
    /<script[^>]*type="application\/ld\+json"[^>]*>([\s\S]*?)<\/script>/g,
  );
  for (const b of blocos) {
    try {
      const j = JSON.parse(b[1]);
      for (const o of Array.isArray(j) ? j : [j]) {
        if (o && o['@type'] === 'Product') return o;
      }
    } catch {
      // Bloco que não é JSON válido: ignora-se.
    }
  }
  return null;
}

export function lerProduto(html: string): ProdutoLido {
  const ld = produtoLd(html);
  const sku = ld?.sku ?? ld?.mpn;
  const marca = (ld?.brand as Record<string, unknown> | undefined)?.name;

  // O primeiro preço é o do produto da página (repete-se mais abaixo).
  const vendas = html.match(
    /class="sales">\s*<span class="value" content="([^"]+)"><\/span>([^<]*)</,
  );
  const riscado = html.match(
    /class="strike-through list">\s*<span class="value" content="([^"]+)"/,
  );
  const medida = html.match(/class="product-unit-measure"[^>]*>([^<]*)</);
  const promocao = html.match(
    /class="product-promotion-info"[^>]*>([\s\S]*?)<div/,
  );

  const precoCent = cent(vendas?.[1]);
  return {
    codigo: sku === undefined || sku === null ? null : String(sku),
    nome: typeof ld?.name === 'string' ? ld.name : null,
    marca: typeof marca === 'string' ? marca : null,
    precoCent,
    porKg: /\/\s*kg/i.test(vendas?.[2] ?? ''),
    precoAntesCent: cent(riscado?.[1]),
    medida: medida ? texto(medida[1]) : null,
    promocao: promocao ? texto(promocao[1]) : null,
    erro: precoCent === null
      ? 'Preço não encontrado'
      : ld === null
      ? 'Produto não encontrado'
      : null,
  };
}

/**
 * Só páginas de produto do Pingo Doce, em https e sem parâmetros: o
 * robots.txt permite /home/produtos/ e proíbe a pesquisa, as APIs e as
 * listas filtradas (?cgid=…).
 */
export function urlPermitido(url: string): boolean {
  let u: URL;
  try {
    u = new URL(url);
  } catch {
    return false;
  }
  return u.protocol === 'https:' &&
    u.hostname === 'www.pingodoce.pt' &&
    u.search === '' &&
    u.hash === '' &&
    /^\/home\/produtos\/[^?#]+-\d+\.html$/.test(u.pathname);
}

/** ".../sal-fino-1805.html" → "1805". */
export function codigoDoUrl(url: string): string | null {
  return url.match(/-(\d+)\.html$/)?.[1] ?? null;
}

export interface Seguido {
  codigo: string;
  url: string;
}

/**
 * Até [maximo] produtos a ler nesta execução: primeiro os nunca tentados,
 * depois os tentados há mais tempo ([tentados]: código → tentado_em).
 */
export function escolherPorAtualizar(
  seguidos: Seguido[],
  tentados: Record<string, string>,
  maximo: number,
): Seguido[] {
  const quando = (s: Seguido) => tentados[s.codigo] ?? '';
  return [...seguidos]
    .sort((a, b) => quando(a).localeCompare(quando(b)))
    .slice(0, maximo);
}

/** Validade de um preço lido (P0, secção 4). */
const VALIDADE_DIAS = 30;

/**
 * Linha a gravar em produtos_online (upsert por cadeia e código). Sem preço,
 * só regista a tentativa e o erro: o preço anterior não se apaga.
 */
export function linhaParaGravar(
  codigo: string,
  url: string,
  lido: ProdutoLido,
  agora: Date,
): Record<string, unknown> {
  const quando = agora.toISOString();
  const erro = lido.codigo !== null && lido.codigo !== codigo
    ? `A página é de outro produto (${lido.codigo})`
    : lido.erro;
  const base = { cadeia: 'pingo-doce', codigo, url };
  if (lido.precoCent === null || (erro !== null && lido.codigo !== null)) {
    return { ...base, tentado_em: quando, erro };
  }
  const validade = new Date(agora.getTime() + VALIDADE_DIAS * 86_400_000);
  return {
    ...base,
    nome: lido.nome,
    marca: lido.marca,
    preco_cent: lido.precoCent,
    por_kg: lido.porKg,
    preco_antes_cent: lido.precoAntesCent,
    medida: lido.medida,
    promocao: lido.promocao,
    obtido_em: quando,
    valido_ate: validade.toISOString(),
    tentado_em: quando,
    erro,
  };
}

/** Intervalo mínimo entre execuções (D3: 1 vez por dia, com folga). */
const INTERVALO_HORAS = 12;

/**
 * A função pode ser chamada por quem tiver a chave pública: só corre se a
 * última tentativa ([tentados]: tentado_em de cada produto) foi há
 * [INTERVALO_HORAS] ou mais.
 */
export function podeCorrer(
  tentados: (string | null)[],
  agora: Date,
): boolean {
  const ultima = tentados
    .filter((t): t is string => t !== null)
    .map((t) => new Date(t).getTime())
    .reduce((a, b) => Math.max(a, b), 0);
  return agora.getTime() - ultima >= INTERVALO_HORAS * 3_600_000;
}
