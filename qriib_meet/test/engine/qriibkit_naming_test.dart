import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:qriib_wiisaal/src/qriibkit/core/engine.dart';
import 'package:qriib_wiisaal/src/qriibkit/core/signal_client.dart';
import 'package:qriib_wiisaal/src/qriibkit/core/transport.dart';
import 'package:qriib_wiisaal/src/qriibkit/e2ee/e2ee_manager.dart';
import 'package:qriib_wiisaal/src/qriibkit/e2ee/key_provider.dart';
import 'package:qriib_wiisaal/src/qriibkit/internal/events.dart'
    as qriibkit_events;
import 'package:qriib_wiisaal/src/qriibkit/logger.dart';
import 'package:qriib_wiisaal/src/qriibkit/options.dart';
import 'package:qriib_wiisaal/src/qriibkit/proto/qriibkit_rtc.pb.dart'
    as qriibkit_rtc;
import 'package:qriib_wiisaal/src/qriibkit/token_source/endpoint.dart';
import 'package:qriib_wiisaal/src/qriibkit/token_source/token_source.dart';

void main() {
  test('vendored Dart engine uses QriibKit runtime naming', () {
    final engineDirectory = Directory('lib/src/qriibkit');
    final dartFiles = engineDirectory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();

    expect(dartFiles, isNotEmpty);
    expect(File('lib/src/qriibkit/qriibkit_client.dart').existsSync(), isTrue);

    final forbiddenFileNames = dartFiles
        .map((file) => file.uri.pathSegments.last.toLowerCase())
        .where((name) => name.contains('livekit'));
    expect(forbiddenFileNames, isEmpty);

    final source = dartFiles.map((file) => file.readAsStringSync()).join('\n');
    expect(source, isNot(contains('package:livekit_client')));
    expect(source, isNot(contains('[LiveKit]')));
    expect(source, isNot(contains("Logger('livekit')")));
    expect(source, isNot(contains('mixin LiveKitEvent')));
    expect(source, isNot(contains('class LiveKitException')));

    final unexpectedBranding = <String>[];
    for (final file in dartFiles) {
      final isProtocolSource = file.uri.pathSegments.contains('proto');
      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        if (!line.toLowerCase().contains('livekit')) continue;

        final isLegalAttribution = RegExp(
          r'^// Copyright \d{4}(?:-\d{4})? LiveKit, Inc\.$',
        ).hasMatch(line);
        final isProtocolMetadata = isProtocolSource &&
            (line.contains('source: livekit_') ||
                line.contains("'.livekit.") ||
                line.contains(
                    "PackageName(_omitMessageNames ? '' : 'livekit')") ||
                line.contains("PackageName('livekit')"));
        final isCompatibilityEndpoint = line.contains('cloud-api.livekit.io') ||
            line.contains('.livekit.cloud') ||
            line.contains('.livekit.run');

        if (!isLegalAttribution &&
            !isProtocolMetadata &&
            !isCompatibilityEndpoint) {
          unexpectedBranding.add('${file.path}:${index + 1}: $line');
        }
      }
    }
    expect(unexpectedBranding, isEmpty);

    final runtimeIdentifierSource = dartFiles
        .where((file) => !file.uri.pathSegments.contains('proto'))
        .map((file) => file.readAsStringSync())
        .join('\n')
        .replaceAll('LKFrameEncryptionKey', '')
        .replaceAll('LK-ROCKS', '');
    expect(
      RegExp(r'\b(?:LK|lk)[A-Z]\w*').hasMatch(runtimeIdentifierSource),
      isFalse,
    );
  });

  test('Qriib public barrel does not expose the vendored engine', () {
    final publicBarrel = File('lib/qriib_wiisaal.dart').readAsStringSync();

    expect(publicBarrel.toLowerCase(), isNot(contains('qriibkit')));
    expect(publicBarrel, isNot(contains('flutter_webrtc')));
  });

  test('QriibKit URL log labels omit credentials and query tokens', () {
    final label = qriibKitUriOriginForLog(
      Uri.parse(
        'wss://participant:password@meet.qriib.live/rtc'
        '?access_token=secret-token#secret-fragment',
      ),
    );

    expect(label, 'wss://meet.qriib.live');
    expect(label, isNot(contains('participant')));
    expect(label, isNot(contains('password')));
    expect(label, isNot(contains('secret-token')));
    expect(label, isNot(contains('secret-fragment')));
  });

  test('QriibKit token update diagnostics redact the token', () {
    const token = 'super-secret-connection-token';
    final event = qriibkit_events.SignalTokenUpdatedEvent(token: token);

    expect(event.toString(), contains('[redacted]'));
    expect(event.toString(), isNot(contains(token)));
  });

  test('QriibKit token endpoint exceptions redact credentials and bodies', () {
    const token = 'super-secret-endpoint-token';
    final exception = TokenSourceHttpException(
      uri: Uri.parse(
        'https://participant:password@tokens.qriib.live/issue'
        '?access_token=$token',
      ),
      statusCode: 401,
      body: '{"participant_token":"$token"}',
    );

    expect(exception.uri.toString(), 'https://tokens.qriib.live');
    expect(exception.body, '[redacted]');
    expect(exception.toString(), isNot(contains(token)));
    expect(exception.toString(), isNot(contains('password')));
  });

  test('QriibKit token endpoint wraps URI-bearing transport failures',
      () async {
    const token = 'super-secret-transport-token';
    final source = EndpointTokenSource(
      url: Uri.parse('https://tokens.qriib.live/issue?access_token=$token'),
      client: MockClient((request) async {
        throw http.ClientException('request failed for $token', request.url);
      }),
    );

    Object? failure;
    try {
      await source.fetch(const TokenRequestOptions());
    } catch (error) {
      failure = error;
    }

    expect(failure, isA<TokenSourceHttpException>());
    expect(failure.toString(), isNot(contains(token)));
  });

  test('QriibKit token endpoint redacts malformed response failures', () async {
    const token = 'super-secret-malformed-response-token';
    final source = EndpointTokenSource(
      url: Uri.parse('https://tokens.qriib.live/issue'),
      client: MockClient(
        (_) async => http.Response('{"participant_token":"$token"', 200),
      ),
    );

    Object? failure;
    try {
      await source.fetch(const TokenRequestOptions());
    } catch (error) {
      failure = error;
    }

    expect(failure, isA<FormatException>());
    expect(failure.toString(), isNot(contains(token)));
  });

  test('QriibKit signal diagnostics redact ICE server credentials', () async {
    const iceUrl = 'turns://relay.qriib.live:5349?transport=tcp';
    const username = 'sentinel-turn-username';
    const credential = 'sentinel-turn-password';
    final iceServer = qriibkit_rtc.ICEServer(
      urls: const [iceUrl],
      username: username,
      credential: credential,
    );
    final joinResponse = qriibkit_rtc.JoinResponse(
      serverVersion: 'test-version',
      iceServers: [iceServer],
      subscriberPrimary: true,
    );
    final events = <Object>[
      qriibkit_events.SignalJoinResponseEvent(
        response: joinResponse,
      ),
      qriibkit_events.EngineJoinResponseEvent(response: joinResponse),
      qriibkit_events.SignalReconnectResponseEvent(
        response: qriibkit_rtc.ReconnectResponse(
          iceServers: [iceServer],
          lastMessageSeq: 7,
        ),
      ),
    ];

    final previousLevel = Logger.root.level;
    final records = <LogRecord>[];
    Logger.root.level = Level.ALL;
    final subscription = logger.onRecord.listen(records.add);
    try {
      for (final event in events) {
        logger.fine('[SignalEvent] $event');
      }
      await Future<void>.delayed(Duration.zero);
    } finally {
      await subscription.cancel();
      Logger.root.level = previousLevel;
    }

    final output = records.map((record) => record.message).join('\n');
    expect(output, contains('iceServers: 1'));
    expect(output, isNot(contains(iceUrl)));
    expect(output, isNot(contains(username)));
    expect(output, isNot(contains(credential)));
  });

  test('QriibKit key setup diagnostics omit the E2EE key bytes', () async {
    const keyBase64 = 'c2VudGluZWwtZTJlZS1rZXktYnl0ZXM=';
    final provider = _baseKeyProvider(_FakeRtcKeyProvider());

    final output = await _captureDiagnostics(
      () => provider.setRawKey(
        Uint8List.fromList(
          'sentinel-e2ee-key-bytes'.codeUnits,
        ),
        participantId: 'private-participant',
        keyIndex: 5,
      ),
    );

    expect(
      output,
      contains('E2EE key set (type: participant, index: 5, length: 23)'),
    );
    expect(output, isNot(contains(keyBase64)));
    expect(output, isNot(contains('private-participant')));
  });

  test('QriibKit key-ratchet diagnostics omit ratcheted key bytes', () async {
    final provider = _baseKeyProvider(
      _FakeRtcKeyProvider(
        participantRatchet: Uint8List.fromList(const [83, 69, 67, 82, 69, 84]),
        sharedRatchet: Uint8List.fromList(const [75, 69, 89, 83]),
      ),
    );
    await provider.setSharedKey('initial-shared-key', keyIndex: 3);
    final manager = E2EEManager(provider);

    final output = await _captureDiagnostics(() async {
      await manager.ratchetKey(
          participantId: 'private-participant', keyIndex: 7);
      await manager.ratchetKey(keyIndex: 3);
    });

    expect(
      output,
      contains('E2EE key ratcheted (type: participant, index: 7, length: 6)'),
    );
    expect(
      output,
      contains('E2EE key ratcheted (type: shared, index: 3, length: 4)'),
    );
    expect(output, isNot(contains('83, 69, 67, 82, 69, 84')));
    expect(output, isNot(contains('75, 69, 89, 83')));
    expect(output, isNot(contains('private-participant')));
  });

  test('offer preserves opaque ICE credentials in each SDP section', () async {
    const credentials = [
      'a=ice-ufrag:0012',
      'a=ice-pwd:0000000000000000000012',
      'a=ice-ufrag:+123',
      'a=ice-pwd:0000000000000000000099',
      'a=ice-ufrag:0xA1',
    ];
    final offer = [
      'v=0',
      ...credentials.take(2),
      'm=audio 9 UDP/TLS/RTP/SAVPF 111',
      ...credentials.skip(2).take(2),
      'm=video 9 UDP/TLS/RTP/SAVPF 96',
      'a=rtpmap:96 VP8/90000',
      credentials.last,
    ].join('\r\n');
    final peer = _FakePeerConnection(offerSdp: '$offer\r\n');
    final transport = await Transport.create(
      (_, [Map<String, dynamic> __ = const {}]) async => peer,
      connectOptions: const ConnectOptions(),
    );
    addTearDown(transport.dispose);
    String? sent;
    transport.onOffer = (description) => sent = description.sdp;
    await transport.createAndSendOffer();
    expect(sent, peer.appliedSdp);
    expect(
        sent!.split('\r\n').where(
            (line) => line.startsWith('a=ice-') || line.startsWith('m=')),
        offer.split('\r\n').where(
            (line) => line.startsWith('a=ice-') || line.startsWith('m=')));
  });

  test('QriibKit transport SDP diagnostics omit ICE passwords', () async {
    const originalSdp = 'v=0\r\na=ice-pwd:original-sentinel-password\r\n';
    const mungedSdp = 'v=0\r\na=ice-pwd:munged-sentinel-password\r\n';
    final peerConnection = _FakePeerConnection(throwOnSetDescription: true);
    final transport = await Transport.create(
      (_, [Map<String, dynamic> __ = const {}]) async => peerConnection,
      connectOptions: const ConnectOptions(),
    );

    final output = await _captureDiagnostics(() async {
      try {
        await transport.setMungedSDP(
          sd: rtc.RTCSessionDescription(originalSdp, 'offer'),
          munged: mungedSdp,
        );
      } catch (_) {
        // The fake peer connection deliberately fails both SDP applications.
      }
    });

    expect(
      output,
      contains('SDP apply failed (type: offer, length: ${mungedSdp.length})'),
    );
    expect(output, isNot(contains('original-sentinel-password')));
    expect(output, isNot(contains('munged-sentinel-password')));
    await transport.dispose();
  });

  test('QriibKit engine SDP diagnostics omit ICE passwords', () async {
    const offerSdp = 'v=0\r\na=ice-pwd:offer-sentinel-password\r\n';
    const answerSdp = 'v=0\r\na=ice-pwd:answer-sentinel-password\r\n';
    const remoteAnswerSdp =
        'v=0\r\na=ice-pwd:remote-answer-sentinel-password\r\n';
    final peerConnection = _FakePeerConnection(answerSdp: answerSdp);
    final subscriber = await Transport.create(
      (_, [Map<String, dynamic> __ = const {}]) async => peerConnection,
      connectOptions: const ConnectOptions(),
    );
    final publisher = await Transport.create(
      (_, [Map<String, dynamic> __ = const {}]) async => _FakePeerConnection(),
      connectOptions: const ConnectOptions(),
    );
    final signalClient = SignalClient(
      (_, {options, headers}) => throw UnimplementedError(),
    );
    final engine = Engine(
      connectOptions: const ConnectOptions(),
      roomOptions: const RoomOptions(),
      signalClient: signalClient,
    )
      ..subscriber = subscriber
      ..publisher = publisher;

    final output = await _captureDiagnostics(() async {
      signalClient.events.emit(
        qriibkit_events.SignalOfferEvent(
          sd: rtc.RTCSessionDescription(offerSdp, 'offer'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      signalClient.events.emit(
        qriibkit_events.SignalAnswerEvent(
          sd: rtc.RTCSessionDescription(remoteAnswerSdp, 'answer'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    });

    expect(
      output,
      contains(
          'Received server offer (type: offer, length: ${offerSdp.length})'),
    );
    expect(
      output,
      contains('Created answer (type: answer, length: ${answerSdp.length})'),
    );
    expect(
      output,
      contains(
          'Received answer (type: answer, length: ${remoteAnswerSdp.length})'),
    );
    expect(output, isNot(contains('offer-sentinel-password')));
    expect(output, isNot(contains('answer-sentinel-password')));
    expect(output, isNot(contains('remote-answer-sentinel-password')));
    await engine.dispose();
    await signalClient.dispose();
  });
}

BaseKeyProvider _baseKeyProvider(rtc.KeyProvider keyProvider) =>
    BaseKeyProvider(
      keyProvider,
      rtc.KeyProviderOptions(
        sharedKey: false,
        ratchetSalt: Uint8List(0),
        ratchetWindowSize: 16,
      ),
    );

Future<String> _captureDiagnostics(Future<void> Function() action) async {
  final previousLevel = Logger.root.level;
  final records = <LogRecord>[];
  final printOutput = <String>[];
  Logger.root.level = Level.ALL;
  final subscription = logger.onRecord.listen(records.add);
  try {
    await runZoned(
      action,
      zoneSpecification: ZoneSpecification(
        print: (_, __, ___, line) => printOutput.add(line),
      ),
    );
  } finally {
    await subscription.cancel();
    Logger.root.level = previousLevel;
  }
  return [...records.map((record) => record.message), ...printOutput]
      .join('\n');
}

class _FakeRtcKeyProvider implements rtc.KeyProvider {
  final Uint8List participantRatchet;
  final Uint8List sharedRatchet;

  _FakeRtcKeyProvider({
    Uint8List? participantRatchet,
    Uint8List? sharedRatchet,
  })  : participantRatchet = participantRatchet ?? Uint8List(0),
        sharedRatchet = sharedRatchet ?? Uint8List(0);

  @override
  String get id => 'test-key-provider';

  @override
  Future<void> dispose() async {}

  @override
  Future<Uint8List> exportKey({
    required String participantId,
    required int index,
  }) async =>
      Uint8List(0);

  @override
  Future<Uint8List> exportSharedKey({int index = 0}) async => Uint8List(0);

  @override
  Future<Uint8List> ratchetKey({
    required String participantId,
    required int index,
  }) async =>
      participantRatchet;

  @override
  Future<Uint8List> ratchetSharedKey({int index = 0}) async => sharedRatchet;

  @override
  Future<bool> setKey({
    required String participantId,
    required int index,
    required Uint8List key,
  }) async =>
      true;

  @override
  Future<void> setSharedKey({required Uint8List key, int index = 0}) async {}

  @override
  Future<void> setSifTrailer({required Uint8List trailer}) async {}
}

class _FakePeerConnection extends rtc.RTCPeerConnection {
  final String answerSdp;
  final String offerSdp;
  String? appliedSdp;
  final bool throwOnSetDescription;

  _FakePeerConnection({
    this.offerSdp = 'v=0\r\n',
    this.answerSdp = 'v=0\r\n',
    this.throwOnSetDescription = false,
  });

  @override
  rtc.RTCPeerConnectionState? get connectionState => null;

  @override
  Map<String, dynamic> get getConfiguration => const {};

  @override
  rtc.RTCIceConnectionState? get iceConnectionState => null;

  @override
  rtc.RTCIceGatheringState? get iceGatheringState => null;

  @override
  rtc.RTCSignalingState? get signalingState => null;

  @override
  Future<void> addCandidate(rtc.RTCIceCandidate candidate) async {}

  @override
  Future<rtc.RTCRtpSender> addTrack(
    rtc.MediaStreamTrack track, [
    rtc.MediaStream? stream,
  ]) =>
      throw UnimplementedError();

  @override
  Future<void> addStream(rtc.MediaStream stream) async {}

  @override
  Future<rtc.RTCRtpTransceiver> addTransceiver({
    rtc.MediaStreamTrack? track,
    rtc.RTCRtpMediaType? kind,
    rtc.RTCRtpTransceiverInit? init,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> close() async {}

  @override
  Future<rtc.RTCSessionDescription> createAnswer(
          [Map<String, dynamic>? constraints]) async =>
      rtc.RTCSessionDescription(answerSdp, 'answer');

  @override
  Future<rtc.RTCDataChannel> createDataChannel(
    String label,
    rtc.RTCDataChannelInit dataChannelDict,
  ) =>
      throw UnimplementedError();

  @override
  rtc.RTCDTMFSender createDtmfSender(rtc.MediaStreamTrack track) =>
      throw UnimplementedError();

  @override
  Future<rtc.RTCSessionDescription> createOffer(
          [Map<String, dynamic>? constraints]) async =>
      rtc.RTCSessionDescription(offerSdp, 'offer');

  @override
  Future<void> dispose() async {}

  @override
  Future<rtc.RTCSessionDescription?> getLocalDescription() async => null;

  @override
  List<rtc.MediaStream?> getLocalStreams() => const [];

  @override
  Future<rtc.RTCSessionDescription?> getRemoteDescription() async => null;

  @override
  List<rtc.MediaStream?> getRemoteStreams() => const [];

  @override
  Future<List<rtc.RTCRtpReceiver>> getReceivers() async => const [];

  @override
  Future<List<rtc.RTCRtpSender>> getSenders() async => const [];

  @override
  Future<List<rtc.StatsReport>> getStats([rtc.MediaStreamTrack? track]) async =>
      const [];

  @override
  Future<List<rtc.RTCRtpTransceiver>> getTransceivers() async => const [];

  @override
  Future<void> removeStream(rtc.MediaStream stream) async {}

  @override
  Future<bool> removeTrack(rtc.RTCRtpSender sender) async => true;

  @override
  Future<void> restartIce() async {}

  @override
  Future<void> setConfiguration(Map<String, dynamic> configuration) async {}

  @override
  Future<void> setLocalDescription(
      rtc.RTCSessionDescription description) async {
    appliedSdp = description.sdp;
    if (throwOnSetDescription) throw StateError('test SDP rejection');
  }

  @override
  Future<void> setRemoteDescription(
      rtc.RTCSessionDescription description) async {
    if (throwOnSetDescription) throw StateError('test SDP rejection');
  }
}
