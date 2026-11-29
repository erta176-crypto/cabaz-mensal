import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../data/providers.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import '../estatisticas/grafico_preco.dart';
import 'dialogo_embalagem.dart';
import 'dialogos.dart';

class DialogoVerArtigo extends ConsumerWidget {
  const DialogoVerArtigo({super.key, required this.artigo});

  final Artigo artigo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A linha atual (os tamanhos mudam com o diálogo aberto).
    final artigo =
        ref
            .watch(artigosProvider)
            .value
            ?.where((a) => a.id == this.artigo.id)
            .firstOrNull ??
        this.artigo;
    final lojas = ref.watch(lojasProvider).value ?? const <Loja>[];
    final categorias =
        ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final precos = {
      for (final p
          in ref.watch(precosAtuaisProvider).value ?? const <PrecoAtual>[])
        if (p.artigoId == artigo.id) p.lojaId: p,
    };
    final categoria = categorias
        .where((c) => c.id == artigo.categoriaId)
        .firstOrNull;
    final porKg = artigo.unidade == Unidade.kg ? '/kg' : '';
    final porUnidade = artigo.unidade == Unidade.un;
    final registos =
        ref.watch(registosPrecoProvider(artigo.id)).value ??
        const <RegistoPreco>[];

    // Nos artigos ao peso o preço já é por kg: não há tamanhos.
    final tamanhos = {
      if (porUnidade)
        for (final r in registos)
          r.id: ?medidaDoRegisto(r, artigo.embalagens, artigo.nome),
    };
    // Nunca se misturam escalas: fica a medida (g ou ml) com mais registos e,
    // com menos de 2, o gráfico é por unidade.
    int quantos(TipoMedida t) =>
        tamanhos.values.where((v) => v.medida.tipo == t).length;
    final tipo = quantos(TipoMedida.ml) > quantos(TipoMedida.g)
        ? TipoMedida.ml
        : TipoMedida.g;
    final porMedida = quantos(tipo) >= 2;
    final noGrafico = porMedida
        ? [
            for (final r in registos)
              if (tamanhos[r.id]?.medida.tipo == tipo) r,
          ]
        : registos;
    final semTamanho = registos.length - tamanhos.length;
    final outraMedida = tamanhos.length - quantos(tipo);
    final titulo = !porUnidade
        ? 'Evolução do preço'
        : !porMedida
        ? 'Preço por unidade'
        : tipo == TipoMedida.g
        ? 'Preço por kg'
        : 'Preço por litro';

    // O último registo de cada loja é o do preço atual.
    final ultimo = {for (final r in registos) r.lojaId: r};
    String? porMil(String lojaId) {
      final r = ultimo[lojaId];
      final m = r == null ? null : tamanhos[r.id]?.medida;
      return m == null
          ? null
          : '≈ ${formatarPorMedida(precoPorMilCent(r!.precoCent, m), m.tipo)}';
    }

    return AlertDialog(
      title: Text(artigo.nome),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Categoria: ${categoria?.nome ?? 'Sem categoria'}'),
              Text('Unidade: ${artigo.unidade.rotulo}'),
              const SizedBox(height: 12),
              for (final l in lojas)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.nome),
                  subtitle: precos[l.id] == null
                      ? null
                      : Text(
                          [
                            'em ${formatarData(precos[l.id]!.data)}',
                            ?porMil(l.id),
                          ].join(' · '),
                        ),
                  trailing: Text(
                    precos[l.id] == null
                        ? 'sem preço'
                        : '${formatarCent(precos[l.id]!.precoCent)}$porKg',
                  ),
                ),
              const SizedBox(height: 16),
              Text(titulo, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              GraficoPreco(
                registos: noGrafico,
                lojas: lojas,
                medidas: porMedida
                    ? {for (final r in noGrafico) r.id: tamanhos[r.id]!.medida}
                    : null,
              ),
              if (porMedida && semTamanho > 0)
                Text('$semTamanho sem tamanho: definir em Embalagens'),
              if (porMedida && outraMedida > 0)
                Text(
                  '$outraMedida em ${tipo == TipoMedida.g ? 'litros' : 'quilos'} '
                  'fora do gráfico',
                ),
              if (porUnidade && registos.isNotEmpty)
                SeccaoEmbalagens(
                  artigo: artigo,
                  registos: registos,
                  lojas: lojas,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final r = await showDialog<ResultadoArtigo>(
              context: context,
              builder: (_) => DialogoArtigo(
                artigo: artigo,
                categorias: categorias,
                lojas: lojas.where((l) => !l.arquivada).toList(),
                precosAtuais: {
                  for (final MapEntry(:key, :value) in precos.entries)
                    key: value.precoCent,
                },
              ),
            );
            if (r == null) return;
            await ref
                .read(artigosRepositoryProvider)
                .guardar(
                  Artigo(
                    id: artigo.id,
                    nome: r.nome,
                    categoriaId: r.categoriaId,
                    unidade: r.unidade,
                    ativo: artigo.ativo,
                    ean: r.ean,
                  ),
                  precosCent: r.precosCent,
                );
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Editar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
