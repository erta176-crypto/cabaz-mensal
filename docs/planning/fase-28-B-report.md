# Fase 28 · Bloco B · Pacote e leitor do código de barras — Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
641d2f1d96ba365b44fa0b11bcd8e3dc96480d2d
$ git status --porcelain
(vazio)
```

Working tree limpo. O bloco A já foi revisto e commitado pelo revisor (`641d2f1`).

## 1. Ficheiros alterados

Da lista do bloco B:

- `pubspec.yaml` — só a linha nova `google_mlkit_barcode_scanning: 0.16.1`, ao pé do `google_mlkit_text_recognition: 0.17.1` (versão fixa, como o OCR); mais nenhuma linha alterada.
- `pubspec.lock` — pelo `flutter pub get`: `+ google_mlkit_barcode_scanning 0.16.1 (1.0.3 available)`; **mais nada mudou** ("Changed 1 dependency!").
- novo `lib/features/artigos/ler_codigo.dart` — `typedef LeitorCodigo`, `leitorCodigoProvider` com a implementação por omissão da tarefa 4 (`ImagePicker().pickImage(source: ImageSource.camera)`; null → null; `BarcodeScanner(formats: [ean13, ean8, upca])`, `processImage(InputImage.fromFilePath(foto.path))`, `rawValue` não nulos, `close()` num `finally`; sem `normalizarEan` — isso é do bloco C). Nada mais o importa neste bloco.
- `docs/planning/fase-28.md` — bloco B marcado `[x]`.

**Não mexido:** `android/app/proguard-rules.pro` — o build de release **passou sem falhar** por causa do pacote, por isso a condição do plano ("só se o build de release falhar") não se aplica. As regras do R8 que já lá estão (`com.google.mlkit.**`) continuam a chegar para o pacote novo.

Fora da lista (justificação):

- `docs/ESTADO.md` — atualização de fim de tarefa exigida pelo `AGENTS.md`; blocos A e B feitos, próximo é o C.
- `docs/planning/fase-28-B-report.md` — este relatório, exigido pela secção 6 do plano.

## 2. Comandos executados (saída real)

### Tarefa 1 — APK base (antes do pacote)

```
$ flutter build apk --release --dart-define-from-file=env/local.json
Running Gradle task 'assembleRelease'...                          135,4s
√ Built build\app\outputs\flutter-apk\app-release.apk (123.3MB)
```

Tamanho exato: **129 283 187 bytes**.

### Tarefa 2 — linha nova e `pub get`

```
$ flutter pub get
...
+ google_mlkit_barcode_scanning 0.16.1 (1.0.3 available)
  google_mlkit_commons 0.13.0 (1.0.3 available)
  google_mlkit_text_recognition 0.17.1 (1.0.3 available)
...
Changed 1 dependency!
```

No `pubspec.lock` (linha 536-559): `google_mlkit_barcode_scanning 0.16.1` (direct main), **`google_mlkit_commons 0.13.0`** (transitive, inalterado) e **`google_mlkit_text_recognition 0.17.1`** (direct main, inalterado). Critério de continuação cumprido; não houve motivo para PARAR.

### Tarefa 3 — API real na cache do pub

`%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\google_mlkit_barcode_scanning-0.16.1\lib\src\barcode_scanner.dart`:

- `BarcodeScanner({this.formats = const [BarcodeFormat.all]})` — `:20`, com `final List<BarcodeFormat> formats` (`:13`);
- `Future<List<Barcode>> processImage(InputImage inputImage)` — `:23`;
- `Barcode.rawValue` (`String?`, "Null if nothing found") — `:204`;
- `BarcodeFormat.ean13` `:68`, `BarcodeFormat.ean8` `:71`, `BarcodeFormat.upca` `:80`;
- `Future<void> close()` — `:39`.

`InputImage.fromFilePath(String path)` confirmado em `google_mlkit_commons-0.13.0\lib\src\input_image.dart:35` (a 0.13.0 já em uso pelo OCR). A API é exatamente a que o plano descreve; não houve motivo para PARAR.

**Dependência nativa Android** (`android/build.gradle` do pacote, `:48-50`):

```
dependencies {
    implementation("com.google.mlkit:barcode-scanning:17.3.0")
}
```

`com.google.mlkit:barcode-scanning:17.3.0` (modelo embutido no APK, grupo `com.google.mlkit`; não a variante `-gms` dos Play Services); `compileSdk = 36`, `minSdk = 21` (`:33`, `:45`). É o modelo embutido que explica o aumento do APK abaixo. A licença do pacote é MIT (pub.dev, confirmada na secção 0 do plano).

### Tarefa 5 — APK depois e build web

```
$ flutter build apk --release --dart-define-from-file=env/local.json
Running Gradle task 'assembleRelease'...                          295,2s
√ Built build\app\outputs\flutter-apk\app-release.apk (137.8MB)
```

Tamanho exato: **144 485 236 bytes**.

```
$ flutter build web --release --base-href /cabaz-mensal/ --dart-define-from-file=env/local.json
Compiling lib\main.dart for the Web...
Wasm dry run succeeded. ...
Compiling lib\main.dart for the Web...                            191,0s
√ Built build\web
```

(Em PowerShell o `MSYS_NO_PATHCONV=1` não é preciso — só no Git Bash, como diz o `AGENTS.md`.)

### Verificação (secção 5)

```
$ dart format --set-exit-if-changed lib test
Formatted lib\features\artigos\ler_codigo.dart
Formatted 182 files (1 changed) in 1.44 seconds.
```

A 1.ª passagem reformatou o ficheiro novo (o layout do `return [for ...]`). 2.ª passagem:

```
$ dart format --set-exit-if-changed lib test
Formatted 182 files (0 changed) in 1.33 seconds.
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 143.6s)
```

```
$ flutter test --reporter compact
03:28 +896 ~1: All other tests passed!
```

(`~1` é o salto esperado dos testes com dados reais, que saltam sozinhos sem `dados-privados/`. A contagem é igual à do fim do bloco A: o bloco B não acrescenta testes — nenhum teste é pedido para este bloco.)

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 4/4 uncached files (100%)
[graphify watch] Rebuilt: 3753 nodes, 5387 edges, 193 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação (um a um)

1. **`google_mlkit_commons` 0.13.0 e o OCR inalterados no lock** — CUMPRIDO. O `pubspec.lock` mostra `google_mlkit_commons 0.13.0` (transitive) e `google_mlkit_text_recognition 0.17.1` (direct main) sem mudança; o `pub get` reporta "Changed 1 dependency!" (só o pacote novo).
2. **API confirmada com o caminho do ficheiro no relatório** — CUMPRIDO. Secção 2, tarefa 3: `...\google_mlkit_barcode_scanning-0.16.1\lib\src\barcode_scanner.dart` com linhas, e `google_mlkit_commons-0.13.0\lib\src\input_image.dart:35`; dependência nativa `com.google.mlkit:barcode-scanning:17.3.0` anotada.
3. **Os builds APK e web passam** — CUMPRIDO. APK antes (123.3MB) e depois (137.8MB) com o pacote e o `ler_codigo.dart`; web `√ Built build\web`.
4. **Tamanhos antes e depois no relatório** — CUMPRIDO. Antes: 129 283 187 bytes (123.3MB); depois: 144 485 236 bytes (137.8MB); **diferença: +15 202 049 bytes (+14.5 MiB, ~+12 %)**, compatível com o modelo embutido do leitor (`com.google.mlkit:barcode-scanning`).
5. **Os três comandos passam sem avisos** — CUMPRIDO. `dart format --set-exit-if-changed lib test` limpo na 2.ª passagem (0 changed), `flutter analyze` sem avisos, `flutter test` sem falhas (+896 ~1).

## 4. Limitações, dúvidas e desvios

- Sem desvios ao plano. A 1.ª passagem do `dart format` reformatou o ficheiro novo (o layout da lista em `return`); a 2.ª ficou limpa — saída real acima.
- O pacote entra na linha 0.x, como o plano previa na Q2 ("fica preso à linha 0.x do ML Kit até se subirem os dois juntos"): a 1.0.3 pede `google_mlkit_commons ^1.0.x` e só sobe com o OCR; registado, nada a fazer.
- `ler_codigo.dart` não usa `fotosNoAparelho` nem `normalizarEan`: a guarda "só Android" e a normalização do código são da folha (bloco D) e da lógica pura (bloco C), como o plano manda ("nada mais o importa neste bloco").
- A implementação por omissão abre a câmara do sistema pelo `image_picker`, sem permissão nova (secção 0 do plano).
- O `BarcodeScanner` aceita todos os formatos por omissão; restringimos a `ean13/ean8/upca` como o D4 pede.
- O tamanho do APK subiu ~15,2 MB por o modelo do leitor vir embutido (o plano já avisava: "um pacote nativo novo (APK maior; quanto, não confirmei)" — agora confirmado por medição).

## 5. Bugs encontrados fora do âmbito

Nenhum.