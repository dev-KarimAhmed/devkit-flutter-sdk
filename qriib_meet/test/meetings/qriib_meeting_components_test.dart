import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

Widget localized(Widget child, {String language = 'ar'}) => MaterialApp(
    home: QriibMeetingLocalization(
        strings: QriibMeetingStrings(languageCode: language),
        child: Scaffold(body: child)));

void main() {
  testWidgets('standalone regions preserve caller order and participant data',
      (tester) async {
    const participants = [
      QriibMeetingParticipant(id: '1', name: 'Ada'),
      QriibMeetingParticipant(id: '2', name: '')
    ];
    await tester.pumpWidget(localized(Column(children: [
      Expanded(
          child: QriibVideoGrid(
              participants: participants,
              itemBuilder: (_, p, index) => QriibParticipantTile(
                  participant: p, placeholder: Text('video-$index')))),
      QriibMeetingToolbar(
          child: Row(children: [
        TextButton(onPressed: () {}, child: const Text('First')),
        TextButton(onPressed: () {}, child: const Text('Second')),
      ])),
    ])));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('ضيف'), findsOneWidget);
    expect(find.text('video-0'), findsOneWidget);
    expect(
        Directionality.of(tester.element(find.text('Ada'))), TextDirection.rtl);
    expect(tester.getCenter(find.text('First')).dx,
        greaterThan(tester.getCenter(find.text('Second')).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('recording acceptance does not imply recording is active',
      (tester) async {
    await tester.pumpWidget(localized(const QriibRecordingBadge(
        isRecording: false,
        notice:
            'Recording request accepted; waiting for server confirmation.')));
    expect(find.text('جارٍ التسجيل'), findsNothing);
    expect(find.text('تم قبول طلب التسجيل؛ في انتظار تأكيد الخادم.'),
        findsOneWidget);
    await tester
        .pumpWidget(localized(const QriibRecordingBadge(isRecording: true)));
    expect(find.text('جارٍ التسجيل'), findsOneWidget);
    await tester
        .pumpWidget(localized(const QriibRecordingBadge(isRecording: false)));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('standalone list displays every participant and an empty roster',
      (tester) async {
    await tester.pumpWidget(localized(const QriibParticipantList(participants: [
      QriibMeetingParticipant(id: '1', name: 'علي'),
      QriibMeetingParticipant(id: '2', name: 'Ada')
    ])));
    expect(find.text('المشاركون (2)'), findsOneWidget);
    expect(find.text('علي'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    await tester
        .pumpWidget(localized(const QriibParticipantList(participants: [])));
    expect(find.text('المشاركون (0)'), findsOneWidget);
  });

  test('regional Arabic and fallback languages preserve external messages', () {
    const arabic = QriibMeetingStrings(languageCode: 'ar-EG');
    expect(arabic.textDirection, TextDirection.rtl);
    expect(arabic.text('server-defined-message'), 'server-defined-message');
    expect(const QriibMeetingStrings(languageCode: 'fr').text('Leave meeting'),
        'Leave meeting');
  });
}
