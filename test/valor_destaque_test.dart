import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/valor_destaque.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final cent in [0, 5, 12345, 123456789, -12345]) {
    testWidgets('$cent: euros grandes, cêntimos a metade e um só nó', (
      t,
    ) async {
      final semantica = t.ensureSemantics();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValorDestaque(
              cent: cent,
              estilo: const TextStyle(fontSize: 32),
            ),
          ),
        ),
      );
      expect(find.text(formatarCent(cent)), findsOneWidget);
      final textos = t.widgetList<Text>(find.byType(Text)).toList();
      expect(textos.first.style!.fontSize, 32);
      expect(textos.last.data, startsWith(','));
      expect(textos.last.style!.fontSize, 16);
      for (final x in textos) {
        expect(x.style!.fontFeatures, const [FontFeature.tabularFigures()]);
      }
      expect(find.bySemanticsLabel(formatarCent(cent)), findsOneWidget);
      semantica.dispose();
    });
  }

  testWidgets('sem largura, os cêntimos passam para baixo', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 130,
            child: ValorDestaque(cent: 12345, estilo: TextStyle(fontSize: 40)),
          ),
        ),
      ),
    );
    // Uma linha para os euros e outra para os cêntimos.
    final centimos = t.getRect(find.text(',45\u00A0€'));
    final valor = t.getRect(find.text(formatarCent(12345)));
    expect(centimos.left, valor.left);
    expect(centimos.top, greaterThanOrEqualTo(valor.top + 40));
    expect(t.takeException(), isNull);
  });

  testWidgets('letra ×2: os cêntimos crescem o mesmo que os euros', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ValorDestaque(
            cent: 12345,
            estilo: TextStyle(fontSize: 32, letterSpacing: 0),
          ),
        ),
      ),
    );
    // Na letra dos testes, cada carácter tem a largura do tamanho da letra:
    // 5 caracteres a 16 px, a dobrar.
    expect(t.getRect(find.text(',45\u00A0€')).width, closeTo(160, 0.01));
  });
}
