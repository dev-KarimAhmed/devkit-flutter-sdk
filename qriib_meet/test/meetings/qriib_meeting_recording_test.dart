import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_recorder_transport.dart';
import 'package:qriib_meet/src/meetings/qriib_meeting_recording.dart';

import '../support/recording_test_adapter.dart';

void main() {
  late RecordingTestAdapter adapter;
  late QriibMeetingRecording recording;
  late QriibRecorderTransport recorder;
  setUp(() {
    adapter = RecordingTestAdapter((_) => recorderResponse(202));
    recorder = QriibRecorderTransport(
      baseUrl: 'https://recorder.example.test/api/v1',
      dio: Dio()..httpClientAdapter = adapter,
    );
    recording = QriibMeetingRecording(
      recorder: recorder,
      toolToken: 'tool-token',
      meetingId: () => 'media-room',
      onChanged: () {},
      confirmationTimeout: const Duration(milliseconds: 20),
    )..update(connected: true, recording: false);
    addTearDown(() {
      recording.dispose();
      recorder.close();
    });
  });

  test('each command snapshots the latest session token before callbacks',
      () async {
    var token = 'old';
    recording.dispose();
    recording = QriibMeetingRecording(
      recorder: recorder,
      toolToken: 'unused',
      currentToolToken: () => token,
      meetingId: () => 'media-room',
      onChanged: () {
        token = 'new';
      },
    )..update(connected: true, recording: false);
    await recording.setRecording(true);
    expect(adapter.requests.first.headers['Authorization'], 'Bearer old');
    recording.update(connected: true, recording: true);
    await recording.setRecording(false);
    expect(adapter.requests.last.headers['Authorization'], 'Bearer new');
  });

  for (final enabled in [true, false]) {
    test('${enabled ? 'start' : 'stop'} completes on acceptance and reconciles',
        () async {
      recording.update(connected: true, recording: !enabled);
      await recording.setRecording(enabled).timeout(const Duration(seconds: 1));
      expect(recording.isPending, isTrue);
      expect(recording.isAccepted, isTrue);
      expect(recording.isRecording, !enabled);
      await recording.setRecording(enabled);
      await recording.setRecording(!enabled);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.uri.path,
          '/api/v1/recorder/${enabled ? 'start' : 'stop'}');
      recording.update(connected: true, recording: enabled);
      expect(recording.isPending, isFalse);
      expect(recording.isAccepted, isFalse);
      expect(recording.isRecording, enabled);
    });
  }

  test('server change before HTTP acceptance is retained', () async {
    final response = Completer<ResponseBody>();
    adapter = RecordingTestAdapter((_) => response.future);
    recorder.close();
    recorder = QriibRecorderTransport(
        baseUrl: 'https://recorder.example.test',
        dio: Dio()..httpClientAdapter = adapter);
    recording.dispose();
    recording = QriibMeetingRecording(
        recorder: recorder,
        toolToken: 'token',
        meetingId: () => 'media-room',
        onChanged: () {})
      ..update(connected: true, recording: false);
    final command = recording.setRecording(true);
    recording.update(connected: true, recording: true);
    response.complete(recorderResponse(202));
    await command;
    expect(recording.isPending, isFalse);
    expect(recording.isRecording, isTrue);
  });

  for (final enabled in [true, false]) {
    test('unconfirmed ${enabled ? 'start' : 'stop'} expires without error',
        () async {
      recording.update(connected: true, recording: !enabled);
      await recording.setRecording(enabled).timeout(const Duration(seconds: 1));
      expect(recording.isPending, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(recording.isRecording, !enabled);
      expect(recording.isPending, isFalse);
      expect(recording.isAccepted, isFalse);
      await recording.setRecording(enabled).timeout(const Duration(seconds: 1));
      expect(adapter.requests, hasLength(2));
    });
  }

  for (final dispose in [false, true]) {
    test(
        '${dispose ? 'disposal' : 'disconnect'} clears accepted reconciliation',
        () async {
      await recording.setRecording(true).timeout(const Duration(seconds: 1));
      if (dispose) {
        recording.dispose();
      } else {
        recording.update(connected: false, recording: false);
      }
      expect(recording.isPending, isFalse);
      expect(recording.isAccepted, isFalse);
      expect(adapter.closeCalls, isEmpty);
      expect(adapter.requests, hasLength(1));
    });
  }

  test('API rejection is safe and does not alter recording state', () async {
    recorder.close();
    adapter =
        RecordingTestAdapter((_) => recorderResponse(403, body: 'tool-token'));
    recorder = QriibRecorderTransport(
        baseUrl: 'https://recorder.example.test',
        dio: Dio()..httpClientAdapter = adapter);
    recording.dispose();
    recording = QriibMeetingRecording(
        recorder: recorder,
        toolToken: 'tool-token',
        meetingId: () => 'media-room',
        onChanged: () {})
      ..update(connected: true, recording: false);
    await expectLater(
        recording.setRecording(true),
        throwsA(isA<QriibSessionException>()
            .having((e) => e.message, 'sanitized message',
                isNot(contains('tool-token')))
            .having((e) => e.message, 'HTTP status', contains('HTTP 403'))));
    expect(recording.isPending, isFalse);
    expect(recording.isRecording, isFalse);
  });

  for (final dispose in [false, true]) {
    test(
        '${dispose ? 'disposal' : 'disconnect'} releases in-flight command and ignores late 202',
        () async {
      final response = Completer<ResponseBody>();
      final localAdapter = RecordingTestAdapter((_) => response.future);
      final localRecorder = QriibRecorderTransport(
        baseUrl: 'https://recorder.example.test',
        dio: Dio()..httpClientAdapter = localAdapter,
      );
      final localRecording = QriibMeetingRecording(
        recorder: localRecorder,
        toolToken: 'token',
        meetingId: () => 'room',
        onChanged: () {},
      )..update(connected: true, recording: false);
      final result = localRecording.setRecording(true);
      final failure =
          expectLater(result, throwsA(isA<QriibSessionException>()));
      if (dispose) {
        localRecording.dispose();
      } else {
        localRecording.update(connected: false, recording: false);
      }
      await failure.timeout(const Duration(seconds: 1));
      expect(localAdapter.closeCalls, isEmpty);
      response.complete(recorderResponse(202));
      await Future<void>.delayed(Duration.zero);
      expect(localRecording.isPending, isFalse);
      expect(localRecording.isAccepted, isFalse);
      expect(localRecording.isRecording, isFalse);
      localRecording.dispose();
      localRecorder.close();
    });
  }

  test('server updates recording independently of local commands', () {
    recording.update(connected: true, recording: true);
    expect(recording.isRecording, isTrue);
    expect(adapter.requests, isEmpty);
  });

  test('missing recorder or bad token is unavailable without IO', () async {
    for (final token in ['', 'bad\ntoken', 'valid-token']) {
      final unavailable = QriibMeetingRecording(
          recorder: null,
          toolToken: token,
          meetingId: () => 'room',
          onChanged: () {})
        ..update(connected: true, recording: false);
      await expectLater(unavailable.setRecording(true),
          throwsA(isA<QriibSessionException>()));
      unavailable.dispose();
    }
    expect(adapter.requests, isEmpty);
  });
}
