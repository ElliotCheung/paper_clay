import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_clay/paper_clay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  List<MethodCall> listen(String name) {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
    );
    return calls;
  }

  test('the frame is told the app theme once per change', () async {
    final calls = listen('first/window');
    WindowFrame.connect('first/window');
    await WindowFrame.setDark(true);
    await WindowFrame.setDark(true);
    await WindowFrame.setDark(false);
    expect(calls.map((c) => c.method), everyElement('setDark'));
    expect(calls.map((c) => c.arguments), [true, false]);
  });

  test('a new channel is told the current theme again', () async {
    final first = listen('a/window');
    final second = listen('b/window');
    WindowFrame.connect('a/window');
    await WindowFrame.setDark(true);
    WindowFrame.connect('b/window');
    await WindowFrame.setDark(true);
    expect(first.map((c) => c.arguments), [true]);
    expect(second.map((c) => c.arguments), [true]);
  });

  testWidgets('WindowFrameTheme tints over the app\'s own channel', (
    tester,
  ) async {
    final calls = listen('app/window');
    await tester.pumpWidget(
      FluentApp(
        theme: buildTheme(Brightness.dark),
        home: const WindowFrameTheme(
          channel: 'app/window',
          child: SizedBox.shrink(),
        ),
      ),
    );
    expect(calls.map((c) => c.method), ['setDark']);
    expect(calls.single.arguments, true);
  });
}
