import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet_example/join_link_example.dart';

void main() {
  testWidgets('backend failure stays generic and allows another attempt',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
      home: JoinLinkExample(requestFreshLink: () async {
        attempts++;
        throw StateError('private backend detail');
      }),
    ));
    await tester.tap(find.text('Join meeting'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to join. Please retry.'), findsOneWidget);
    expect(find.textContaining('private backend detail'), findsNothing);
    await tester.tap(find.text('Join meeting'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });

  testWidgets('leaving while fetching does not attempt to join',
      (tester) async {
    final pending = Completer<String>();
    await tester.pumpWidget(MaterialApp(
      home: JoinLinkExample(requestFreshLink: () => pending.future),
    ));
    await tester.tap(find.text('Join meeting'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox());
    pending.complete('not-a-live-link');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
