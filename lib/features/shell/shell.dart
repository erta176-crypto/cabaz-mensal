import 'dart:math';

import 'package:cabaz_mensal/core/medir_texto.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/features/artigos/folha_preco_visto.dart';
import 'package:cabaz_mensal/features/shell/barra_inferior.dart';
import 'package:cabaz_mensal/features/shell/menu_lateral.dart';
import 'package:cabaz_mensal/features/importar_exportar/importar_exportar_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Ponto único de corte entre telemóvel e ecrã largo.
const larguraEcraLargo = 800.0;

class Destino {
  const Destino({
    required this.caminho,
    required this.rotulo,
    required this.rotuloCurto,
    required this.icone,
    required this.iconeSelecionado,
    required this.naBarraInferior,
  });

  final String caminho;
  final String rotulo; // menu lateral
  final String rotuloCurto; // barra inferior e título
  final IconData icone;
  final IconData iconeSelecionado;
  final bool naBarraInferior;
}

const destinos = <Destino>[
  Destino(
    caminho: '/painel',
    rotulo: 'Painel e estatísticas',
    rotuloCurto: 'Painel',
    icone: Icons.insights_outlined,
    iconeSelecionado: Icons.insights,
    naBarraInferior: true,
  ),
  Destino(
    caminho: '/lista',
    rotulo: 'Lista do mês',
    rotuloCurto: 'Lista',
    icone: Icons.checklist_outlined,
    iconeSelecionado: Icons.checklist,
    naBarraInferior: true,
  ),
  Destino(
    caminho: '/historico',
    rotulo: 'Histórico',
    rotuloCurto: 'Histórico',
    icone: Icons.receipt_long_outlined,
    iconeSelecionado: Icons.receipt_long,
    naBarraInferior: true,
  ),
  Destino(
    caminho: '/artigos',
    rotulo: 'Artigos e lojas',
    rotuloCurto: 'Artigos',
    icone: Icons.inventory_2_outlined,
    iconeSelecionado: Icons.inventory_2,
    naBarraInferior: true,
  ),
  Destino(
    caminho: '/comparar',
    rotulo: 'Comparar preços',
    rotuloCurto: 'Comparar',
    icone: Icons.compare_arrows_outlined,
    iconeSelecionado: Icons.compare_arrows,
    naBarraInferior: false,
  ),
  Destino(
    caminho: '/importar',
    rotulo: 'Importar e exportar',
    rotuloCurto: 'Importar e exportar',
    icone: Icons.import_export_outlined,
    iconeSelecionado: Icons.import_export,
    naBarraInferior: false,
  ),
  Destino(
    caminho: '/definicoes',
    rotulo: 'Definições',
    rotuloCurto: 'Definições',
    icone: Icons.settings_outlined,
    iconeSelecionado: Icons.settings,
    naBarraInferior: false,
  ),
];

/// Títulos dos grupos do menu lateral, antes do primeiro destino de cada um.
const _gruposMenu = {
  '/painel': 'Compras',
  '/artigos': 'Preços e artigos',
  '/importar': 'Dados e app',
};

final destinosBarraInferior = [
  for (final d in destinos)
    if (d.naBarraInferior) d,
];

int indiceDestino(String localizacao) {
  final i = destinos.indexWhere((d) => localizacao.startsWith(d.caminho));
  return i < 0 ? 0 : i;
}

/// Dá às páginas acesso ao botão ☰ (só existe em ecrã estreito).
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.abrirMenu,
    this.irPainel,
    this.importarTalao,
    this.faixa,
    this.folgaMais = 0,
    required super.child,
  });

  final VoidCallback? abrirMenu;

  /// Botão para o Painel nas páginas sem barra inferior (só ecrã estreito).
  final VoidCallback? irPainel;

  /// Abre os atalhos de talões e de preços (os mesmos do "+").
  final VoidCallback? importarTalao;

  /// Faixa mostrada por baixo do título de cada página (sincronização).
  final Widget? faixa;

  /// Espaço a deixar em baixo para o "+" não tapar nada: 0 quando não há
  /// "+" (ecrã largo, páginas sem barra, teclado aberto).
  final double folgaMais;

  static ShellScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  /// [folgaMais] do sítio onde se está; 0 fora do shell.
  static double folgaDe(BuildContext context) => of(context)?.folgaMais ?? 0;

  @override
  bool updateShouldNotify(ShellScope old) =>
      old.abrirMenu != abrirMenu ||
      old.irPainel != irPainel ||
      old.importarTalao != importarTalao ||
      old.faixa != faixa ||
      old.folgaMais != folgaMais;
}

/// Estrutura de navegação:
/// - < 800 px: barra inferior (4 destinos e o "+" ao centro) + menu lateral
///   modal (☰, 7 destinos).
/// - ≥ 800 px: menu lateral fixo à esquerda (7 destinos), sem barra nem ☰.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.localizacao,
    required this.child,
    this.faixa,
    this.acaoMenu,
    this.resumoMenu,
    this.estadoMenu,
  });

  final String localizacao;
  final Widget child;

  /// Faixa por cima do conteúdo (estado da sincronização).
  final Widget? faixa;

  /// Ação à direita do nome no topo do menu lateral (botão do tema).
  final Widget? acaoMenu;

  /// Gasto do mês, por baixo do nome no menu (só ecrã estreito).
  final Widget? resumoMenu;

  /// Última linha do menu: estado da sincronização.
  final Widget? estadoMenu;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _chave = GlobalKey<ScaffoldState>();

  /// Recuar do Android fora do Painel. Os destinos trocam-se com `go`, sem
  /// pilha: sem isto, recuar fechava a app. O menu aberto fecha-se primeiro.
  void _aoRecuar(bool saiu, Object? _) {
    if (saiu) return;
    final chave = _chave.currentState;
    if (chave != null && chave.isDrawerOpen) {
      chave.closeDrawer();
    } else {
      context.go(destinos.first.caminho);
    }
  }

  void _ir(int indice) {
    _chave.currentState?.closeDrawer();
    context.go(destinos[indice].caminho);
  }

  /// Atalhos para importar talões (Fase 12, D2) e "Preço visto na loja"
  /// (Fase 28, D8): menu e "+" da barra.
  Future<void> _abrirAtalhos() async {
    _chave.currentState?.closeDrawer();
    final escolha = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (contexto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icone, rotulo, destino) in [
              (
                Icons.picture_as_pdf_outlined,
                'Talão em PDF',
                '/importar?tipo=${AtalhoImportar.taloes.name}',
              ),
              if (fotosNoAparelho) ...[
                (
                  Icons.photo_camera_outlined,
                  'Fotografar talão',
                  '/importar?tipo=${AtalhoImportar.camera.name}',
                ),
                (
                  Icons.photo_library_outlined,
                  'Talão da galeria',
                  '/importar?tipo=${AtalhoImportar.galeria.name}',
                ),
              ],
              (Icons.upload_file_outlined, 'Outro ficheiro', '/importar'),
              (Icons.sell_outlined, 'Preço visto na loja', atalhoPrecoVisto),
            ])
              ListTile(
                leading: Icon(icone),
                title: Text(rotulo),
                onTap: () => Navigator.pop(contexto, destino),
              ),
          ],
        ),
      ),
    );
    if (escolha == null || !mounted) return;
    if (escolha == atalhoPrecoVisto) {
      // Não é um caminho: abre a folha (D8).
      await abrirFolhaPrecoVisto(context);
      return;
    }
    context.go(escolha);
  }

  @override
  Widget build(BuildContext context) {
    final atual = indiceDestino(widget.localizacao);
    return PopScope(
      canPop: atual == 0,
      onPopInvokedWithResult: _aoRecuar,
      child: _estrutura(context, atual),
    );
  }

  Widget _estrutura(BuildContext context, int atual) {
    final largo = MediaQuery.sizeOf(context).width >= larguraEcraLargo;

    final cores = CoresCabaz.of(context);
    final esquema = Theme.of(context).colorScheme;
    // O gradiente vai até ao topo: o NavigationDrawer deixa de receber a
    // margem de cima (SafeArea) e o cabeçalho põe-na por dentro. No ecrã
    // largo a margem da direita (barra do sistema) é do conteúdo, não do menu.
    final menu = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeRight: largo,
      // O cabeçalho rola com o resto: fixo, não cabia com o telemóvel deitado
      // e letra grande.
      child: NavigationDrawer(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cores.gradienteInicio, cores.gradienteFim],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 8,
                12,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: esquema.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.shopping_basket,
                          color: esquema.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Cabaz Mensal',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: cores.sobreGradiente,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      ?widget.acaoMenu,
                    ],
                  ),
                  if (!largo) ?widget.resumoMenu,
                ],
              ),
            ),
          ),
          // No ecrã estreito, o "+" da barra já abre os atalhos.
          if (largo)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: FilledButton.icon(
                onPressed: _abrirAtalhos,
                icon: const Icon(Icons.add),
                label: const Text('Importar talão'),
              ),
            ),
          for (final (i, d) in destinos.indexed) ...[
            if (d.caminho == '/importar')
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Divider(indent: 28, endIndent: 28),
              ),
            if (_gruposMenu[d.caminho] case final titulo?) TituloMenu(titulo),
            ItemMenu(
              icone: i == atual ? d.iconeSelecionado : d.icone,
              rotulo: d.rotulo,
              ativo: i == atual,
              aoTocar: () => _ir(i),
            ),
          ],
          const SizedBox(height: 8),
          ?widget.estadoMenu,
          const SizedBox(height: 8),
        ],
      ),
    );

    if (largo) {
      return Scaffold(
        key: _chave,
        body: Row(
          children: [
            // Telemóvel deitado: a margem da esquerda (recorte da câmara)
            // soma-se aos 300 px, porque o NavigationDrawer tira-a.
            SizedBox(
              width: 300 + MediaQuery.paddingOf(context).left,
              child: menu,
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: ShellScope(
                abrirMenu: null,
                importarTalao: _abrirAtalhos,
                faixa: widget.faixa,
                child: widget.child,
              ),
            ),
          ],
        ),
      );
    }

    final noBarra = destinosBarraInferior.indexOf(destinos[atual]);
    // Com o teclado aberto, o "+" subia para cima da lista.
    final temMais =
        noBarra >= 0 && MediaQuery.viewInsetsOf(context).bottom == 0;
    return Scaffold(
      key: _chave,
      drawer: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarrasSistema(Theme.of(context).brightness),
        child: menu,
      ),
      body: ShellScope(
        abrirMenu: () => _chave.currentState?.openDrawer(),
        irPainel: noBarra < 0 ? () => _ir(0) : null,
        importarTalao: _abrirAtalhos,
        folgaMais: temMais ? BotaoMais.folga : 0,
        faixa: widget.faixa,
        child: widget.child,
      ),
      // Comparar, Importar e Definições só estão no menu ☰; aí não há barra,
      // porque não tem nenhum destino para marcar como selecionado.
      bottomNavigationBar: noBarra < 0
          ? null
          : _FaixaSobreAzul(
              child: BarraInferior(
                selecionado: noBarra,
                aoEscolher: (i) =>
                    _ir(destinos.indexOf(destinosBarraInferior[i])),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: temMais ? BotaoMais(aoTocar: _abrirAtalhos) : null,
    );
  }
}

/// Botões do Android claros sobre a barra inferior azul. Uma folha aberta
/// tapa a barra: aí valem os do tema. Um diálogo só a escurece.
class _FaixaSobreAzul extends StatelessWidget {
  const _FaixaSobreAzul({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    var comFolha = false;
    if (ModalRoute.isCurrentOf(context) == false) {
      // Só lê a rota de cima: com `true` à primeira, nada é fechado.
      Navigator.of(context).popUntil((rota) {
        comFolha = rota is ModalBottomSheetRoute;
        return true;
      });
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloBarrasSistema(
        Theme.of(context).brightness,
        sobreAzul: !comFolha,
      ),
      child: child,
    );
  }
}

/// Estrutura comum das páginas: cabeçalho azul (☰ em ecrã estreito, título,
/// ações, filtros e pesquisa), corpo, FAB e rodapé.
class Pagina extends StatefulWidget {
  const Pagina({
    super.key,
    required this.titulo,
    required this.corpo,
    this.acoes = const [],
    this.filtros = const [],
    this.pesquisa,
    this.botao,
    this.rodape,
    this.encolheAoRolar = false,
    this.heroi,
    this.cartoesSobreCabecalho = false,
  });

  final String titulo;
  final Widget corpo;
  final List<Widget> acoes;

  /// Pílulas do cabeçalho ([FiltroPilula]).
  final List<Widget> filtros;

  /// Campo de pesquisa do cabeçalho ([CampoPesquisa]).
  final Widget? pesquisa;
  final Widget? botao;

  /// Rodapé fixo; o botão flutuante fica sempre por cima dele.
  final Widget? rodape;

  /// Listas compridas (Lista, Histórico, Artigos): o cabeçalho sai ao rolar
  /// para baixo e volta logo ao rolar para cima, com os filtros.
  final bool encolheAoRolar;

  /// Destaque por baixo dos filtros, no azul (o total do Painel).
  final Widget? heroi;

  /// O corpo começa [sobreposicao] px acima do fim do cabeçalho: os cartões
  /// sobem por cima do azul (só com o cabeçalho fixo).
  final bool cartoesSobreCabecalho;

  static const sobreposicao = 56.0;

  /// Abaixo desta altura o cabeçalho rola com o conteúdo em vez de o esmagar
  /// (telemóvel deitado, teclado aberto).
  static const alturaMinima = 500.0;

  @override
  State<Pagina> createState() => _PaginaState();
}

class _PaginaState extends State<Pagina> {
  // Mantém o cabeçalho (e o foco da pesquisa) quando muda de fixo para a
  // rolar, por exemplo ao abrir o teclado.
  final _cabecalho = GlobalKey();

  /// O botão flutuante esconde-se ao rolar para baixo e volta ao rolar
  /// para cima: assim não tapa a última linha nem os botões. No fim da lista
  /// também volta: as listas deixam espaço para ele.
  bool _botaoEscondido = false;

  bool _aoRolar(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final esconder = switch (n.direction) {
      ScrollDirection.reverse => true,
      ScrollDirection.forward => false,
      ScrollDirection.idle => _botaoEscondido && n.metrics.extentAfter >= 1,
    };
    if (esconder != _botaoEscondido) {
      setState(() => _botaoEscondido = esconder);
    }
    return false;
  }

  Widget? _botao(BuildContext context) {
    final botao = widget.botao;
    if (botao == null) return null;
    final duracao = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return IgnorePointer(
      ignoring: _botaoEscondido,
      child: AnimatedSlide(
        offset: _botaoEscondido ? const Offset(0, 2) : Offset.zero,
        duration: duracao,
        child: AnimatedOpacity(
          opacity: _botaoEscondido ? 0 : 1,
          duration: duracao,
          child: Padding(
            // O Scaffold já deixa 16 px por baixo do botão.
            padding: EdgeInsets.only(
              bottom: max(0, ShellScope.folgaDe(context) - 16),
            ),
            child: botao,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final escopo = ShellScope.of(context);
    final faixa = escopo?.faixa;
    final cores = CoresCabaz.of(context);
    final barraEstado = MediaQuery.paddingOf(context).top;
    CabecalhoPagina cabecalho({
      required bool sobreposto,
      bool sobFaixa = false,
      bool comTitulo = true,
    }) => CabecalhoPagina(
      key: _cabecalho,
      comTitulo: comTitulo,
      sobFaixa: sobFaixa,
      titulo: widget.titulo,
      abrirMenu: escopo?.abrirMenu,
      irPainel: escopo?.irPainel,
      acoes: widget.acoes,
      filtros: widget.filtros,
      pesquisa: widget.pesquisa,
      heroi: widget.heroi,
      margemBaixo: sobreposto ? Pagina.sobreposicao : 0,
    );
    // Nas páginas sem barra inferior, o título com o botão do Painel fica
    // sempre à vista; só os filtros e a pesquisa rolam (decisão 0029).
    final tituloFixo = escopo?.irPainel != null;
    final temResto =
        widget.filtros.isNotEmpty ||
        widget.pesquisa != null ||
        widget.heroi != null;
    // A faixa fica por baixo do cabeçalho (nunca por baixo da barra de estado).
    // Só a rolagem do corpo conta: a do cabeçalho chega ao fim antes.
    final corpo = NotificationListener<UserScrollNotification>(
      onNotification: _aoRolar,
      child: SafeArea(
        top: false,
        child: faixa == null
            ? widget.corpo
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  faixa,
                  Expanded(child: widget.corpo),
                ],
              ),
      ),
    );
    return Scaffold(
      floatingActionButton: _botao(context),
      bottomNavigationBar: widget.rodape,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarrasSistema(Theme.of(context).brightness),
        child: LayoutBuilder(
          builder: (context, c) {
            final fixo =
                c.maxHeight >= Pagina.alturaMinima && !widget.encolheAoRolar;
            if (fixo && widget.cartoesSobreCabecalho) {
              return CustomMultiChildLayout(
                delegate: _CorpoSobreCabecalho(Pagina.sobreposicao),
                children: [
                  LayoutId(id: #cabecalho, child: cabecalho(sobreposto: true)),
                  LayoutId(id: #corpo, child: corpo),
                ],
              );
            }
            return fixo
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cabecalho(sobreposto: false),
                      Expanded(child: corpo),
                    ],
                  )
                // O cabeçalho rola por baixo de uma faixa fixa: sem ela, as
                // linhas passavam por baixo da barra de estado.
                : Column(
                    children: [
                      if (tituloFixo)
                        CabecalhoPagina(
                          titulo: widget.titulo,
                          abrirMenu: escopo?.abrirMenu,
                          irPainel: escopo?.irPainel,
                          acoes: widget.acoes,
                          filtros: const [],
                          pesquisa: null,
                          continua: temResto,
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          height: barraEstado,
                          child: ColoredBox(color: cores.gradienteInicio),
                        ),
                      Expanded(
                        child: MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          child: NestedScrollView(
                            // Ao rolar para cima o cabeçalho volta primeiro,
                            // sem ter de chegar ao topo da lista.
                            floatHeaderSlivers: widget.encolheAoRolar,
                            headerSliverBuilder: (_, _) => [
                              if (!tituloFixo || temResto)
                                SliverToBoxAdapter(
                                  child: cabecalho(
                                    sobreposto: false,
                                    sobFaixa: tituloFixo || barraEstado > 0,
                                    comTitulo: !tituloFixo,
                                  ),
                                ),
                            ],
                            body: corpo,
                          ),
                        ),
                      ),
                    ],
                  );
          },
        ),
      ),
    );
  }
}

/// Cabeçalho em cima e o corpo por baixo, a começar [sobreposicao] px antes
/// do fim do cabeçalho e pintado por cima dele.
class _CorpoSobreCabecalho extends MultiChildLayoutDelegate {
  _CorpoSobreCabecalho(this.sobreposicao);

  final double sobreposicao;

  @override
  void performLayout(Size size) {
    final altura = layoutChild(
      #cabecalho,
      BoxConstraints(
        minWidth: size.width,
        maxWidth: size.width,
        maxHeight: size.height,
      ),
    ).height;
    positionChild(#cabecalho, Offset.zero);
    final topo = max(0.0, altura - sobreposicao);
    layoutChild(
      #corpo,
      BoxConstraints.tight(Size(size.width, max(0.0, size.height - topo))),
    );
    positionChild(#corpo, Offset(0, topo));
  }

  @override
  bool shouldRelayout(_CorpoSobreCabecalho old) =>
      old.sobreposicao != sobreposicao;
}

/// Cabeçalho em gradiente da [Pagina], com cantos arredondados em baixo e a
/// margem de cima do sistema por dentro (o azul cobre a barra de estado).
class CabecalhoPagina extends StatelessWidget {
  const CabecalhoPagina({
    super.key,
    required this.titulo,
    required this.abrirMenu,
    this.irPainel,
    required this.acoes,
    required this.filtros,
    required this.pesquisa,
    this.heroi,
    this.margemBaixo = 0,
    this.sobFaixa = false,
    this.comTitulo = true,
    this.continua = false,
  });

  final String titulo;
  final VoidCallback? abrirMenu;
  final VoidCallback? irPainel;
  final List<Widget> acoes;
  final List<Widget> filtros;
  final Widget? pesquisa;
  final Widget? heroi;

  /// Azul a mais em baixo, por onde os cartões sobem.
  final double margemBaixo;

  /// Por baixo da faixa da barra de estado: o gradiente passa a vertical,
  /// para começar na cor da faixa em toda a largura.
  final bool sobFaixa;

  /// False: só os filtros, a pesquisa e o herói, por baixo de um título fixo.
  final bool comTitulo;

  /// Título fixo com o resto do cabeçalho por baixo: azul liso, sem cantos.
  final bool continua;

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final tema = Theme.of(context);
    final temBotoes = abrirMenu != null || acoes.isNotEmpty;
    final estiloTitulo = tema.textTheme.titleLarge!.copyWith(
      color: cores.sobreGradiente,
      fontWeight: FontWeight.bold,
    );
    // Sem reticências: com letra grande parte por palavras.
    final textoTitulo = Semantics(
      header: true,
      child: Text(titulo, style: estiloTitulo),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: sobFaixa ? Alignment.topCenter : Alignment.topLeft,
          end: sobFaixa ? Alignment.bottomCenter : Alignment.bottomRight,
          colors: [
            cores.gradienteInicio,
            continua ? cores.gradienteInicio : cores.gradienteFim,
          ],
        ),
        borderRadius: continua
            ? null
            : const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            !comTitulo ? 0 : (temBotoes ? 4 : 12),
            16,
            continua ? 0 : 12 + margemBaixo,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ações brancas: o PopupMenuButton usa o IconTheme e o
              // IconButton o IconButtonTheme.
              if (comTitulo)
                IconTheme.merge(
                  data: IconThemeData(color: cores.sobreGradiente),
                  child: IconButtonTheme(
                    data: IconButtonThemeData(
                      style: IconButton.styleFrom(
                        foregroundColor: cores.sobreGradiente,
                      ),
                    ),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        // Cada botão ocupa 48 px de toque.
                        final livre =
                            c.maxWidth -
                            (abrirMenu != null ? 48 : 0) -
                            (irPainel != null ? 8 + 48 : 0) -
                            (abrirMenu != null || irPainel != null ? 12 : 0) -
                            48 * acoes.length;
                        // Se nem a palavra mais comprida couber ao lado dos
                        // botões, o título passa para uma linha só dele, em
                        // vez de partir a meio da palavra.
                        final aoLado =
                            !temBotoes ||
                            larguraMaiorPalavra(
                                  context,
                                  titulo,
                                  estiloTitulo,
                                ) <=
                                livre;
                        final linha = Row(
                          children: [
                            if (abrirMenu != null)
                              IconButton(
                                icon: const Icon(Icons.menu),
                                tooltip: 'Menu',
                                onPressed: abrirMenu,
                                style: estiloBotaoSobreGradiente(cores),
                              ),
                            if (irPainel != null) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: Icon(destinos.first.icone),
                                tooltip: destinos.first.rotulo,
                                onPressed: irPainel,
                                style: estiloBotaoSobreGradiente(cores),
                              ),
                            ],
                            if (abrirMenu != null || irPainel != null)
                              const SizedBox(width: 12),
                            Expanded(
                              child: aoLado
                                  ? textoTitulo
                                  : const SizedBox.shrink(),
                            ),
                            ...acoes,
                          ],
                        );
                        return aoLado
                            ? linha
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [linha, textoTitulo],
                              );
                      },
                    ),
                  ),
                ),
              if (filtros.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: filtros),
              ],
              if (pesquisa case final p?) ...[const SizedBox(height: 8), p],
              if (heroi case final h?) ...[const SizedBox(height: 16), h],
            ],
          ),
        ),
      ),
    );
  }
}

/// Limita a largura do conteúdo em ecrãs largos.
class ConteudoCentrado extends StatelessWidget {
  const ConteudoCentrado({super.key, required this.child, this.largura = 960});

  final Widget child;
  final double largura;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: largura),
      child: child,
    ),
  );
}
