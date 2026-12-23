import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ficheiros/guardar_ficheiro.dart';
import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../domain/estatisticas.dart';
import '../../domain/modelos.dart';
import '../../domain/orcamento.dart';
import '../../domain/preferencias.dart';
import '../estatisticas/cores.dart';
import '../shell/filtro_pilula.dart';
import '../shell/shell.dart';
import 'adicionar_artigo.dart';
import 'concluir_compra_page.dart';
import '../artigos/ver_artigo.dart';
import 'dialogos_lista.dart';
import 'folha_sugestao.dart';
import 'folha_texto_lista.dart';
import 'lista_logica.dart';
import '../../export/escrever_pdf.dart';
import '../../export/texto_lista.dart';

class ListaPage extends ConsumerStatefulWidget {
  const ListaPage({super.key});

  @override
  ConsumerState<ListaPage> createState() => _ListaPageState();
}

class _ListaPageState extends ConsumerState<ListaPage> {
  void _mensagem(String texto, {SnackBarAction? acao}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          action: acao,
          persist: false,
          duration: const Duration(seconds: 5),
        ),
      );
  }

  Preferencias get _prefs =>
      ref.read(preferenciasProvider).value ?? const Preferencias();

  Future<void> _guardarPrefs(Preferencias p) =>
      ref.read(preferenciasRepositoryProvider).guardar(p);

  Future<void> _executar(AcaoGesto acao, LinhaLista l) async {
    final repo = ref.read(listaRepositoryProvider);
    switch (acao) {
      case AcaoGesto.marcarComprado:
        await repo.marcarComprado(l.item, comprado: !l.item.comprado);
      case AcaoGesto.removerDaLista:
        final anterior = l.item;
        await repo.definirIncluido(l.item, incluido: false);
        if (!mounted) return;
        _mensagem(
          '"${l.artigo.nome}" removido da lista.',
          acao: SnackBarAction(
            label: 'Anular',
            onPressed: () => repo.repor(anterior),
          ),
        );
      case AcaoGesto.alterarQuantidade:
        await _alterarQuantidade(l);
      case AcaoGesto.nada:
        break;
    }
  }

  Future<void> _alterarQuantidade(LinhaLista l) async {
    final planear = _prefs.modo == ModoLista.planear;
    final qtd = await showDialog<num>(
      context: context,
      builder: (_) => DialogoQuantidade(
        titulo: planear ? 'Quantidade habitual' : 'Quantidade',
        artigo: l.artigo,
        inicial: planear ? l.item.qtdPadrao : l.item.qtd,
      ),
    );
    if (qtd == null) return;
    final repo = ref.read(listaRepositoryProvider);
    if (planear) {
      await repo.alterarQtdPadrao(l.item, qtd);
    } else {
      await repo.alterarQtd(l.item, qtd);
    }
  }

  Future<void> _verArtigo(LinhaLista l) => showDialog<void>(
    context: context,
    builder: (_) => DialogoVerArtigo(artigo: l.artigo),
  );

  Future<void> _alternarGrupo(String chave) {
    final p = _prefs;
    final fechados = {...p.gruposFechados};
    if (!fechados.remove(chave)) fechados.add(chave);
    return _guardarPrefs(p.copyWith(gruposFechados: fechados));
  }

  Future<void> _partilhar(
    ListaMontada lista,
    List<Categoria> categorias, {
    required bool pdf,
  }) async {
    final linhas = linhasParaTexto(lista, categorias);
    if (linhas.isEmpty) {
      _mensagem('Não há artigos por comprar na lista.');
      return;
    }
    final lojaId = _prefs.lojaId;
    final loja = lista.secoes.length == 1 && lojaId != null
        ? lista.secoes.single.loja.nome
        : null;
    final hoje = DateTime.now();
    final nome = 'cabaz-lista-${dataIso(hoje)}';
    if (pdf) {
      final letra = await rootBundle.load('assets/fonts/InstrumentSans.ttf');
      final bytes = await pdfLista(
        titulo: tituloLista(loja: loja, data: hoje),
        blocos: blocosLista(linhas, mostrarLoja: loja == null),
        letra: letra.buffer.asUint8List(),
      );
      await guardarBytes('$nome.pdf', bytes);
      return;
    }
    final texto = textoLista(linhas, loja: loja, data: hoje);
    await Clipboard.setData(ClipboardData(text: texto));
    final descarregado = await partilharTexto(nome, texto);
    if (descarregado && mounted) {
      _mensagem('Lista copiada e descarregada em .txt.');
    }
  }

  Future<void> _adicionar(List<Loja> lojas) async {
    final r = await showModalBottomSheet<String>(
      context: context,
      // Por cima da barra e do "+".
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => AdicionarArtigoSheet(lojaInicial: _prefs.lojaId),
    );
    if (r != null && mounted) _mensagem(r);
  }

  void _concluir() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ConcluirCompraPage(lojaId: _prefs.lojaId),
    ),
  );

  Future<void> _sugerir() async {
    final repo = ref.read(listaRepositoryProvider);
    final linhas = await abrirFolhaSugestao(context);
    if (linhas == null || linhas.isEmpty || !mounted) return;
    for (final (l, qtd) in linhas) {
      await repo.incluir(lojaId: l.loja.id, artigoId: l.artigo.id, qtd: qtd);
    }
    if (!mounted) return;
    final n = linhas.length;
    _mensagem(
      n == 1 ? '1 artigo junto à lista.' : '$n artigos juntos à lista.',
      acao: SnackBarAction(
        label: 'Anular',
        onPressed: () {
          for (final (l, qtd) in linhas) {
            final anterior = l.anterior;
            if (anterior != null) {
              repo.repor(anterior);
            } else {
              repo.definirIncluido(
                ItemLista(
                  id: null,
                  lojaId: l.loja.id,
                  artigoId: l.artigo.id,
                  qtdPadrao: qtd,
                  incluido: true,
                ),
                incluido: false,
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _juntarTexto() async {
    final repo = ref.read(listaRepositoryProvider);
    final linhas = await abrirFolhaTextoLista(
      context,
      lojaInicial: _prefs.lojaId,
    );
    if (linhas == null || linhas.isEmpty || !mounted) return;
    for (final l in linhas) {
      await repo.incluir(lojaId: l.lojaId, artigoId: l.artigo.id, qtd: l.qtd);
    }
    if (!mounted) return;
    final n = linhas.length;
    _mensagem(
      n == 1 ? '1 artigo junto à lista.' : '$n artigos juntos à lista.',
      acao: SnackBarAction(
        label: 'Anular',
        onPressed: () {
          for (final l in linhas) {
            final anterior = l.anterior;
            if (anterior != null) {
              repo.repor(anterior);
            } else {
              repo.definirIncluido(
                ItemLista(
                  id: null,
                  lojaId: l.lojaId,
                  artigoId: l.artigo.id,
                  qtdPadrao: l.qtd,
                  incluido: true,
                ),
                incluido: false,
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lojas = ref.watch(lojasProvider);
    final categorias = ref.watch(categoriasProvider);
    final artigos = ref.watch(artigosProvider);
    final itens = ref.watch(itensListaProvider);
    final precos = ref.watch(precosAtuaisProvider);
    final prefsAsync = ref.watch(preferenciasProvider);

    final pronto = [
      lojas,
      categorias,
      artigos,
      itens,
      precos,
      prefsAsync,
    ].every((a) => a.hasValue);

    if (!pronto) {
      return const Pagina(
        titulo: 'Lista do mês',
        corpo: Center(child: CircularProgressIndicator()),
      );
    }

    final prefs = prefsAsync.value!;
    final ativas = lojas.value!.where((l) => !l.arquivada).toList();
    final lista = montarLista(
      lojas: lojas.value!,
      categorias: categorias.value!,
      artigos: artigos.value!,
      itens: itens.value!,
      precos: precos.value!,
      preferencias: prefs,
    );
    final planear = prefs.modo == ModoLista.planear;
    final falta = _faltaOrcamento(ref);
    final semHeroi = ativas.isEmpty || (lista.linhas.isEmpty && falta == null);

    return Pagina(
      titulo: 'Lista do mês',
      filtros: _menus(prefs, ativas, _guardarPrefs),
      encolheAoRolar: true,
      heroi: semHeroi
          ? null
          : _HeroiLista(
              lista: lista,
              planear: planear,
              faltaOrcamentoCent: falta,
            ),
      acoes: [
        IconButton(
          tooltip: 'Lista a partir de texto',
          icon: const Icon(Icons.edit_note),
          onPressed: _juntarTexto,
        ),
        IconButton(
          tooltip: 'Sugerir lista do mês',
          icon: const Icon(Icons.auto_awesome_outlined),
          onPressed: _sugerir,
        ),
        PopupMenuButton<bool>(
          tooltip: 'Partilhar lista',
          icon: const Icon(Icons.share_outlined),
          onSelected: (pdf) => _partilhar(lista, categorias.value!, pdf: pdf),
          itemBuilder: (_) => const [
            PopupMenuItem(value: false, child: Text('Partilhar texto')),
            PopupMenuItem(value: true, child: Text('Partilhar PDF')),
          ],
        ),
      ],
      corpo: ConteudoCentrado(
        child: ativas.isEmpty
            ? const _Vazio(
                'Ainda não há lojas. Importa os teus dados em '
                '"Importar e exportar" ou cria uma loja em "Artigos".',
              )
            : lista.linhas.isEmpty
            ? _Vazio(
                planear
                    ? 'Ainda não há artigos habituais nesta loja. '
                          'Usa "Adicionar artigo".'
                    : 'A lista está vazia. Usa "Adicionar artigo" ou '
                          'o modo Planear.',
              )
            : _Conteudo(
                lista: lista,
                prefs: prefs,
                aoGesto: _executar,
                aoAlternarGrupo: _alternarGrupo,
                aoAlterarQtd: _alterarQuantidade,
                aoVer: _verArtigo,
              ),
      ),
      rodape: ativas.isEmpty
          ? null
          : _Rodape(
              planear: planear,
              aoAdicionar: () => _adicionar(ativas),
              aoConcluir: lista.nComprados == 0 ? null : _concluir,
            ),
    );
  }
}

/// Quanto falta do orçamento total do mês atual (negativo = passou), ou
/// null se o mês não tem orçamento ou ainda não há o gasto do mês.
int? _faltaOrcamento(WidgetRef ref) {
  final hoje = DateTime.now();
  final mes = DateTime(hoje.year, hoje.month);
  final total = (ref.watch(orcamentosProvider).value ?? const <Orcamento>[])
      .where((o) => o.mes == mes && o.categoriaId == null)
      .firstOrNull;
  if (total == null) return null;
  final gasto = ref
      .watch(painelProvider((periodo: Periodo.esteMes, lojaId: null)))
      .value
      ?.dados
      .totalCent;
  return gasto == null ? null : total.valorCent - gasto;
}

List<Widget> _menus(
  Preferencias prefs,
  List<Loja> lojas,
  Future<void> Function(Preferencias) aoMudar,
) => [
  FiltroPilula<String?>(
    rotulo: 'Loja',
    icone: Icons.storefront,
    valor: lojas.any((l) => l.id == prefs.lojaId) ? prefs.lojaId : null,
    opcoes: {null: 'Todas as lojas', for (final l in lojas) l.id: l.nome},
    aoMudar: (v) => aoMudar(prefs.copyWith(lojaId: () => v)),
  ),
  FiltroPilula<Organizar>(
    rotulo: 'Organizar',
    icone: Icons.sort,
    valor: prefs.organizar,
    opcoes: {for (final o in Organizar.values) o: o.rotulo},
    aoMudar: (v) => aoMudar(prefs.copyWith(organizar: v)),
  ),
  FiltroPilula<ModoLista>(
    rotulo: 'Modo',
    icone: Icons.checklist,
    valor: prefs.modo,
    opcoes: {for (final m in ModoLista.values) m: m.rotulo},
    aoMudar: (v) => aoMudar(prefs.copyWith(modo: v)),
  ),
];

class _Conteudo extends ConsumerWidget {
  const _Conteudo({
    required this.lista,
    required this.prefs,
    required this.aoGesto,
    required this.aoAlternarGrupo,
    required this.aoAlterarQtd,
    required this.aoVer,
  });

  final ListaMontada lista;
  final Preferencias prefs;
  final Future<void> Function(AcaoGesto, LinhaLista) aoGesto;
  final Future<void> Function(String chave) aoAlternarGrupo;
  final Future<void> Function(LinhaLista) aoAlterarQtd;
  final Future<void> Function(LinhaLista) aoVer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variasLojas = lista.secoes.length > 1;
    final porCategoria = prefs.organizar == Organizar.porCategoria;
    final planear = prefs.modo == ModoLista.planear;
    final tema = Theme.of(context);

    final filhos = <Widget>[];
    for (final s in lista.secoes) {
      if (s.linhas.isEmpty) continue;
      if (variasLojas) {
        filhos.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 7,
                  backgroundColor: corDaLoja(s.loja, tema.colorScheme),
                ),
                const SizedBox(width: 10),
                Text(s.loja.nome, style: tema.textTheme.titleLarge),
              ],
            ),
          ),
        );
      }
      for (final g in s.grupos) {
        final fechado = porCategoria && prefs.gruposFechados.contains(g.chave);
        filhos.add(
          _CartaoGrupo(
            grupo: g,
            // Sem organizar por categoria, o grupo não tem cabeçalho.
            cabecalho: porCategoria,
            fechado: fechado,
            aoTocar: () => aoAlternarGrupo(g.chave),
            linhas: [
              if (!fechado)
                for (final l in g.linhas)
                  planear
                      ? _LinhaPlanear(
                          linha: l,
                          aoAlterarQtd: aoAlterarQtd,
                          aoVer: aoVer,
                        )
                      : _LinhaSupermercado(
                          linha: l,
                          prefs: prefs,
                          aoGesto: aoGesto,
                          aoAlterarQtd: aoAlterarQtd,
                          aoVer: aoVer,
                        ),
            ],
          ),
        );
      }
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      itemCount: filhos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => filhos[i],
    );
  }
}

/// Grupo da lista num cartão: faixa de 4 px na cor da categoria, nome,
/// "comprados/total" e, fechado, os primeiros artigos.
class _CartaoGrupo extends StatelessWidget {
  const _CartaoGrupo({
    required this.grupo,
    required this.cabecalho,
    required this.fechado,
    required this.aoTocar,
    required this.linhas,
  });

  final GrupoLista grupo;
  final bool cabecalho;
  final bool fechado;
  final VoidCallback aoTocar;
  final List<Widget> linhas;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = coresCategoria(
      grupo.chave.endsWith('|$semCategoria') ? null : grupo.titulo,
      tema.brightness,
    );
    final topo = InkWell(
      onTap: aoTocar,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    grupo.titulo,
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (fechado)
                    Text(
                      grupo.previsao(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${grupo.comprados}/${grupo.linhas.length}',
              style: tema.textTheme.labelLarge?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Icon(
              fechado ? Icons.expand_more : Icons.expand_less,
              semanticLabel: fechado ? 'Abrir grupo' : 'Fechar grupo',
            ),
          ],
        ),
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [if (cabecalho) topo, ...linhas],
          ),
          if (cabecalho)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: cores.realce),
            ),
        ],
      ),
    );
  }
}

/// Totais no cabeçalho azul: no supermercado o que está no carrinho, o
/// estimado, o orçamento e a barra de progresso; no Planear só o estimado e o
/// orçamento.
class _HeroiLista extends StatelessWidget {
  const _HeroiLista({
    required this.lista,
    required this.planear,
    this.faltaOrcamentoCent,
  });

  final ListaMontada lista;
  final bool planear;

  /// Quanto falta do orçamento do mês (null = sem orçamento).
  final int? faltaOrcamentoCent;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    const tabular = [FontFeature.tabularFigures()];
    final texto = tema.textTheme.bodyMedium?.copyWith(
      color: cores.sobreGradiente,
      fontFeatures: tabular,
    );
    final valor = tema.textTheme.titleMedium?.copyWith(
      color: cores.sobreGradiente,
      fontWeight: FontWeight.bold,
      fontFeatures: tabular,
    );
    final n = lista.nIncluidos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 4,
          children: [
            if (!planear)
              Text.rich(
                TextSpan(
                  text: 'No carrinho ',
                  children: [
                    TextSpan(text: '${lista.nComprados} de $n', style: valor),
                    TextSpan(
                      text: ' · ${formatarCent(lista.totalCarrinhoCent)}',
                    ),
                  ],
                ),
                style: texto,
              ),
            Text.rich(
              TextSpan(
                text: 'Estimado ',
                children: [
                  TextSpan(
                    text: formatarCent(lista.totalEstimadoCent),
                    style: valor,
                  ),
                ],
              ),
              style: texto,
            ),
          ],
        ),
        if (faltaOrcamentoCent case final falta?) ...[
          const SizedBox(height: 4),
          _LinhaOrcamento(
            faltaCent: falta,
            estimadoCent: lista.totalEstimadoCent,
          ),
        ],
        if (!planear) ...[
          const SizedBox(height: 8),
          Semantics(
            label: '${lista.nComprados} de $n artigos no carrinho',
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: n == 0 ? 0 : lista.nComprados / n,
                minHeight: 6,
                color: cores.anelOk,
                backgroundColor: cores.brancoSobreAzul25,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "Orçamento: faltam X · após a lista: Y" (Y = falta − estimado), com aviso
/// quando Y é negativo (o vermelho do tema não se lê sobre o azul).
class _LinhaOrcamento extends StatelessWidget {
  const _LinhaOrcamento({required this.faltaCent, required this.estimadoCent});

  final int faltaCent;
  final int estimadoCent;

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final depois = faltaCent - estimadoCent;
    final passa = depois < 0;
    final cor = passa ? cores.anelPassou : cores.sobreGradiente;
    final agora = faltaCent >= 0
        ? 'faltam ${formatarCent(faltaCent)}'
        : 'passou ${formatarCent(-faltaCent)}';
    final resto = passa ? '−${formatarCent(-depois)}' : formatarCent(depois);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (passa) ...[
          Icon(
            Icons.warning_amber_rounded,
            size: 18,
            applyTextScaling: true,
            color: cor,
            semanticLabel: 'Aviso',
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            'Orçamento: $agora · após a lista: $resto',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: cor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

String _subtitulo(LinhaLista l, {bool habitual = false}) {
  final qtd = formatarQtd(
    habitual ? l.item.qtdPadrao : l.item.qtd,
    l.artigo.unidade,
  );
  if (l.precoCent == null) return '$qtd · sem preço';
  final porKg = l.artigo.unidade == Unidade.kg ? '/kg' : '';
  final estimado = l.estimadoCent;
  return '$qtd · ${formatarCent(l.precoCent!)}$porKg'
      '${estimado == null ? '' : ' · ≈ ${formatarCent(estimado)}'}';
}

class _MenuLinha extends StatelessWidget {
  const _MenuLinha({
    required this.linha,
    required this.aoAlterarQtd,
    required this.aoVer,
    required this.aoRemover,
  });

  final LinhaLista linha;
  final Future<void> Function(LinhaLista) aoAlterarQtd;
  final Future<void> Function(LinhaLista) aoVer;
  final VoidCallback? aoRemover;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    icon: const Icon(Icons.more_vert),
    tooltip: 'Ações',
    onSelected: (a) => switch (a) {
      'qtd' => aoAlterarQtd(linha),
      'ver' => aoVer(linha),
      _ => aoRemover?.call(),
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'qtd', child: Text('Alterar quantidade')),
      const PopupMenuItem(value: 'ver', child: Text('Ver artigo')),
      if (aoRemover != null)
        const PopupMenuItem(value: 'remover', child: Text('Remover da lista')),
    ],
  );
}

class _LinhaSupermercado extends StatelessWidget {
  const _LinhaSupermercado({
    required this.linha,
    required this.prefs,
    required this.aoGesto,
    required this.aoAlterarQtd,
    required this.aoVer,
  });

  final LinhaLista linha;
  final Preferencias prefs;
  final Future<void> Function(AcaoGesto, LinhaLista) aoGesto;
  final Future<void> Function(LinhaLista) aoAlterarQtd;
  final Future<void> Function(LinhaLista) aoVer;

  Widget _fundo(BuildContext context, AcaoGesto acao, Alignment lado) {
    final cores = Theme.of(context).colorScheme;
    final (icone, cor) = switch (acao) {
      AcaoGesto.marcarComprado => (
        Icons.shopping_cart_checkout,
        CoresCabaz.of(context).ok,
      ),
      AcaoGesto.removerDaLista => (Icons.remove_circle_outline, cores.error),
      AcaoGesto.alterarQuantidade => (Icons.edit_outlined, cores.primary),
      AcaoGesto.nada => (Icons.block, cores.outline),
    };
    return Container(
      color: cor.withValues(alpha: 0.15),
      alignment: lado,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: cor),
          const SizedBox(width: 8),
          Text(acao.rotulo, style: TextStyle(color: cor)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = linha;
    final cores = Theme.of(context).colorScheme;
    final comprado = l.item.comprado;
    final direcao = switch ((prefs.direita, prefs.esquerda)) {
      (AcaoGesto.nada, AcaoGesto.nada) => DismissDirection.none,
      (AcaoGesto.nada, _) => DismissDirection.endToStart,
      (_, AcaoGesto.nada) => DismissDirection.startToEnd,
      _ => DismissDirection.horizontal,
    };

    return Dismissible(
      key: ValueKey('item-${l.item.lojaId}-${l.item.artigoId}'),
      direction: direcao,
      background: _fundo(context, prefs.direita, Alignment.centerLeft),
      secondaryBackground: _fundo(
        context,
        prefs.esquerda,
        Alignment.centerRight,
      ),
      // A ação é feita aqui e a linha fica: a cache atualiza a lista.
      confirmDismiss: (d) async {
        await aoGesto(
          d == DismissDirection.startToEnd ? prefs.direita : prefs.esquerda,
          l,
        );
        return false;
      },
      child: ListTile(
        onTap: () => aoGesto(prefs.tocar, l),
        leading: Icon(
          comprado ? Icons.check_circle : Icons.radio_button_unchecked,
          color: comprado ? CoresCabaz.of(context).ok : cores.outline,
        ),
        title: Text(
          l.artigo.nome,
          style: comprado
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: cores.onSurfaceVariant,
                )
              : null,
        ),
        subtitle: Text(_subtitulo(l)),
        trailing: _MenuLinha(
          linha: l,
          aoAlterarQtd: aoAlterarQtd,
          aoVer: aoVer,
          aoRemover: () => aoGesto(AcaoGesto.removerDaLista, l),
        ),
      ),
    );
  }
}

class _LinhaPlanear extends ConsumerWidget {
  const _LinhaPlanear({
    required this.linha,
    required this.aoAlterarQtd,
    required this.aoVer,
  });

  final LinhaLista linha;
  final Future<void> Function(LinhaLista) aoAlterarQtd;
  final Future<void> Function(LinhaLista) aoVer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = linha;
    final repo = ref.read(listaRepositoryProvider);
    return ListTile(
      onTap: () => aoAlterarQtd(l),
      leading: Switch(
        value: l.item.incluido,
        onChanged: (v) => v
            ? repo.incluir(
                lojaId: l.item.lojaId,
                artigoId: l.item.artigoId,
                qtd: l.item.qtdPadrao,
              )
            : repo.definirIncluido(l.item, incluido: false),
      ),
      title: Text(l.artigo.nome),
      subtitle: Text('Habitual: ${_subtitulo(l, habitual: true)}'),
      trailing: _MenuLinha(
        linha: l,
        aoAlterarQtd: aoAlterarQtd,
        aoVer: aoVer,
        aoRemover: l.item.incluido
            ? () => repo.definirIncluido(l.item, incluido: false)
            : null,
      ),
    );
  }
}

/// Rodapé fixo, numa linha: "+" (adicionar) e "Concluir compra". No modo
/// Planear só há "Adicionar". Os totais e o orçamento estão no cabeçalho.
class _Rodape extends StatelessWidget {
  const _Rodape({
    required this.planear,
    required this.aoAdicionar,
    required this.aoConcluir,
  });

  final bool planear;
  final VoidCallback aoAdicionar;
  final VoidCallback? aoConcluir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    const estilo = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
      minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)),
    );
    return Material(
      color: tema.colorScheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: tema.colorScheme.outlineVariant),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            10,
            16,
            max(12, ShellScope.folgaDe(context)),
          ),
          // Centrado e com a largura da lista no ecrã largo.
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: planear
                  ? FilledButton.tonalIcon(
                      style: estilo,
                      onPressed: aoAdicionar,
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar'),
                    )
                  : Row(
                      children: [
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(48),
                          ),
                          tooltip: 'Adicionar artigo',
                          onPressed: aoAdicionar,
                          icon: const Icon(Icons.add),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: estilo,
                            onPressed: aoConcluir,
                            child: const Text(
                              'Concluir compra',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(texto, textAlign: TextAlign.center),
    ),
  );
}
