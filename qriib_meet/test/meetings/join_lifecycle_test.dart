import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/engine/final_link_parser.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';

String _jwt(Map<String, Object> payload) =>
    'e30.${base64Url.encode(utf8.encode(jsonEncode(payload)))}.signature';

String _finalLink({String? chatToken}) {
  final media = _jwt({
    'exp':
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
            1000,
  });
  final token = _jwt(
      {'livkit_token': media, if (chatToken != null) 'chat_token': chatToken});
  return Uri.https('example.invalid', '/join', {'token': token}).toString();
}

class _Session implements MeetingEngineSession {
  final notifier = ValueNotifier(const MeetingSessionState(participants: []));
  int leaveCalls = 0;
  bool failAudioInput = false;

  @override
  ValueListenable<MeetingSessionState> get state => notifier;
  @override
  Future<void> leave() async => leaveCalls++;
  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {
    if (failAudioInput) {
      throw const QriibSessionException('Audio device unavailable');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preview implements MeetingPreviewSession {
  final notifier = ValueNotifier(const MeetingPreviewState(
    cameraEnabled: false,
    audioInputs: [
      QriibAudioDevice(
        id: 'input',
        label: 'Microphone',
        kind: QriibAudioDeviceKind.input,
      )
    ],
    selectedAudioInputId: 'input',
  ));
  int disposeCalls = 0;
  @override
  ValueListenable<MeetingPreviewState> get state => notifier;
  @override
  Widget previewVideoView() => const SizedBox();
  @override
  Future<void> dispose() async => disposeCalls++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Engine implements MeetingEngine {
  final session = _Session();
  final preview = _Preview();
  int connectCalls = 0;
  @override
  Future<MeetingEngineSession> connect(
    EngineJoinCredentials credentials, {
    bool initialCameraEnabled = true,
    bool initialMicrophoneEnabled = true,
    String? localUserName,
  }) async {
    connectCalls++;
    return session;
  }

  @override
  Future<MeetingPreviewSession> createPreview() async => preview;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const permissionChannel =
      MethodChannel('flutter.baseflow.com/permissions/methods');
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      if (call.method == 'requestPermissions') {
        return {for (final permission in call.arguments as List) permission: 1};
      }
      throw StateError('Unexpected permission method');
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
  });

  testWidgets(
      'session-ready callback can leave before opening the meeting route',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
      context = value;
      return const SizedBox();
    })));
    final engine = _Engine();
    await QriibMeetings(engine: engine).join(
        context: context,
        finalLink: _finalLink(),
        configuration: QriibMeetingConfiguration(onSessionReady: (session) {
          session.leave();
        }));
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(engine.session.leaveCalls, 1);
  });

  testWidgets(
      'prejoin identifies the denied device before preview or connection',
      (tester) async {
    var requests = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      requests++;
      return {for (final id in call.arguments as List) id: 0};
    });
    final engine = _Engine();
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final joining = QriibMeetings(engine: engine).join(
      context: tester.element(find.byType(Scaffold)),
      finalLink: _finalLink(),
      configuration: const QriibMeetingConfiguration(
          features: QriibMeetingFeatures(languageCode: 'ar-EG'),
          preJoin: QriibPreJoinConfiguration(enabled: true)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('اسمح باستخدام الكاميرا'), findsOneWidget);
    expect(find.textContaining('اسمح باستخدام الميكروفون'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(AlertDialog))),
        TextDirection.rtl);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    await joining;
    expect(engine.connectCalls, 0);
  });

  for (final chatToken in [null, 'chat-credential']) {
    testWidgets('join resolves link chat credentials: ${chatToken != null}',
        (tester) async {
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      })));
      final engine = _Engine();
      final events = <QriibMeetingEvent>[];
      var ready = false;
      bool? hasChat;
      await QriibMeetings(engine: engine).join(
          context: context,
          finalLink: _finalLink(chatToken: chatToken),
          configuration: QriibMeetingConfiguration(
            trustedChatServiceEndpoint: Uri.parse('https://chat.example'),
            onEvent: events.add,
            onSessionReady: (session) {
              ready = true;
              hasChat = (session as QriibMeetingServices).chat != null;
              // Dispose before the async token provider opens a real socket.
              session.leave();
            },
          ));
      await tester.pumpAndSettle();
      expect(ready, isTrue);
      expect(hasChat, chatToken != null);
      expect(
          events.where((e) =>
              e.channel == QriibEventChannel.chat && e.name == 'unavailable'),
          chatToken == null ? isNotEmpty : isEmpty);
      expect(engine.session.leaveCalls, 1);
    });
  }

  for (final prejoin in [false, true]) {
    testWidgets(
        'navigation failure releases ${prejoin ? 'preview' : 'meeting'}',
        (tester) async {
      late BuildContext context;
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(builder: (value) {
          context = value;
          return const SizedBox();
        }),
      ));
      final engine = _Engine();
      await expectLater(
        QriibMeetings(engine: engine).join(
          context: context,
          finalLink: _finalLink(),
          configuration: QriibMeetingConfiguration(
            preJoin: QriibPreJoinConfiguration(enabled: prejoin),
          ),
        ),
        throwsA(isA<FlutterError>()),
      );
      expect(
          prejoin ? engine.preview.disposeCalls : engine.session.leaveCalls, 1);
      expect(engine.connectCalls, prejoin ? 0 : 1);
    });
  }

  testWidgets(
      'audio selection failure after preview releases the connected meeting',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (value) {
      context = value;
      return const SizedBox();
    })));
    final engine = _Engine()..session.failAudioInput = true;
    final result = QriibMeetings(engine: engine).join(
      context: context,
      finalLink: _finalLink(),
      configuration: const QriibMeetingConfiguration(
        preJoin: QriibPreJoinConfiguration(enabled: true),
      ),
    );
    final failure = expectLater(result, throwsA(isA<QriibSessionException>()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-prejoin-join')));
    await tester.pumpAndSettle();
    await failure;
    expect(engine.preview.disposeCalls, 1);
    expect(engine.connectCalls, 1);
    expect(engine.session.leaveCalls, 1);
  });
}
