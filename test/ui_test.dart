import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart'
    show BaseCacheManager, FileResponse;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:simplex_flutter/simplex_ui.dart';

/// A cache manager whose file stream the test provides.
class _FakeCacheManager implements BaseCacheManager {
  _FakeCacheManager(this.stream);

  final Stream<FileResponse> Function() stream;

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => stream();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SvgBundle extends CachingAssetBundle {
  static const String svg =
      '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>';

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(svg)));
}

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

InputDecoration _decoration(WidgetTester tester) =>
    tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;

void main() {
  group('OutlinedInputBorder', () {
    const OutlinedInputBorder border = OutlinedInputBorder(
      borderSide: BorderSide(width: 2),
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );

    test('defaults, flags and dimensions', () {
      const OutlinedInputBorder plain = OutlinedInputBorder();
      expect(plain.borderRadius, const BorderRadius.all(Radius.circular(4)));
      expect(plain.isOutline, isFalse);
      expect(plain.preferPaintInterior, isTrue);
      expect(border.dimensions, const EdgeInsets.all(2));
    });

    test('copyWith and scale', () {
      expect(border.copyWith(), border);
      expect(
        border.copyWith(borderSide: BorderSide.none).borderSide,
        BorderSide.none,
      );
      expect(
        border.copyWith(borderRadius: BorderRadius.zero),
        const OutlinedInputBorder(
          borderSide: BorderSide(width: 2),
          borderRadius: BorderRadius.zero,
        ),
      );
      expect(
        border.scale(2),
        const OutlinedInputBorder(
          borderSide: BorderSide(width: 4),
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      );
    });

    test('lerps with another OutlinedInputBorder and falls back otherwise', () {
      const OutlinedInputBorder from = OutlinedInputBorder(
        borderRadius: BorderRadius.zero,
      );
      final OutlinedInputBorder half =
          border.lerpFrom(from, 0.5)! as OutlinedInputBorder;
      expect(half.borderRadius, const BorderRadius.all(Radius.circular(4)));
      expect(half.borderSide.width, 1.5);
      expect(from.lerpTo(border, 1), border);

      expect(border.lerpFrom(null, 1), isNotNull);
      expect(border.lerpTo(null, 0), isNotNull);
      expect(
        border.lerpFrom(const UnderlineInputBorder(), 0.5),
        isNull,
        reason: 'left to the other border',
      );
    });

    test('paths follow the rounded rectangle', () {
      const Rect rect = Rect.fromLTWH(0, 0, 100, 40);
      expect(border.getOuterPath(rect).getBounds(), rect);
      expect(border.getInnerPath(rect).getBounds(), rect.deflate(2));
      expect(
        border.getOuterPath(rect).contains(const Offset(1, 1)),
        isFalse,
        reason: 'the corner is rounded',
      );
    });

    test('paints without errors', () {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      const Rect rect = Rect.fromLTWH(0, 0, 100, 40);
      border
        ..paint(canvas, rect)
        ..paintInterior(canvas, rect, Paint());
      recorder.endRecording().dispose();
    });

    test('equality and hashCode', () {
      const OutlinedInputBorder same = OutlinedInputBorder(
        borderSide: BorderSide(width: 2),
        borderRadius: BorderRadius.all(Radius.circular(8)),
      );
      expect(border, same);
      expect(border.hashCode, same.hashCode);
      expect(border, isNot(const OutlinedInputBorder()));
      expect(border == border, isTrue);
      // ignore: unrelated_type_equality_checks
      expect(border == const OutlineInputBorder(), isFalse);
    });

    test('MaterialStateOutlinedInputBorder.resolveWith resolves per state', () {
      const OutlinedInputBorder focused = OutlinedInputBorder(
        borderSide: BorderSide(color: Colors.blue),
      );
      const OutlinedInputBorder idle = OutlinedInputBorder();
      final MaterialStateOutlinedInputBorder resolver =
          MaterialStateOutlinedInputBorder.resolveWith(
            (Set<WidgetState> states) =>
                states.contains(WidgetState.focused) ? focused : idle,
          );
      expect(resolver.resolve(<WidgetState>{WidgetState.focused}), focused);
      expect(resolver.resolve(<WidgetState>{}), idle);
    });

    testWidgets('renders as a TextField border', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const TextField(decoration: InputDecoration(border: border))),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SimplexFormField', () {
    testWidgets('shows the hint and reports changes', (
      WidgetTester tester,
    ) async {
      final List<String> changes = <String>[];
      await tester.pumpWidget(
        _app(SimplexFormField(hintText: 'Email', onChanged: changes.add)),
      );

      expect(find.text('Email'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'a@b.c');
      expect(changes, <String>['a@b.c']);
    });

    testWidgets('a password field shows a toggle with the configured icons', (
      WidgetTester tester,
    ) async {
      int toggles = 0;
      Widget field({required bool obscure}) => _app(
        SimplexFormField(
          keyboardType: TextInputType.visiblePassword,
          obscureText: obscure,
          onSuffixPressed: () => toggles++,
          passwordIconSize: 30,
        ),
      );

      await tester.pumpWidget(field(obscure: true));
      expect(
        tester.takeException(),
        isNull,
        reason: 'an obscured field defaults to one line',
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).maxLines,
        1,
      );
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(tester.widget<IconButton>(find.byType(IconButton)).iconSize, 30);
      await tester.tap(find.byType(IconButton));
      expect(toggles, 1);

      await tester.pumpWidget(field(obscure: false));
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).maxLines,
        1,
        reason: 'revealing keeps one line',
      );

      await tester.pumpWidget(
        _app(
          const SimplexFormField(
            keyboardType: TextInputType.visiblePassword,
            obscureText: true,
            passwordIcon: Icons.lock_open,
            passwordObscureIcon: Icons.lock,
          ),
        ),
      );
      expect(find.byIcon(Icons.lock), findsOneWidget);
    });

    testWidgets('a custom suffix icon wins over the password icons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SimplexFormField(
            keyboardType: TextInputType.visiblePassword,
            suffixIcon: Icon(Icons.key),
          ),
        ),
      );
      expect(find.byIcon(Icons.key), findsOneWidget);
      expect(find.byIcon(Icons.visibility), findsNothing);
    });

    testWidgets('decoration options', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          const SimplexFormField(
            errorText: 'Required',
            errorFontSize: 11,
            disableBorder: true,
          ),
        ),
      );
      final InputDecoration decoration = _decoration(tester);
      expect(decoration.errorStyle?.fontSize, 11);
      expect(decoration.errorText, 'Required');
      expect(decoration.counterText, '');
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.filled, isTrue);

      await tester.pumpWidget(
        _app(const SimplexFormField(showCounterText: true)),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).maxLines,
        isNull,
        reason: 'other fields are unchanged',
      );
      expect(_decoration(tester).counterText, isNull);
      expect(
        _decoration(tester).errorStyle,
        isNull,
        reason: 'the theme decides when errorFontSize is not set',
      );

      await tester.pumpWidget(
        _app(
          const SimplexFormField(
            inputDecoration: InputDecoration(hintText: 'Custom'),
          ),
        ),
      );
      expect(find.text('Custom'), findsOneWidget);
    });

    testWidgets('tapping outside or finishing editing removes focus', (
      WidgetTester tester,
    ) async {
      final FocusNode node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SimplexFormField(focusNode: node),
              const SizedBox(height: 200, width: 200),
            ],
          ),
        ),
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pump();
      expect(node.hasFocus, isTrue);
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      expect(node.hasFocus, isFalse);

      await tester.tap(find.byType(TextFormField));
      await tester.pump();
      expect(node.hasFocus, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(node.hasFocus, isFalse);
    });

    testWidgets('capitalization flags', (WidgetTester tester) async {
      Future<TextCapitalization> capitalization(SimplexFormField field) async {
        await tester.pumpWidget(_app(field));
        return tester
            .widget<EditableText>(find.byType(EditableText))
            .textCapitalization;
      }

      expect(
        await capitalization(const SimplexFormField()),
        TextCapitalization.none,
      );
      expect(
        await capitalization(
          const SimplexFormField(sentenceCapitalization: true),
        ),
        TextCapitalization.sentences,
      );
      expect(
        await capitalization(const SimplexFormField(wordCapitalization: true)),
        TextCapitalization.words,
      );
      expect(
        await capitalization(
          const SimplexFormField(characterCapitalization: true),
        ),
        TextCapitalization.characters,
      );
    });
  });

  group('SimplexTextField', () {
    testWidgets('defaults to IFTA with an unbroken outline', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const SimplexTextField(labelText: 'Name')));

      final InputDecoration decoration = _decoration(tester);
      expect(decoration.labelText, 'Name');
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.auto);
      expect(decoration.border, isA<OutlinedInputBorder>());
      expect((decoration.border! as OutlinedInputBorder).isOutline, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('supports OFTA, NTCH and HINT label styles', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SimplexTextField(
            labelText: 'Name',
            hintText: 'Enter your name',
            labelStyle: AppFieldLabelStyle.externalTop,
          ),
        ),
      );
      InputDecoration decoration = _decoration(tester);
      expect(find.text('Name'), findsOneWidget);
      expect(decoration.labelText, isNull);
      expect(decoration.hintText, 'Enter your name');
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.never);

      await tester.pumpWidget(
        _app(
          const SimplexTextField(
            labelText: 'Name',
            labelStyle: AppFieldLabelStyle.notchedBorder,
          ),
        ),
      );
      decoration = _decoration(tester);
      expect(decoration.labelText, 'Name');
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.auto);
      expect(decoration.border, isA<OutlineInputBorder>());
      expect((decoration.border! as OutlineInputBorder).gapPadding, 4);

      await tester.pumpWidget(
        _app(
          const SimplexTextField(
            labelText: 'Search',
            labelStyle: AppFieldLabelStyle.hintOnly,
          ),
        ),
      );
      decoration = _decoration(tester);
      expect(decoration.labelText, isNull);
      expect(decoration.hintText, 'Search');
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.never);
    });

    testWidgets('forwards text changes and custom decoration options', (
      WidgetTester tester,
    ) async {
      final List<String> changes = <String>[];
      await tester.pumpWidget(
        _app(
          SimplexTextField(
            onChanged: changes.add,
            inputDecoration: const InputDecoration(
              prefixText: '\$',
              suffixIcon: Icon(Icons.search),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(_decoration(tester).prefixText, '\$');
      await tester.enterText(find.byType(TextField), '42');
      expect(changes, <String>['42']);
    });

    testWidgets('keeps an input decoration suffix in password fields', (
      WidgetTester tester,
    ) async {
      int toggles = 0;
      await tester.pumpWidget(
        _app(
          SimplexTextField(
            keyboardType: TextInputType.visiblePassword,
            obscureText: true,
            onSuffixPressed: () => toggles++,
            inputDecoration: const InputDecoration(suffixIcon: Icon(Icons.key)),
          ),
        ),
      );

      expect(find.byIcon(Icons.key), findsOneWidget);
      await tester.tap(find.byType(IconButton));
      expect(toggles, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('SimplexSvgImage', () {
    test('applies a color filter only when asked', () {
      final SvgPicture tinted =
          SimplexSvgImage(
                'a.svg',
                setColorFilter: true,
                color: Colors.red,
              ).child
              as SvgPicture;
      expect(
        tinted.colorFilter,
        const ColorFilter.mode(Colors.red, BlendMode.srcIn),
      );

      final SvgPicture black =
          SimplexSvgImage('a.svg', setColorFilter: true).child as SvgPicture;
      expect(
        black.colorFilter,
        const ColorFilter.mode(Colors.black, BlendMode.srcIn),
      );

      const ColorFilter custom = ColorFilter.mode(
        Colors.green,
        BlendMode.multiply,
      );
      final SvgPicture plain =
          SimplexSvgImage(
                'a.svg',
                colorFilter: custom,
                width: 10,
                height: 12,
              ).child
              as SvgPicture;
      expect(plain.colorFilter, custom);
      expect(plain.width, 10);
      expect(plain.height, 12);
      expect(plain.fit, BoxFit.contain);
    });

    testWidgets('renders the asset', (WidgetTester tester) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _SvgBundle(),
          child: _app(SimplexSvgImage('icon.svg', width: 10, height: 10)),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SimplexCachedNetworkImage', () {
    testWidgets('shows a shimmer while loading', (WidgetTester tester) async {
      final StreamController<FileResponse> files =
          StreamController<FileResponse>();
      addTearDown(files.close);
      await tester.pumpWidget(
        _app(
          SimplexCachedNetworkImage(
            imageUrl: 'https://example.com/loading.png',
            cacheManager: _FakeCacheManager(() => files.stream),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Shimmer), findsOneWidget);
    });

    testWidgets('shows the custom loading widget inside the padding', (
      WidgetTester tester,
    ) async {
      final StreamController<FileResponse> files =
          StreamController<FileResponse>();
      addTearDown(files.close);
      await tester.pumpWidget(
        _app(
          SimplexCachedNetworkImage(
            imageUrl: 'https://example.com/custom-loading.png',
            loadingIndicatorWidget: const Text('loading'),
            cacheManager: _FakeCacheManager(() => files.stream),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('loading'), findsOneWidget);
      expect(find.byType(Shimmer), findsNothing);
    });

    testWidgets('shows the placeholder widget instead of the shimmer', (
      WidgetTester tester,
    ) async {
      final StreamController<FileResponse> files =
          StreamController<FileResponse>();
      addTearDown(files.close);
      await tester.pumpWidget(
        _app(
          SimplexCachedNetworkImage(
            imageUrl: 'https://example.com/placeholder.png',
            placeholderWidget: const Text('placeholder'),
            cacheManager: _FakeCacheManager(() => files.stream),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('placeholder'), findsOneWidget);
      expect(find.byType(Shimmer), findsNothing);
    });

    testWidgets('shows the error widget when the image fails', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          SimplexCachedNetworkImage(
            imageUrl: 'https://example.com/missing.png',
            errorWidget: const Text('failed'),
            cacheManager: _FakeCacheManager(
              () => Stream<FileResponse>.error(Exception('404')),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(find.text('failed'), findsOneWidget);
    });

    testWidgets('falls back to an error icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          SimplexCachedNetworkImage(
            imageUrl: 'https://example.com/missing-default.png',
            cacheManager: _FakeCacheManager(
              () => Stream<FileResponse>.error(Exception('404')),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });
}
