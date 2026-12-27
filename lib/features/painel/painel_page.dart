import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/medir_texto.dart';
import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../domain/estatisticas.dart';
import '../../domain/modelos.dart';
import '../../domain/orcamento.dart';
import '../estatisticas/cores.dart';
import '../estatisticas/grafico_meses.dart';
import '../artigos/ver_artigo.dart';
import '../shell/filtro_pilula.dart';
import '../shell/shell.dart';
import 'folha_detalhe.dart';
import 'folha_orcamento.dart';
import 'graficos_painel.dart';
import 'orcamento_cartao.dart';
import 'previsao_fecho.dart';

final _hora = DateFormat('HH:mm', 'pt_PT');
final _nomeMes = DateFormat('MMMM', 'pt_PT');
final _mesDeAno = DateFormat("MMMM 'de' y", 'pt_PT');

/// Período por extenso, por cima do título de cada secção: "Em dezembro",
/// "De outubro a dezembro". O ano só aparece quando o intervalo apanha dois.
String contextoPeriodo(Periodo p, DateTime hoje, DateTime? primeiroMes) {
  switch (p) {
    case Periodo.esteMes:
      return 'Em ${_nomeMes.format(hoje)}';
    case Periodo.ultimos3Meses || Periodo.ultimos12Meses:
      final de = intervaloDe(p, hoje).de;
      final formato = de.year == hoje.year ? _nomeMes : _mesDeAno;
      return 'De ${formato.format(de)} a ${formato.format(hoje)}';
    case Periodo.esteAno:
      return 'Em ${hoje.year}';
    case Periodo.tudo:
      return primeiroMes == null
          ? p.rotulo
          : 'Desde ${_mesDeAno.format(primeiroMes)}';
  }
}

/// Painel: totais do período e da loja escolhidos, calculados no servidor.
class PainelPage extends ConsumerStatefulWidget {
  const PainelPage({super.key});

  @override
  ConsumerState<PainelPage> createState() => _PainelPageState();
}

class _PainelPageState extends ConsumerState<PainelPage> {
  Periodo _periodo = Periodo.esteMes;
  String? _lojaId;

  FiltroCompras get _filtro => (periodo: _periodo, lojaId: _lojaId);

  @override
  Widget build(BuildContext context) {
    final painel = ref.watch(painelProvider(_filtro));
    final lojas = ref.watch(lojasProvider).value ?? const <Loja>[];
    final dados = painel.value?.dados;

    return Pagina(
      titulo: 'Painel',
      cartoesSobreCabecalho: true,
      heroi: dados == null ? null : _heroi(dados),
      filtros: [
        FiltroPilula<Periodo>(
          rotulo: 'Período',
          icone: Icons.calendar_month,
          valor: _periodo,
          opcoes: {for (final p in Periodo.values) p: p.rotulo},
          aoMudar: (p) => setState(() => _periodo = p),
        ),
        FiltroPilula<String?>(
          rotulo: 'Loja',
          icone: Icons.storefront,
          valor: lojas.any((l) => l.id == _lojaId) ? _lojaId : null,
          opcoes: {null: 'Todas as lojas', for (final l in lojas) l.id: l.nome},
          aoMudar: (id) => setState(() => _lojaId = id),
        ),
      ],
      corpo: RefreshIndicator(
        onRefresh: () async {
          try {
            ref.invalidate(painelProvider(_filtro));
            await ref.read(painelProvider(_filtro).future);
          } on Object {
            // O erro já aparece no ecrã através do provider.
          }
        },
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              // Em cima pouca margem: os cartões sobem por cima do azul.
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                painel.when(
                  // Num cartão: o topo do corpo fica por cima do azul.
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (erro, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text('$erro', textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(painelProvider(_filtro)),
                            child: const Text('Tentar outra vez'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (r) => _conteudo(r, lojas),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// O orçamento é do mês inteiro: só com "Este mês" e todas as lojas.
  bool get _comOrcamento => _periodo == Periodo.esteMes && _lojaId == null;

  Widget _heroi(DadosPainel d) {
    final hoje = DateTime.now();
    final mes = DateTime(hoje.year, hoje.month);
    final doMes = [
      for (final o
          in ref.watch(orcamentosProvider).value ?? const <Orcamento>[])
        if (o.mes == mes) o,
    ];
    return HeroiPainel(
      rotulo: _periodo == Periodo.esteMes
          ? 'Gasto em ${_nomeMes.format(hoje)}'
          : 'Gasto · ${_periodo.rotulo}',
      totalCent: d.totalCent,
      orcamento: _comOrcamento && doMes.isNotEmpty
          ? compararOrcamento(doMes, d).total
          : null,
      aoTocarAnel: () => abrirFolhaOrcamento(context, hoje),
    );
  }

  Widget _conteudo(ResultadoPainel r, List<Loja> lojas) {
    final hoje = DateTime.now();
    final d = r.dados;
    final guardadoEm = r.guardadoEm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guardadoEm != null) _avisoCache(guardadoEm),
        _kpis(d),
        const SizedBox(height: 16),
        if (_comOrcamento) ...[
          PrevisaoFechoCartao(hoje: hoje),
          OrcamentoCartao(
            gasto: d,
            hoje: hoje,
            aoAbrir: () => abrirFolhaOrcamento(context, hoje),
          ),
          const SizedBox(height: 16),
        ],
        if (d.nCompras == 0)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Não há compras neste período.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._seccoes(d, lojas, daCache: guardadoEm != null),
      ],
    );
  }

  Widget _avisoCache(DateTime guardadoEm) {
    final esquema = Theme.of(context).colorScheme;
    final local = guardadoEm.toLocal();
    return Card(
      color: esquema.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.cloud_off, color: esquema.onTertiaryContainer),
        title: Text(
          'Dados de ${formatarData(local)} às ${_hora.format(local)}; '
          'sem rede.',
          style: TextStyle(color: esquema.onTertiaryContainer),
        ),
      ),
    );
  }

  /// Três cartões pequenos (o total está no herói). Numa linha se couberem
  /// com a letra atual; senão um por linha, sem encolher o texto.
  Widget _kpis(DadosPainel d) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final ok = CoresCabaz.of(context).ok;
    const margem = 12.0;
    final estiloValor = tema.textTheme.titleMedium!.copyWith(
      fontWeight: FontWeight.bold,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final estiloRotulo = tema.textTheme.labelSmall!.copyWith(
      color: esquema.onSurfaceVariant,
    );
    // Largura que a maior palavra dos rótulos e o maior valor pedem. Medida,
    // porque a escala da letra do Android não é linear (a letra pequena cresce
    // muito mais do que a grande).
    var minimo = 0.0;
    Widget cartao(
      String rotulo,
      String valor,
      IconData icone,
      Color fundo,
      Color cor, {
      Color? corValor,
    }) {
      minimo = [
        minimo,
        larguraMaiorPalavra(context, rotulo, estiloRotulo) + 2 * margem,
        larguraMaior(context, [valor], estiloValor) + 2 * margem,
      ].reduce(max);
      return Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CoresCabaz.raioKpi),
          side: tema.brightness == Brightness.dark
              ? const BorderSide(color: Cores.contornoCartaoEscuro)
              : BorderSide.none,
        ),
        child: Padding(
          padding: const EdgeInsets.all(margem),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: fundo,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icone, size: 14, color: cor),
              ),
              const SizedBox(height: 8),
              Text(valor, style: estiloValor.copyWith(color: corValor)),
              Text(rotulo, style: estiloRotulo),
            ],
          ),
        ),
      );
    }

    final cartoes = [
      cartao(
        'Compras',
        formatarInteiro(d.nCompras),
        Icons.receipt_long,
        esquema.primaryContainer,
        esquema.onPrimaryContainer,
      ),
      cartao(
        'Média por compra',
        formatarCent(d.mediaCent),
        Icons.shopping_basket_outlined,
        esquema.secondaryContainer,
        esquema.onSecondaryContainer,
      ),
      cartao(
        'Poupança',
        formatarCent(d.poupancaCent),
        Icons.savings_outlined,
        ok.withValues(alpha: 0.15),
        ok,
        corValor: ok,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final numaLinha = (c.maxWidth - 16) / 3 >= minimo;
        return numaLinha
            // Os três com a altura do mais alto (um rótulo pode partir).
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cartoes.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: cartoes[i]),
                    ],
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cartoes.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    cartoes[i],
                  ],
                ],
              );
      },
    );
  }

  List<Widget> _seccoes(
    DadosPainel d,
    List<Loja> lojas, {
    required bool daCache,
  }) {
    final esquema = Theme.of(context).colorScheme;
    final hoje = DateTime.now();
    final intervalo = intervaloDe(_periodo, hoje);
    final de = _periodo == Periodo.tudo && d.porMes.isNotEmpty
        ? d.porMes.first.mes
        : intervalo.de;
    final meses = mesesCompletos(d.porMes, de, intervalo.ate);

    final contexto = contextoPeriodo(
      _periodo,
      hoje,
      d.porMes.isEmpty ? null : d.porMes.first.mes,
    );

    final porId = {for (final l in lojas) l.id: l};
    final categorias = {
      for (final c
          in ref.watch(categoriasProvider).value ?? const <Categoria>[])
        c.id: c.nome,
    };
    final artigos = {
      for (final a in ref.watch(artigosProvider).value ?? const <Artigo>[])
        a.id: a,
    };
    final topo = categoriasTopo(d.porCategoria);
    final outras = d.porCategoria.skip(topo.topo.length);
    String rotuloCategoria(String? id) =>
        id == null ? 'Sem categoria' : categorias[id] ?? 'Categoria apagada';
    // Folha com os artigos da barra, no filtro do Painel (Fase 14).
    VoidCallback abrir(String rotulo, BarraPainel barra) =>
        () => abrirDetalhePainel(
          context,
          titulo: '$rotulo · ${_periodo.rotulo}',
          barra: barra,
          painelDaCache: daCache,
        );

    final brilho = Theme.of(context).brightness;
    final porLoja = _seccao(
      contexto,
      'Por loja',
      DonutLojas(
        itens: [
          for (final t in d.porLoja)
            (
              rotulo: porId[t.lojaId]?.nome ?? 'Loja apagada',
              cent: t.totalCent,
              cor: porId[t.lojaId] == null
                  ? esquema.primary
                  : corDaLoja(porId[t.lojaId]!, esquema),
              aoTocar: abrir(
                porId[t.lojaId]?.nome ?? 'Loja apagada',
                BarraPainel(filtro: _filtro, lojaId: t.lojaId),
              ),
            ),
        ],
      ),
    );
    final porCategoria = _seccao(
      contexto,
      'Por categoria',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinhasCategoria(
            itens: [
              for (final c in topo.topo)
                (
                  item: (
                    rotulo: rotuloCategoria(c.categoriaId),
                    cent: c.totalCent,
                    cor: esquema.primary,
                    aoTocar: abrir(
                      rotuloCategoria(c.categoriaId),
                      BarraPainel(
                        filtro: _filtro,
                        categoriaIds: [?c.categoriaId],
                        semCategoria: c.categoriaId == null,
                      ),
                    ),
                  ),
                  cores: coresCategoria(
                    c.categoriaId == null ? null : categorias[c.categoriaId],
                    brilho,
                  ),
                ),
              if (topo.outrasCent > 0)
                (
                  item: (
                    rotulo: 'Outras',
                    cent: topo.outrasCent,
                    cor: esquema.primary,
                    aoTocar: abrir(
                      'Outras',
                      BarraPainel(
                        filtro: _filtro,
                        categoriaIds: [for (final c in outras) ?c.categoriaId],
                        semCategoria: outras.any((c) => c.categoriaId == null),
                      ),
                    ),
                  ),
                  cores: coresCategoria(null, brilho),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Soma das linhas dos talões; pode diferir ligeiramente do total.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
    return [
      if (meses.length > 1)
        _seccao(
          contexto,
          'Gasto por mês',
          GraficoMeses(meses: meses, mesAtual: DateTime(hoje.year, hoje.month)),
        ),
      if (_lojaId == null)
        // Lado a lado só se houver espaço (não basta o ecrã ser largo: o
        // menu fixo também ocupa largura).
        LayoutBuilder(
          // Sem IntrinsicHeight: o donut escolhe o arranjo pela largura
          // (LayoutBuilder), que não sabe dar alturas intrínsecas.
          builder: (context, c) => c.maxWidth >= 700
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: porLoja),
                    const SizedBox(width: 8),
                    Expanded(child: porCategoria),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [porLoja, porCategoria],
                ),
        )
      else
        porCategoria,
      _seccao(
        contexto,
        'Artigos com mais gasto',
        Column(
          children: [
            for (final t in d.artigos)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(artigos[t.artigoId]?.nome ?? 'Artigo apagado'),
                subtitle: Text('${t.nLinhas}× comprado'),
                trailing: Text(formatarCent(t.totalCent)),
                onTap: artigos[t.artigoId] == null
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            DialogoVerArtigo(artigo: artigos[t.artigoId]!),
                      ),
              ),
          ],
        ),
      ),
    ];
  }

  /// Cartão com o título em dois níveis: o período, pequeno, e o nome.
  Widget _seccao(String contexto, String titulo, Widget conteudo) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contexto,
              style: tema.textTheme.bodySmall?.copyWith(
                color: CoresCabaz.of(context).realceTexto,
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                titulo,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            conteudo,
          ],
        ),
      ),
    );
  }
}
