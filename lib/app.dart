import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/tema.dart';
import 'data/providers.dart';
import 'domain/preferencias.dart';
import 'features/bloqueio/camada_bloqueio.dart';
import 'features/shell/tema_controlos.dart';

class CabazMensalApp extends ConsumerWidget {
  const CabazMensalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Cabaz Mensal',
      debugShowCheckedModeBanner: false,
      theme: construirTema(Brightness.light),
      darkTheme: construirTema(Brightness.dark),
      themeMode: switch (ref.watch(temaProvider)) {
        ModoTema.sistema => ThemeMode.system,
        ModoTema.claro => ThemeMode.light,
        ModoTema.escuro => ThemeMode.dark,
      },
      locale: const Locale('pt', 'PT'),
      supportedLocales: const [Locale('pt', 'PT')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // Por cima de todas as rotas (Fase 8). O espaço do texto fica por fora
      // da camada de bloqueio, para valer também no ecrã de bloqueio.
      // O estilo das barras do sistema é o de quem não tem cabeçalho azul
      // (entrada e bloqueio); as páginas têm o delas.
      builder: (contexto, filho) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarrasSistema(
          Theme.of(contexto).brightness,
          cabecalhoAzul: false,
        ),
        child: EspacoDoTexto(child: CamadaBloqueio(child: filho!)),
      ),
    );
  }
}
