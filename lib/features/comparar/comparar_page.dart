import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../data/providers.dart';
import '../../data/repositorios.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import '../../domain/produto_online.dart';
import '../../domain/texto.dart';
import '../artigos/ver_artigo.dart';
import '../shell/filtro_pilula.dart';
import '../shell/shell.dart';
import 'comparar_logica.dart';

/// Ecrã "Comparar preços" (P2, decisão 0020): pesquisa por nome, os meus
/// preços e os online nas mesmas escalas (kg, litro, unidade), em cada
/// secção do mais barato para o mais caro.
class CompararPage extends ConsumerStatefulWidget {
  const CompararPage({super.key});

  @override
  ConsumerState<CompararPage> createState() => _CompararPageState();
}

class _CompararPageState extends ConsumerState<CompararPage> {
  String _pesquisa = '';

  @override
  Widget build(BuildContext context) {
    final artigos = ref.watch(artigosProvider);
    final lojas = ref.watch(lojasProvider);
    final ultimos = ref.watch(ultimosRegistosProvider);
    final online = ref.watch(produtosOnlineProvider);

    Widget corpo;
    // A cache ainda não tem valor: não há nada para comparar.
    if (!(artigos.hasValue && lojas.hasValue && ultimos.hasValue)) {
      corpo = const Center(child: CircularProgressIndicator());
    } else {
      // O online a carregar ou com erro conta como lista vazia (D5): os
      // meus preços aparecem na mesma, com uma linha por cima a dizer o
      // estado.
      final onlineLista = !online.isLoading && !online.hasError
          ? online.value ?? const <ProdutoOnline>[]
          : const <ProdutoOnline>[];
      final secoes = compararOfertas(
        pesquisa: _pesquisa,
        artigos: artigos.value ?? const <Artigo>[],
        lojas: lojas.value ?? const <Loja>[],
        ultimos: ultimos.value ?? const <RegistoPreco>[],
        online: onlineLista,
        hoje: DateTime.now(),
      );

      final Widget? linhaOnline;
      // O erro vem antes do loading: em Riverpod 3, um provider que falhou
      // fica à espera de nova tentativa com isLoading e hasError.
      if (online.hasError) {
        final erro = online.error;
        linhaOnline = Text(
          erro is ErroDados ? erro.mensagem : 'Sem rede: sem os preços online.',
        );
      } else if (online.isLoading) {
        linhaOnline = const Text('A procurar preços online…');
      } else {
        linhaOnline = null;
      }

      final curta = normalizar(_pesquisa.trim()).length < 2;
      if (secoes.isEmpty) {
        corpo = _vazio(
          curta
              ? 'Escreve o nome de um produto, por exemplo atum.'
              : 'Nada encontrado para "$_pesquisa".',
        );
        if (linhaOnline != null) {
          corpo = Column(
            children: [
              Expanded(child: corpo),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: linhaOnline,
              ),
            ],
          );
        }
      } else {
        corpo = ListView(
          children: [
            if (linhaOnline != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: linhaOnline,
              ),
            for (final secao in secoes) ...[
              _tituloSecao(context, secao),
              for (final oferta in secao.ofertas)
                _linhaOferta(context, secao, oferta),
            ],
          ],
        );
      }
    }

    return Pagina(
      titulo: 'Comparar preços',
      encolheAoRolar: true,
      pesquisa: CampoPesquisa(
        dica: 'Pesquisar produto',
        aoEscrever: (v) => setState(() => _pesquisa = v),
      ),
      corpo: ConteudoCentrado(child: corpo),
    );
  }

  Widget _vazio(String texto) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(texto, textAlign: TextAlign.center),
    ),
  );

  Widget _tituloSecao(BuildContext context, SecaoComparacao secao) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        switch (secao.escala) {
          Escala.kg => 'Por kg',
          Escala.litro => 'Por litro',
          Escala.unidade => 'Por unidade',
        },
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget _linhaOferta(
    BuildContext context,
    SecaoComparacao secao,
    Oferta oferta,
  ) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    // Antigas e desatualizadas ficam com menos destaque (Q3 A, D4).
    final cor = oferta.conta ? null : esquema.onSurfaceVariant;

    final hoje = DateTime.now();
    final data = oferta.data;
    final deHoje =
        data.year == hoje.year &&
        data.month == hoje.month &&
        data.day == hoje.day;
    var subtitulo = oferta.online
        ? '${oferta.lojaNome} · online · ${deHoje ? 'hoje' : 'em ${formatarData(data)}'}'
        : '${oferta.lojaNome} · em ${formatarData(data)}';
    if (oferta.antigo) subtitulo += ' · antigo';
    if (oferta.desatualizado) subtitulo += ' · desatualizado';
    if (oferta.promocao case final promocao?) subtitulo += ' · $promocao';

    // "Mais barata" para a primeira que conta (ícone + texto, nunca só
    // cor); "+N %" para as outras que contam.
    final barata = identical(oferta, secao.maisBarata);
    final percentagem = barata ? null : secao.percentagemAcima(oferta);
    final estiloMarca = tema.textTheme.bodyMedium?.copyWith(
      color: esquema.primary,
      fontWeight: FontWeight.w700,
    );
    final spans = <InlineSpan>[TextSpan(text: subtitulo)];
    if (barata) {
      spans
        ..add(const TextSpan(text: ' · '))
        ..add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.sell, size: 14, color: esquema.primary),
          ),
        )
        ..add(TextSpan(text: ' Mais barata', style: estiloMarca));
    } else if (percentagem case final p?) {
      spans.add(TextSpan(text: ' · +$p %', style: estiloMarca));
    }

    final precoEscala = switch (oferta.escala) {
      Escala.kg => formatarPorMedida(oferta.precoEscalaCent, TipoMedida.g),
      Escala.litro => formatarPorMedida(oferta.precoEscalaCent, TipoMedida.ml),
      Escala.unidade => '${formatarCent(oferta.precoEscalaCent)}/un',
    };
    // O preço pago só quando difere do preço da escala (nos artigos 'kg' e
    // nos online por kg são o mesmo).
    final pagaDiferente =
        oferta.escala != Escala.unidade &&
        oferta.precoCent != oferta.precoEscalaCent;

    final artigo = oferta.artigo;
    // Equivalente a um ListTile com duas linhas de preço à direita: o
    // trailing do ListTile está limitado a 56 px de altura e transbordava
    // com a letra grande (o texto nunca encolhe, decisão 0016).
    return InkWell(
      // Online não abre nada (D7: não há url_launcher).
      onTap: artigo == null
          ? null
          : () => showDialog<void>(
              context: context,
              builder: (_) => DialogoVerArtigo(artigo: artigo),
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    oferta.nome,
                    style: tema.textTheme.bodyLarge?.copyWith(
                      color: cor ?? esquema.onSurface,
                    ),
                  ),
                  Text.rich(
                    TextSpan(children: spans),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: cor ?? esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    precoEscala,
                    style: tema.textTheme.titleSmall?.copyWith(
                      color: cor ?? esquema.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (pagaDiferente)
                    Text(
                      formatarCent(oferta.precoCent),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: cor ?? esquema.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
