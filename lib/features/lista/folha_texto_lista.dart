import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/modelos.dart';
import 'dialogos_lista.dart';
import 'lista_logica.dart' show formatarQtd;
import 'texto_lista_logica.dart';

/// Uma linha a juntar à lista: o artigo, a loja, a quantidade e o item que já
/// existia (para o "Anular").
class LinhaTextoJuntar {
  const LinhaTextoJuntar({
    required this.artigo,
    required this.lojaId,
    required this.qtd,
    this.anterior,
  });

  final Artigo artigo;
  final String lojaId;
  final num qtd;
  final ItemLista? anterior;
}

/// Abre a folha "Lista a partir de texto" (Fase 30, bloco B). Devolve as
/// linhas marcadas, já somadas por artigo, ou null se a folha for fechada sem
/// juntar.
Future<List<LinhaTextoJuntar>?> abrirFolhaTextoLista(
  BuildContext context, {
  String? lojaInicial,
}) => showModalBottomSheet<List<LinhaTextoJuntar>>(
  context: context,
  // Por cima da barra e do "+".
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.85,
    child: _FolhaTextoLista(lojaInicial: lojaInicial),
  ),
);

class _FolhaTextoLista extends ConsumerStatefulWidget {
  const _FolhaTextoLista({required this.lojaInicial});

  final String? lojaInicial;

  @override
  ConsumerState<_FolhaTextoLista> createState() => _FolhaTextoListaState();
}

class _FolhaTextoListaState extends ConsumerState<_FolhaTextoLista> {
  final _texto = TextEditingController();
  String? _lojaId;
  bool _passo2 = false;
  bool _cortado = false;
  List<PedidoTexto> _pedidos = const [];

  /// Escolhas do utilizador por linha: artigo, quantidade e marca. Quando não
  /// há escolha, valem os valores calculados (D6 e D7).
  final _artigoEscolhido = <int, String>{};
  final _quantidades = <int, num>{};
  final _marcadas = <int, bool>{};

  @override
  void initState() {
    super.initState();
    _lojaId = widget.lojaInicial;
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _procurar(String lojaId) {
    final r = lerTextoLista(_texto.text);
    setState(() {
      _pedidos = r.pedidos;
      _cortado = r.cortado;
      _passo2 = true;
      _artigoEscolhido.clear();
      _quantidades.clear();
      _marcadas.clear();
    });
  }

  void _mudarLoja(String lojaId) {
    if (lojaId == _lojaId) return;
    setState(() {
      _lojaId = lojaId;
      _artigoEscolhido.clear();
      _quantidades.clear();
      _marcadas.clear();
    });
  }

  void _escolherArtigo(int i, String artigoId) {
    setState(() {
      _artigoEscolhido[i] = artigoId;
      _quantidades.remove(i);
      _marcadas.remove(i);
    });
  }

  void _alternar(_LinhaTexto l) {
    setState(() => _marcadas[l.indice] = !l.marcada);
  }

  Future<void> _alterarQtd(_LinhaTexto l) async {
    final artigo = l.artigo;
    if (artigo == null) return;
    final qtd = await showDialog<num>(
      context: context,
      builder: (_) => DialogoQuantidade(
        titulo: 'Quantidade',
        artigo: artigo,
        inicial: l.qtd,
      ),
    );
    if (qtd == null || !mounted) return;
    // Mudar a quantidade marca a linha, como na sugestão da Fase 19.
    setState(() {
      _quantidades[l.indice] = qtd;
      _marcadas[l.indice] = true;
    });
  }

  List<_LinhaTexto> _calcular({
    required String lojaId,
    required List<Artigo> artigos,
    required Map<String, List<String>> aliases,
    required List<ItemLista> itens,
    required List<PrecoAtual> precos,
  }) {
    final itemPorChave = {
      for (final i in itens) '${i.lojaId}|${i.artigoId}': i,
    };
    final linhas = <_LinhaTexto>[];
    for (var i = 0; i < _pedidos.length; i++) {
      final pedido = _pedidos[i];
      final candidatos = candidatosPara(
        pedido,
        artigos: artigos,
        aliases: aliases,
        lojaId: lojaId,
        itens: itens,
        precos: precos,
      );
      final escolhido = _artigoEscolhido[i];
      final artigo =
          candidatos.where((a) => a.id == escolhido).firstOrNull ??
          candidatos.firstOrNull;
      final item = artigo == null ? null : itemPorChave['$lojaId|${artigo.id}'];
      final noCarrinho = item != null && item.incluido && item.comprado;
      linhas.add(
        _LinhaTexto(
          indice: i,
          pedido: pedido,
          candidatos: candidatos,
          artigo: artigo,
          item: item,
          qtd: artigo == null
              ? 1
              : _quantidades[i] ?? qtdParaArtigo(pedido, artigo, item),
          marcada: _marcadas[i] ?? !noCarrinho,
        ),
      );
    }
    return linhas;
  }

  List<LinhaTextoJuntar> _paraJuntar(List<_LinhaTexto> linhas, String lojaId) {
    final porArtigo = <String, LinhaTextoJuntar>{};
    for (final l in linhas) {
      final artigo = l.artigo;
      if (artigo == null || !l.marcada) continue;
      final atual = porArtigo[artigo.id];
      porArtigo[artigo.id] = LinhaTextoJuntar(
        artigo: artigo,
        lojaId: lojaId,
        qtd: (atual?.qtd ?? 0) + l.qtd,
        anterior: l.item,
      );
    }
    return porArtigo.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ativas = [
      for (final l in ref.watch(lojasProvider).value ?? const <Loja>[])
        if (!l.arquivada) l,
    ];
    final lojaId = ativas.any((l) => l.id == _lojaId)
        ? _lojaId
        : ativas.firstOrNull?.id;
    final artigos = ref.watch(artigosProvider);
    final aliases = ref.watch(aliasesProvider);
    final itens = ref.watch(itensListaProvider);
    final precos = ref.watch(precosAtuaisProvider);
    final pronto = [artigos, aliases, itens, precos].every((a) => a.hasValue);

    final linhas = _passo2 && lojaId != null && pronto
        ? _calcular(
            lojaId: lojaId,
            artigos: artigos.value!,
            aliases: aliases.value!,
            itens: itens.value!,
            precos: precos.value!,
          )
        : const <_LinhaTexto>[];
    // Artigos diferentes: as linhas do mesmo artigo juntam-se numa (D8).
    final marcadas = {
      for (final l in linhas)
        if (l.marcada) ?l.artigo?.id,
    }.length;

    final cabecalho = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Semantics(
          header: true,
          child: Text(
            'Lista a partir de texto',
            style: tema.textTheme.titleLarge,
          ),
        ),
      ),
      if (ativas.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: DropdownMenu<String>(
            label: const Text('Loja'),
            expandedInsets: EdgeInsets.zero,
            initialSelection: lojaId,
            onSelected: (v) {
              if (v != null) _mudarLoja(v);
            },
            dropdownMenuEntries: [
              for (final l in ativas)
                DropdownMenuEntry(value: l.id, label: l.nome),
            ],
          ),
        ),
    ];

    final Widget corpo;
    if (_passo2) {
      if (lojaId == null) {
        corpo = ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [...cabecalho, const _Centro('Cria primeiro uma loja.')],
        );
      } else if (!pronto) {
        corpo = ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            ...cabecalho,
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        );
      } else {
        corpo = _ListaTexto(
          cabecalho: cabecalho,
          linhas: linhas,
          cortado: _cortado,
          aoAlternar: _alternar,
          aoAlterarQtd: _alterarQtd,
          aoEscolherArtigo: _escolherArtigo,
        );
      }
    } else {
      corpo = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 8),
              children: [
                ...cabecalho,
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    key: const ValueKey('texto-lista'),
                    controller: _texto,
                    minLines: 6,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Um artigo por linha',
                      hintText: '2 leite\nbananas 1 kg\npão',
                      hintMaxLines: 3,
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: FilledButton(
              onPressed: lojaId == null || _texto.text.trim().isEmpty
                  ? null
                  : () => _procurar(lojaId),
              child: const Text('Procurar artigos'),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: corpo),
          if (_passo2)
            _Rodape(
              marcadas: marcadas,
              aoVoltar: () => setState(() => _passo2 = false),
              aoJuntar: lojaId == null || marcadas == 0
                  ? null
                  : () => Navigator.pop(context, _paraJuntar(linhas, lojaId)),
            ),
        ],
      ),
    );
  }
}

class _LinhaTexto {
  const _LinhaTexto({
    required this.indice,
    required this.pedido,
    required this.candidatos,
    required this.artigo,
    required this.item,
    required this.qtd,
    required this.marcada,
  });

  final int indice;
  final PedidoTexto pedido;
  final List<Artigo> candidatos;
  final Artigo? artigo;
  final ItemLista? item;
  final num qtd;
  final bool marcada;

  String get sufixo {
    final i = item;
    final a = artigo;
    if (i == null || a == null || !i.incluido) return '';
    final texto = formatarQtd(i.qtd, a.unidade);
    return i.comprado ? ' · no carrinho: $texto' : ' · na lista: $texto';
  }
}

class _ListaTexto extends StatelessWidget {
  const _ListaTexto({
    required this.cabecalho,
    required this.linhas,
    required this.cortado,
    required this.aoAlternar,
    required this.aoAlterarQtd,
    required this.aoEscolherArtigo,
  });

  final List<Widget> cabecalho;
  final List<_LinhaTexto> linhas;
  final bool cortado;
  final void Function(_LinhaTexto) aoAlternar;
  final Future<void> Function(_LinhaTexto) aoAlterarQtd;
  final void Function(int, String) aoEscolherArtigo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      children: [
        ...cabecalho,
        if (cortado)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              'Só li as primeiras 60 linhas.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final l in linhas)
          _LinhaPedido(
            linha: l,
            aoAlternar: aoAlternar,
            aoAlterarQtd: aoAlterarQtd,
            aoEscolherArtigo: aoEscolherArtigo,
          ),
      ],
    );
  }
}

class _LinhaPedido extends StatelessWidget {
  const _LinhaPedido({
    required this.linha,
    required this.aoAlternar,
    required this.aoAlterarQtd,
    required this.aoEscolherArtigo,
  });

  final _LinhaTexto linha;
  final void Function(_LinhaTexto) aoAlternar;
  final Future<void> Function(_LinhaTexto) aoAlterarQtd;
  final void Function(int, String) aoEscolherArtigo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final artigo = linha.artigo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Escreveste: «${linha.pedido.escrito}»',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          if (artigo == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 8, 0),
              child: Text('Não encontrei «${linha.pedido.escrito}»'),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: artigo.nome,
                  child: Checkbox(
                    value: linha.marcada,
                    onChanged: (_) => aoAlternar(linha),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (linha.candidatos.length == 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            artigo.nome,
                            style: tema.textTheme.bodyLarge,
                          ),
                        )
                      else
                        DropdownMenu<String>(
                          key: ValueKey('artigo-${linha.indice}-${artigo.id}'),
                          initialSelection: artigo.id,
                          expandedInsets: EdgeInsets.zero,
                          onSelected: (v) {
                            if (v != null && v != artigo.id) {
                              aoEscolherArtigo(linha.indice, v);
                            }
                          },
                          dropdownMenuEntries: [
                            for (final c in linha.candidatos)
                              DropdownMenuEntry(value: c.id, label: c.nome),
                          ],
                        ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            'Quantidade: '
                            '${formatarQtd(linha.qtd, artigo.unidade)}'
                            '${linha.sufixo}',
                          ),
                          TextButton(
                            onPressed: () => aoAlterarQtd(linha),
                            child: Text(
                              'Alterar',
                              semanticsLabel:
                                  'Alterar a quantidade de ${artigo.nome}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Rodape extends StatelessWidget {
  const _Rodape({
    required this.marcadas,
    required this.aoVoltar,
    required this.aoJuntar,
  });

  final int marcadas;
  final VoidCallback aoVoltar;
  final VoidCallback? aoJuntar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Material(
      color: tema.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: aoVoltar,
                  child: const Text('Voltar ao texto'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: aoJuntar,
                  child: Text('Juntar $marcadas à lista'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Centro extends StatelessWidget {
  const _Centro(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(texto, textAlign: TextAlign.center),
    ),
  );
}
