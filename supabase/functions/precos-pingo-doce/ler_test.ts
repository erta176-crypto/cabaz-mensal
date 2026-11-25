// Testes do leitor das páginas de produto do Pingo Doce (P1, T1).
// Páginas fictícias com a mesma estrutura das reais (vistas a 2026-11-25).
// Correr: deno test supabase/functions/precos-pingo-doce/
import {
  codigoDoUrl,
  escolherPorAtualizar,
  lerProduto,
  linhaParaGravar,
  podeCorrer,
  urlPermitido,
} from './ler.ts';

function igual(atual: unknown, esperado: unknown) {
  const a = JSON.stringify(atual);
  const e = JSON.stringify(esperado);
  if (a !== e) throw new Error(`esperado ${e}, veio ${a}`);
}

function pagina(o: {
  ld?: string;
  preco?: string;
  unidadePreco?: string;
  riscado?: string;
  medida?: string;
  promocao?: string;
}): string {
  return `<!DOCTYPE html><html><head>
${o.ld ?? ''}
</head><body>
<div class="row"><div class="col"><h1 class="product-unit-measure">${
    o.medida ?? ''
  }</h1></div></div>
<div class="product-promotion-info">${
    o.promocao ?? ''
  }<div class="x"></div></div>
<div class="prices"> <div class="price"> <span class="price-container">
${
    o.preco === undefined
      ? ''
      : `<span class="sales"> <span class="value" content="${o.preco}"></span> ${
        o.preco.replace('.', ',')
      } &euro;${o.unidadePreco ?? ''} </span>`
  }
${
    o.riscado === undefined
      ? ''
      : `<span class="strike-through list"> <span class="value" content="${o.riscado}"> <span class="sr-only"> Price reduced from </span> x </span> </span>`
  }
</span> </div> </div>
<!-- O mesmo preço repete-se mais abaixo (barra fixa). -->
${
    o.preco === undefined
      ? ''
      : `<span class="sales"> <span class="value" content="${o.preco}"></span></span>`
  }
</body></html>`;
}

const ld = (sku: string, nome: string, marca: string) =>
  `<script type="application/ld+json">${
    JSON.stringify({
      '@context': 'http://schema.org/',
      '@type': 'Product',
      name: nome,
      mpn: sku,
      sku,
      brand: { '@type': 'Thing', name: marca },
    })
  }</script>`;

Deno.test('preço normal, com a medida', () => {
  igual(
    lerProduto(
      pagina({
        ld: ld('1234', 'Detergente Exemplo', 'Marca X'),
        preco: '9.89',
        medida: '40 Dos | 0,25 &euro;/Dos',
      }),
    ),
    {
      codigo: '1234',
      nome: 'Detergente Exemplo',
      marca: 'Marca X',
      precoCent: 989,
      porKg: false,
      precoAntesCent: null,
      medida: '40 Dos | 0,25 €/Dos',
      promocao: null,
      erro: null,
    },
  );
});

Deno.test('em promoção: preço riscado e texto da promoção', () => {
  const p = lerProduto(
    pagina({
      ld: ld('3964', 'Néctar Exemplo', 'Marca Y'),
      preco: '1.35',
      riscado: '1.59',
      medida: '1 L | 1,35 &euro;/L',
      promocao: ' Promo&ccedil;&atilde;o at&eacute; 30/11 ',
    }),
  );
  igual([p.precoCent, p.precoAntesCent, p.promocao], [
    135,
    159,
    'Promoção até 30/11',
  ]);
});

Deno.test('ao peso: o preço é por kg', () => {
  const p = lerProduto(
    pagina({
      ld: ld('30717', 'Maçã Exemplo', 'Marca Z'),
      preco: '1.79',
      unidadePreco: '/Kg',
      riscado: '1.99',
      medida: '0.16 Kg',
    }),
  );
  igual([p.precoCent, p.porKg, p.precoAntesCent], [179, true, 199]);
});

Deno.test('sem preço: fica com erro e sem preço', () => {
  const p = lerProduto(pagina({ ld: ld('1', 'Sem Preço', 'M') }));
  igual([p.codigo, p.precoCent, p.erro], ['1', null, 'Preço não encontrado']);
});

Deno.test('sem JSON-LD: lê o preço e diz que falta o produto', () => {
  const p = lerProduto(pagina({ preco: '2.50' }));
  igual([p.codigo, p.nome, p.precoCent, p.erro], [
    null,
    null,
    250,
    'Produto não encontrado',
  ]);
});

Deno.test('preços com mais casas decimais arredondam ao cêntimo', () => {
  igual(
    lerProduto(pagina({ ld: ld('2', 'A', 'B'), preco: '0.995' })).precoCent,
    100,
  );
});

Deno.test('urlPermitido: só páginas de produto do Pingo Doce (robots.txt)', () => {
  const base = 'https://www.pingodoce.pt/home/produtos/';
  igual(urlPermitido(`${base}mercearia/sal/sal-fino-1805.html`), true);
  igual(urlPermitido(`${base}caramelos-exemplo-967392.html`), true);
  igual(urlPermitido(`${base}mercearia/sal/sal-fino-1805.html?cgid=x`), false);
  igual(
    urlPermitido(
      'https://www.pingodoce.pt/on/demandware.store/Sites-x/Search-ShowAjax',
    ),
    false,
  );
  igual(urlPermitido('https://www.pingodoce.pt/home/pesquisa?q=sal'), false);
  igual(urlPermitido('http://www.pingodoce.pt/home/produtos/a-1.html'), false);
  igual(urlPermitido('https://exemplo.pt/home/produtos/a-1.html'), false);
});

Deno.test('codigoDoUrl: o número antes de .html', () => {
  igual(
    codigoDoUrl(
      'https://www.pingodoce.pt/home/produtos/a/b/sal-fino-1805.html',
    ),
    '1805',
  );
  igual(codigoDoUrl('https://www.pingodoce.pt/home/produtos/a.html'), null);
});

Deno.test('escolherPorAtualizar: primeiro os nunca lidos, depois os mais antigos; no máximo N', () => {
  const seguidos = [
    { codigo: 'a', url: 'u-a' },
    { codigo: 'b', url: 'u-b' },
    { codigo: 'c', url: 'u-c' },
    { codigo: 'd', url: 'u-d' },
  ];
  const tentados = {
    a: '2026-11-24T03:00:00Z',
    b: '2026-11-20T03:00:00Z',
    d: '2026-11-22T03:00:00Z',
  };
  igual(
    escolherPorAtualizar(seguidos, tentados, 3).map((s) => s.codigo),
    ['c', 'b', 'd'],
  );
});

Deno.test('linhaParaGravar: preço lido, validade de 30 dias', () => {
  const agora = new Date('2026-11-25T03:00:00Z');
  const lido = lerProduto(
    pagina({ ld: ld('1805', 'Sal', 'PD'), preco: '0.45', medida: '1 Kg' }),
  );
  igual(linhaParaGravar('1805', 'https://x/sal-1805.html', lido, agora), {
    cadeia: 'pingo-doce',
    codigo: '1805',
    url: 'https://x/sal-1805.html',
    nome: 'Sal',
    marca: 'PD',
    preco_cent: 45,
    por_kg: false,
    preco_antes_cent: null,
    medida: '1 Kg',
    promocao: null,
    obtido_em: '2026-11-25T03:00:00.000Z',
    valido_ate: '2026-12-25T03:00:00.000Z',
    tentado_em: '2026-11-25T03:00:00.000Z',
    erro: null,
  });
});

Deno.test('linhaParaGravar: sem preço só regista o erro (o preço anterior fica)', () => {
  const agora = new Date('2026-11-25T03:00:00Z');
  const lido = lerProduto(pagina({ ld: ld('1805', 'Sal', 'PD') }));
  igual(linhaParaGravar('1805', 'u', lido, agora), {
    cadeia: 'pingo-doce',
    codigo: '1805',
    url: 'u',
    tentado_em: '2026-11-25T03:00:00.000Z',
    erro: 'Preço não encontrado',
  });
});

Deno.test('linhaParaGravar: código da página diferente do seguido é erro', () => {
  const agora = new Date('2026-11-25T03:00:00Z');
  const lido = lerProduto(
    pagina({ ld: ld('999', 'Outro', 'X'), preco: '1.00' }),
  );
  igual(
    linhaParaGravar('1805', 'u', lido, agora).erro,
    'A página é de outro produto (999)',
  );
});

Deno.test('podeCorrer: só se a última tentativa foi há 12 h ou mais', () => {
  const agora = new Date('2026-11-26T04:30:00Z');
  igual(podeCorrer([], agora), true);
  igual(podeCorrer([null, null], agora), true);
  igual(podeCorrer(['2026-11-25T04:30:00Z', null], agora), true);
  igual(podeCorrer(['2026-11-25T16:30:00Z'], agora), true);
  igual(
    podeCorrer(['2026-11-25T04:30:00Z', '2026-11-25T16:31:00Z'], agora),
    false,
  );
});
