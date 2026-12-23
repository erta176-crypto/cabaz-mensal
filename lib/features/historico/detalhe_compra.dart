import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../domain/estatisticas.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import '../artigos/ver_artigo.dart';
import '../comparar/comparar_logica.dart';
import '../shell/shell.dart';
import 'analise_talao.dart';
import 'eliminar_talao.dart';

const avisoRever = 'A soma das linhas não bate com o total';

String origemCompra(String origem) => switch (origem) {
  'talao' => 'Talão',
  'manual' => 'Registada à mão',
  'importacao' => 'Importada',
  'lista' => 'Concluir compra',
  _ => origem,
};

/// Marca das compras à espera do talão (ícone e texto).
class MarcaFaltaTalao extends StatelessWidget {
  const MarcaFaltaTalao({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cor = tema.colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.pending_actions, size: 16, color: cor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'falta talão',
            style: tema.textTheme.bodySmall?.copyWith(
              color: cor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Detalhe de uma compra: cabeçalho e linhas do talão (só com rede).
class DetalheCompra extends ConsumerStatefulWidget {
  const DetalheCompra({super.key, required this.compra});

  final CompraResumo compra;

  @override
  ConsumerState<DetalheCompra> createState() => _DetalheCompraState();
}

enum _Filtro { todos, bom, caro }

class _DetalheCompraState extends ConsumerState<DetalheCompra> {
  _Filtro _filtro = _Filtro.todos;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final compra = widget.compra;
    final lojas = ref.watch(lojasProvider).value ?? const <Loja>[];
    final loja = lojas.where((l) => l.id == compra.lojaId).firstOrNull;
    final artigosAsync = ref.watch(artigosProvider);
    final artigos = {
      for (final a in artigosAsync.value ?? const <Artigo>[]) a.id: a,
    };
    final linhas = ref.watch(linhasCompraProvider(compra.id));
    final analise = _analise(
      linhas.value,
      artigosCarregados: artigosAsync.hasValue,
      artigos: artigos,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + ShellScope.folgaDe(context),
      ),
      children: [
        Text(
          [loja?.nome ?? 'Loja apagada', ?compra.local].join(' · '),
          style: tema.textTheme.titleLarge,
        ),
        Text(formatarData(compra.data)),
        const SizedBox(height: 8),
        Text(
          formatarCent(compra.totalCent),
          style: tema.textTheme.headlineSmall,
        ),
        if (analise != null)
          _ResumoCompra(analise: analise, poupancaCent: compra.poupancaCent)
        // Sem rede ou a carregar não há análise, mas a poupança já se sabe.
        else if (compra.poupancaCent > 0)
          Text('Poupaste ${formatarCent(compra.poupancaCent)} em descontos'),
        Text(origemCompra(compra.origem)),
        if (compra.esperaTalao)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: MarcaFaltaTalao(),
          ),
        if (compra.rever)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: tema.colorScheme.error),
                const SizedBox(width: 8),
                const Expanded(child: Text(avisoRever)),
              ],
            ),
          ),
        const Divider(height: 32),
        linhas.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (erro, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text('$erro', textAlign: TextAlign.center),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(linhasCompraProvider(compra.id)),
                  child: const Text('Tentar outra vez'),
                ),
              ],
            ),
          ),
          data: (l) => _linhas(context, l, artigos, lojas, analise),
        ),
      ],
    );
  }

  /// A análise só existe quando as linhas chegaram e todos os registos de
  /// preço dos seus artigos já têm valor (D9).
  AnaliseCompra? _analise(
    List<LinhaCompra>? linhas, {
    required bool artigosCarregados,
    required Map<String, Artigo> artigos,
  }) {
    if (linhas == null || !artigosCarregados) return null;
    final ids = {for (final l in linhas) ?l.artigoId};
    final registos = <String, List<RegistoPreco>>{};
    for (final id in ids) {
      final r = ref.watch(registosPrecoProvider(id)).value;
      if (r == null) return null;
      registos[id] = r;
    }
    return analisarCompra(
      compra: widget.compra,
      linhas: linhas,
      artigos: artigos,
      registosPorArtigo: registos,
    );
  }

  Widget _linhas(
    BuildContext context,
    List<LinhaCompra> linhas,
    Map<String, Artigo> artigos,
    List<Loja> lojas,
    AnaliseCompra? analise,
  ) {
    final tema = Theme.of(context);
    String nome(LinhaCompra l) =>
        artigos[l.artigoId]?.nome ?? l.textoOriginal ?? '—';
    final indices = [for (var i = 0; i < linhas.length; i++) i]
      ..sort(
        (a, b) =>
            nome(linhas[a])
                .toLowerCase()
                .compareTo(nome(linhas[b]).toLowerCase()),
      );
    final soma = linhas.fold<int>(0, (s, l) => s + l.pagoCent);
    final visiveis = switch (analise) {
      null => indices,
      AnaliseCompra a => switch (_filtro) {
        _Filtro.todos => indices,
        _Filtro.bom => [
          for (final i in indices)
            if (a.linhas[i].estado == EstadoPreco.bom) i,
        ],
        _Filtro.caro => [
          for (final i in indices)
            if (a.linhas[i].estado == EstadoPreco.caro) i,
        ],
      },
    };
    final lojasPorId = {for (final l in lojas) l.id: l};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (analise != null && analise.comBase >= 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MostrarFiltro(
              filtro: _filtro,
              total: linhas.length,
              analise: analise,
              aoMudar: (f) => setState(() => _filtro = f),
            ),
          ),
        for (final i in visiveis)
          _linhaTalao(
            context,
            linhas[i],
            nome(linhas[i]),
            analise?.linhas[i],
            artigos,
            lojasPorId,
          ),
        const Divider(),
        Text(
          'Soma das linhas: ${formatarCent(soma)}',
          textAlign: TextAlign.end,
          style: tema.textTheme.titleMedium,
        ),
      ],
    );
  }

  Widget _linhaTalao(
    BuildContext context,
    LinhaCompra l,
    String nome,
    AnaliseLinha? analise,
    Map<String, Artigo> artigos,
    Map<String, Loja> lojas,
  ) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final cores = CoresCabaz.of(context);
    final estado = analise?.estado ?? EstadoPreco.semBase;
    final comDesconto = analise?.comDesconto ?? false;
    final percentagem = analise?.percentagem ?? 0;
    final (icone, cor, texto) = switch (estado) {
      EstadoPreco.bom => (
        Icons.check_circle,
        cores.ok,
        comDesconto
            ? 'Bom preço com desconto · o mais baixo em 6 meses'
            : 'Bom preço · o mais baixo em 6 meses',
      ),
      EstadoPreco.perto => (
        Icons.trending_flat,
        esquema.onSurfaceVariant,
        comDesconto
            ? 'Perto do mais baixo com desconto (+$percentagem %)'
            : 'Perto do mais baixo (+$percentagem %)',
      ),
      EstadoPreco.caro => (
        Icons.arrow_upward,
        esquema.error,
        _textoCaro(analise!, lojas),
      ),
      EstadoPreco.semBase => (null, null, null),
    };
    final corBarra = switch (estado) {
      EstadoPreco.bom => cores.ok,
      EstadoPreco.caro => esquema.error,
      _ => Colors.transparent,
    };

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: corBarra, width: 4)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 8),
        title: Text(nome),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_detalhe(l)),
            if (artigos[l.artigoId] != null &&
                l.textoOriginal != null &&
                l.textoOriginal != nome)
              Text(l.textoOriginal!, style: tema.textTheme.bodySmall),
            if (texto != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icone, size: 16, color: cor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        texto,
                        style: tema.textTheme.bodySmall?.copyWith(color: cor),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(formatarCent(l.pagoCent)),
            if (l.descontoCent > 0)
              Text(
                '-${formatarCent(l.descontoCent)}',
                style: TextStyle(color: esquema.primary),
              ),
          ],
        ),
        onTap: artigos[l.artigoId] == null
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (_) => DialogoVerArtigo(artigo: artigos[l.artigoId]!),
              ),
      ),
    );
  }

  String _detalhe(LinhaCompra l) {
    final peso = l.pesoG;
    final unit = l.precoUnitCent;
    return [
      if (peso != null)
        formatarKg(peso)
      else if (l.quantidade != null)
        '${l.quantidade} un',
      if (unit != null) '${formatarCent(unit)}${peso != null ? '/kg' : ''}',
    ].join(' · ');
  }

  String _textoCaro(AnaliseLinha analise, Map<String, Loja> lojas) {
    final referencia = analise.referencia!;
    final loja = lojas[referencia.lojaId];
    final local = loja == null ? 'noutra loja' : 'no ${loja.nome}';
    final preco = switch (analise.escala) {
      Escala.kg => formatarPorMedida(referencia.precoEscalaCent, TipoMedida.g),
      Escala.litro => formatarPorMedida(
        referencia.precoEscalaCent,
        TipoMedida.ml,
      ),
      _ => formatarCent(referencia.precoEscalaCent),
    };
    final desconto = analise.comDesconto ? ' com desconto' : '';
    return 'Mais caro +${analise.percentagem ?? 0} %$desconto · mais baixo: $preco '
        '$local a ${formatarData(referencia.data)}';
  }
}

/// O resumo da análise no topo do detalhe (D7).
class _ResumoCompra extends StatelessWidget {
  const _ResumoCompra({required this.analise, required this.poupancaCent});

  final AnaliseCompra analise;
  final int poupancaCent;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (analise.comBase >= 1) ...[
              Text(
                'Bom preço em ${analise.bons} de ${analise.comBase} artigos',
                style: tema.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: analise.bons / analise.comBase,
                  minHeight: 8,
                  color: cores.ok,
                  backgroundColor: cores.pista,
                ),
              ),
              if (analise.caros >= 1) ...[
                const SizedBox(height: 8),
                Text('Mais caro em ${analise.caros}'),
              ],
            ] else
              const Text('Ainda sem preços anteriores para comparar.'),
            if (poupancaCent > 0) ...[
              const SizedBox(height: 8),
              Text('Poupaste ${formatarCent(poupancaCent)} em descontos'),
            ],
          ],
        ),
      ),
    );
  }
}

/// O filtro "Mostrar" das linhas (D8), só com pelo menos uma linha com base.
class _MostrarFiltro extends StatelessWidget {
  const _MostrarFiltro({
    required this.filtro,
    required this.total,
    required this.analise,
    required this.aoMudar,
  });

  final _Filtro filtro;
  final int total;
  final AnaliseCompra analise;
  final ValueChanged<_Filtro> aoMudar;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        const Text('Mostrar'),
        DropdownButton<_Filtro>(
          value: filtro,
          onChanged: (valor) {
            if (valor != null) aoMudar(valor);
          },
          items: [
            DropdownMenuItem(
              value: _Filtro.todos,
              child: Text('Todos ($total)'),
            ),
            DropdownMenuItem(
              value: _Filtro.bom,
              child: Text('Bom preço (${analise.bons})'),
            ),
            DropdownMenuItem(
              value: _Filtro.caro,
              child: Text('Mais caro (${analise.caros})'),
            ),
          ],
        ),
      ],
    );
  }
}

/// O detalhe num ecrã próprio (telemóvel, < 800 px). Fecha com a ação do
/// "⋮" (eliminar só depois de confirmado); o Histórico executa-a.
class DetalheCompraPage extends ConsumerWidget {
  const DetalheCompraPage({super.key, required this.compra});

  final CompraResumo compra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loja = (ref.watch(lojasProvider).value ?? const <Loja>[])
        .where((l) => l.id == compra.lojaId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(loja?.nome ?? 'Compra'),
        actions: [
          MenuTalao(
            compra: compra,
            aoEscolher: (acao) async {
              if (acao == AcaoTalao.eliminar) {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) =>
                      DialogoEliminarTalao(compra: compra, loja: loja),
                );
                if (ok != true) return;
              }
              if (context.mounted) Navigator.pop(context, acao);
            },
          ),
        ],
      ),
      body: DetalheCompra(compra: compra),
    );
  }
}
