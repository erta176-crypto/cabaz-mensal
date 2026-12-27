import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/medir_texto.dart';
import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../data/repositorios.dart';
import '../../domain/estatisticas.dart';
import '../../domain/modelos.dart';
import '../estatisticas/cores.dart';
import '../shell/filtro_pilula.dart';
import '../shell/shell.dart';
import 'detalhe_compra.dart';
import 'eliminar_talao.dart';
import 'grafico_historico.dart';
import 'pesquisa.dart';

final _mesAno = DateFormat("MMMM 'de' y", 'pt_PT');
final _mesSo = DateFormat('MMMM', 'pt_PT');
final _diaMes = DateFormat('d MMM', 'pt_PT');
const _tabular = [FontFeature.tabularFigures()];

/// Chave do histórico. Os ids dos artigos vão juntos num texto porque as
/// listas não têm igualdade de valor.
typedef _ChaveHistorico = ({
  FiltroCompras filtro,
  String artigosChave,
  String? texto,
});

final _comprasHistoricoProvider = FutureProvider.autoDispose
    .family<List<CompraResumo>, _ChaveHistorico>(
      (ref, c) => refazerQuandoVoltarARede(
        ref,
        ref
            .watch(estatisticasRepositoryProvider)
            .compras(
              c.filtro,
              artigoIds: c.artigosChave.isEmpty
                  ? null
                  : c.artigosChave.split(','),
              texto: c.texto,
            ),
      ),
    );

/// Histórico: compras antigas, só para consulta (precisa de rede).
class HistoricoPage extends ConsumerStatefulWidget {
  const HistoricoPage({super.key});

  @override
  ConsumerState<HistoricoPage> createState() => _HistoricoPageState();
}

class _HistoricoPageState extends ConsumerState<HistoricoPage> {
  Periodo _periodo = Periodo.ultimos12Meses;
  String? _lojaId;
  String _pesquisa = '';
  Timer? _espera;
  String? _selecionada;

  /// Pesquisa atrás da lupa do cabeçalho (fica aberta com texto).
  bool _pesquisaAberta = false;

  /// Mês tocado no mini-gráfico (null = o mês atual).
  DateTime? _mesEscolhido;

  /// Cabeçalho de cada mês na lista, para rolar até ele.
  final _chavesMes = <DateTime, GlobalKey>{};

  void _irParaMes(DateTime mes) {
    setState(() => _mesEscolhido = mes);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = _chavesMes[mes]?.currentContext;
      if (alvo == null || !alvo.mounted) return;
      final duracao = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300);
      // Só a lista: o Scrollable.ensureVisible mexe também no scroll de fora
      // (o do cabeçalho que encolhe), e essa animação anula a da lista.
      Scrollable.of(alvo).position.ensureVisible(
        alvo.findRenderObject()!,
        duration: duracao,
        curve: Curves.easeOut,
      );
    });
  }

  void _fecharPesquisa() {
    _espera?.cancel();
    setState(() {
      _pesquisaAberta = false;
      _pesquisa = '';
    });
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  void _escrever(String v) {
    _espera?.cancel();
    _espera = Timer(
      const Duration(milliseconds: 400),
      () => setState(() => _pesquisa = v),
    );
  }

  void _submeter(String v) {
    _espera?.cancel();
    setState(() => _pesquisa = v);
  }

  /// Elimina um talão (Fase 15, D4 e D5): confirma (salvo se já confirmado
  /// no detalhe), grava logo e mostra o aviso com "Anular", que o repõe.
  Future<void> _eliminar(
    CompraResumo c,
    Loja? loja, {
    bool confirmado = false,
  }) async {
    if (!confirmado) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DialogoEliminarTalao(compra: c, loja: loja),
      );
      if (ok != true || !mounted) return;
    }
    // O contentor e o aviso continuam válidos se o Histórico fechar antes
    // de o utilizador carregar em "Anular".
    final contentor = ProviderScope.containerOf(context, listen: false);
    final mensagens = ScaffoldMessenger.of(context);
    final dados = contentor.read(dadosRepositoryProvider);
    void atualizar() => contentor
      ..invalidate(_comprasHistoricoProvider)
      ..invalidate(painelProvider);

    try {
      await dados.eliminarCompra(c.id);
    } on ErroDados catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
      return;
    }
    if (mounted && _selecionada == c.id) setState(() => _selecionada = null);
    atualizar();
    mensagens
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Talão eliminado.'),
          duration: const Duration(seconds: 5),
          persist: false,
          action: SnackBarAction(
            label: 'Anular',
            onPressed: () async {
              try {
                await dados.reporCompra(c.id);
              } on ErroDados catch (e) {
                mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
                return;
              }
              atualizar();
            },
          ),
        ),
      );
  }

  /// "Contar sem talão" ou "Esperar pelo talão" (Fase 18; só com rede).
  Future<void> _definirEspera(CompraResumo c, bool valor) async {
    final contentor = ProviderScope.containerOf(context, listen: false);
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await contentor
          .read(dadosRepositoryProvider)
          .definirEsperaTalao(c.id, valor);
    } on ErroDados catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
      return;
    }
    contentor
      ..invalidate(_comprasHistoricoProvider)
      ..invalidate(painelProvider);
  }

  /// A ação escolhida no "⋮" de um talão. [confirmado]: a eliminação já foi
  /// confirmada no detalhe.
  Future<void> _executar(
    AcaoTalao acao,
    CompraResumo c,
    Loja? loja, {
    bool confirmado = false,
  }) => switch (acao) {
    AcaoTalao.eliminar => _eliminar(c, loja, confirmado: confirmado),
    AcaoTalao.contarSemTalao => _definirEspera(c, false),
    AcaoTalao.esperarPeloTalao => _definirEspera(c, true),
  };

  _ChaveHistorico _chave() {
    final termos = termosPesquisa(
      _pesquisa,
      ref.watch(artigosProvider).value ?? const [],
      ref.watch(aliasesProvider).value ?? const {},
    );
    return (
      filtro: (periodo: _periodo, lojaId: _lojaId),
      artigosChave: termos.artigoIds.join(','),
      texto: termos.texto,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lojas = ref.watch(lojasProvider).value ?? const <Loja>[];
    final chave = _chave();
    final compras = ref.watch(_comprasHistoricoProvider(chave));
    Widget lista(bool largo) => compras.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (erro, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$erro', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    ref.invalidate(_comprasHistoricoProvider(chave)),
                child: const Text('Tentar outra vez'),
              ),
            ],
          ),
        ),
      ),
      data: (c) => LayoutBuilder(
        builder: (context, limites) =>
            _lista(context, c, lojas, largo, limites.maxWidth),
      ),
    );

    final selecionada = compras.value
        ?.where((c) => c.id == _selecionada)
        .firstOrNull;

    final cores = CoresCabaz.of(context);
    final hoje = DateTime.now();
    final meses = mesesDoGrafico(_periodo, hoje);
    final totais = {
      for (final g in porMes(compras.value ?? const [])) g.mes: g.totalCent,
    };

    return Pagina(
      titulo: 'Histórico',
      encolheAoRolar: true,
      acoes: [
        IconButton(
          icon: Icon(_pesquisaAberta ? Icons.search_off : Icons.search),
          tooltip: _pesquisaAberta ? 'Fechar a pesquisa' : 'Pesquisar',
          style: estiloBotaoSobreGradiente(cores),
          onPressed: _pesquisaAberta
              ? _fecharPesquisa
              : () => setState(() => _pesquisaAberta = true),
        ),
      ],
      heroi: compras.hasValue && meses.length > 1
          ? MiniGraficoMeses(
              meses: [for (final m in meses) (mes: m, cent: totais[m] ?? 0)],
              selecionado: _mesEscolhido ?? DateTime(hoje.year, hoje.month),
              aoTocar: _irParaMes,
            )
          : null,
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
      pesquisa: _pesquisaAberta
          ? CampoPesquisa(
              dica: 'Artigo ou texto do talão',
              aoEscrever: _escrever,
              aoSubmeter: _submeter,
              autofocus: true,
            )
          : null,
      // Duas colunas só se couberem a lista (420) e o detalhe (320): não
      // basta o ecrã ser largo, o menu fixo também ocupa largura.
      corpo: LayoutBuilder(
        builder: (context, c) {
          final largo = c.maxWidth >= 420 + 1 + 320;
          return largo
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 420, child: lista(true)),
                    const VerticalDivider(width: 1),
                    // O detalhe rola sozinho: o controlador do cabeçalho que
                    // encolhe fica só para a lista.
                    Expanded(
                      child: PrimaryScrollController.none(
                        child: selecionada == null
                            ? const Center(child: Text('Escolhe uma compra.'))
                            : DetalheCompra(
                                key: ValueKey(selecionada.id),
                                compra: selecionada,
                              ),
                      ),
                    ),
                  ],
                )
              : lista(false);
        },
      ),
    );
  }

  Widget _lista(
    BuildContext context,
    List<CompraResumo> compras,
    List<Loja> lojas,
    bool largo,
    double largura,
  ) {
    if (compras.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _pesquisa.trim().isEmpty
                ? 'Não há compras neste período.'
                : 'Nenhuma compra encontrada.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    final porId = {for (final l in lojas) l.id: l};
    final esteAno = DateTime.now().year;
    final valoresPorBaixo = _valoresPorBaixo(context, largura, compras, porId);

    // Um cartão por mês: cabeçalho (mês, nº de compras e total) e as
    // compras, separadas por um divisor suave.
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        for (final g in porMes(compras))
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(
                color: tema.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(CoresCabaz.raioCartao),
                border: tema.brightness == Brightness.dark
                    ? Border.all(color: Cores.contornoCartaoEscuro)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: cores.sombraCartao.withValues(alpha: 0.08),
                    offset: const Offset(0, 1),
                    blurRadius: 3,
                  ),
                  BoxShadow(
                    color: cores.sombraCartao.withValues(alpha: 0.06),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: KeyedSubtree(
                      key: _chavesMes.putIfAbsent(g.mes, GlobalKey.new),
                      child: _cabecalhoMes(g, esteAno),
                    ),
                  ),
                  SliverList.separated(
                    itemCount: g.compras.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: 12 + LogoLoja.tamanho + 12,
                      color: cores.divisorSuave,
                    ),
                    itemBuilder: (_, i) => _linhaCompra(
                      g.compras[i],
                      porId[g.compras[i].lojaId],
                      largo,
                      valoresPorBaixo: valoresPorBaixo,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 4)),
                ],
              ),
            ),
          ),
        // Espaço para o botão flutuante não tapar a última compra.
        const SliverToBoxAdapter(child: SizedBox(height: 88)),
      ],
    );
  }

  Widget _cabecalhoMes(MesDoHistorico g, int esteAno) {
    final tema = Theme.of(context);
    final n = g.nCompras;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (g.mes.year == esteAno ? _mesSo : _mesAno).format(g.mes),
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$n ${n == 1 ? 'compra' : 'compras'}',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatarCent(g.totalCent),
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontFeatures: _tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Com letra grande, os valores passam para baixo do nome quando algum nome
  /// de loja, ou alguma palavra do local, não cabe inteiro ao lado deles. Vale
  /// para a lista toda, para as linhas ficarem iguais. Até 130 % nada muda.
  bool _valoresPorBaixo(
    BuildContext context,
    double largura,
    List<CompraResumo> compras,
    Map<String, Loja> lojas,
  ) {
    if (MediaQuery.textScalerOf(context).scale(16) <= 16 * 1.3) return false;
    final texto = Theme.of(context).textTheme;
    var valores = 0.0;
    var nomes = 0.0;
    for (final cent in {for (final c in compras) c.totalCent}) {
      valores = max(
        valores,
        medirTexto(context, formatarCent(cent), _estiloTotal(texto)).width,
      );
    }
    for (final (loja, local) in {
      for (final c in compras) (_nomeLoja(lojas[c.lojaId]), c.local),
    }) {
      nomes = max(nomes, medirTexto(context, loja, _estiloLoja(texto)).width);
      if (localSemLoja(local, loja) case final l?) {
        nomes = max(nomes, larguraMaiorPalavra(context, l, texto.bodySmall!));
      }
    }
    // Margens da lista e da linha, logótipo, intervalos, "⋮" e aviso.
    final livre =
        largura -
        24 -
        12 -
        LogoLoja.tamanho -
        12 -
        8 -
        valores -
        48 -
        (compras.any((c) => c.rever) ? 24 : 0);
    return nomes > livre;
  }

  String _nomeLoja(Loja? loja) => loja?.nome ?? 'Loja apagada';

  TextStyle _estiloLoja(TextTheme t) =>
      t.bodyLarge!.copyWith(fontWeight: FontWeight.w600);

  TextStyle _estiloTotal(TextTheme t) => t.titleSmall!.copyWith(
    fontWeight: FontWeight.bold,
    fontFeatures: _tabular,
  );

  Widget _linhaCompra(
    CompraResumo c,
    Loja? loja,
    bool largo, {
    required bool valoresPorBaixo,
  }) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final nomeLoja = _nomeLoja(loja);
    final valores = [
      Text(formatarCent(c.totalCent), style: _estiloTotal(tema.textTheme)),
      if (c.poupancaCent > 0)
        Text(
          '−${formatarCent(c.poupancaCent)}',
          semanticsLabel: 'poupou ${formatarCent(c.poupancaCent)}',
          style: tema.textTheme.labelSmall?.copyWith(
            color: CoresCabaz.of(context).ok,
            fontWeight: FontWeight.w600,
            fontFeatures: _tabular,
          ),
        ),
    ];
    final local = localSemLoja(c.local, nomeLoja);
    final selecionada = largo && c.id == _selecionada;
    return Semantics(
      // No ecrã estreito nada fica selecionado: sem estado, para o leitor de
      // ecrã não dizer "não selecionado" em cada compra.
      selected: largo ? selecionada : null,
      child: Material(
        color: selecionada ? esquema.secondaryContainer : Colors.transparent,
        shape: selecionada
            ? RoundedRectangleBorder(
                side: BorderSide(color: esquema.primary, width: 2),
                borderRadius: BorderRadius.circular(8),
              )
            : null,
        child: InkWell(
          onTap: () => _abrir(c, loja, largo),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
            child: Row(
              children: [
                LogoLoja(
                  nome: nomeLoja,
                  cor: loja == null
                      ? esquema.primary
                      : corDaLoja(loja, esquema),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nomeLoja,
                        maxLines: valoresPorBaixo ? null : 1,
                        overflow: valoresPorBaixo
                            ? null
                            : TextOverflow.ellipsis,
                        style: _estiloLoja(tema.textTheme),
                      ),
                      Text(
                        [
                          _diaMes.format(c.data),
                          ?local,
                          '${c.nLinhas} art.',
                        ].join(' · '),
                        maxLines: valoresPorBaixo ? null : 2,
                        overflow: valoresPorBaixo
                            ? null
                            : TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                      if (valoresPorBaixo)
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: valores,
                        ),
                      if (c.esperaTalao) const MarcaFaltaTalao(),
                    ],
                  ),
                ),
                if (c.rever)
                  Tooltip(
                    message: avisoRever,
                    child: Icon(Icons.error_outline, color: esquema.error),
                  ),
                if (!valoresPorBaixo) ...[
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: valores,
                  ),
                ],
                MenuTalao(
                  compra: c,
                  aoEscolher: (acao) => _executar(acao, c, loja),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _abrir(CompraResumo c, Loja? loja, bool largo) async {
    if (largo) {
      setState(() => _selecionada = c.id);
      return;
    }
    // O detalhe devolve a ação escolhida no seu "⋮".
    final acao = await Navigator.of(context).push<AcaoTalao>(
      MaterialPageRoute(builder: (_) => DetalheCompraPage(compra: c)),
    );
    if (acao != null && mounted) {
      await _executar(acao, c, loja, confirmado: true);
    }
  }
}
