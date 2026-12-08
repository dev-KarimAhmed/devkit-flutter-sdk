// Copyright 2024 LiveKit, Inc.
// Modified by Qriib.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart' hide internal;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';

import '../events.dart';
import '../exceptions.dart';
import '../extensions.dart';
import '../internal/events.dart';
import '../logger.dart';
import '../managers/event.dart';
import '../options.dart';
import '../proto/qriibkit_models.pb.dart' as qriibkitModels;
import '../proto/qriibkit_rtc.pb.dart' as qriibkitRtc;
import '../support/disposable.dart';
import '../support/platform.dart';
import '../support/websocket.dart';
import '../types/other.dart';
import '../utils.dart' show Utils, UriExt;

class SignalClient extends Disposable with EventsEmittable<SignalEvent> {
  ConnectionState _connectionState = ConnectionState.disconnected;
  ConnectionState get connectionState => _connectionState;

  final WebSocketConnector _wsConnector;
  QriibKitWebSocket? _ws;
  int _socketGeneration = 0;

  final _queue = Queue<qriibkitRtc.SignalRequest>();
  Duration? _pingTimeoutDuration;
  Timer? _pingTimeoutTimer;

  Duration? _pingIntervalDuration;
  Timer? _pingIntervalTimer;

  int get pingCount => _pingCount;

  int _pingCount = 0;
  String? participantSid;

  List<ConnectivityResult> _connectivityResult = [];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  Future<bool> networkIsAvailable() async {
    // Skip check for web or flutter test
    if (kIsWeb || qriibKitPlatformIsTest()) {
      return true;
    }
    _connectivityResult = await Connectivity().checkConnectivity();
    return _connectivityResult.isNotEmpty &&
        !_connectivityResult.contains(ConnectivityResult.none);
  }

  @internal
  SignalClient(WebSocketConnector wsConnector) : _wsConnector = wsConnector {
    events.listen((event) {
      logger.fine('[SignalEvent] $event');
    });

    onDispose(() async {
      await cleanUp();
      await events.cancelAll();
      await events.dispose();
      if (!kIsWeb && !qriibKitPlatformIsTest()) {
        await _connectivitySubscription?.cancel();
        _connectivitySubscription = null;
      }
    });
  }

  @internal
  Future<void> connect(
    String uriString,
    String token, {
    required ConnectOptions connectOptions,
    required RoomOptions roomOptions,
    bool reconnect = false,
  }) async {
    // A cleanup or a newer connect invalidates every asynchronous step below.
    final cleanup = _cleanUp(notify: false, preserveQueue: reconnect);
    final generation = _socketGeneration;
    await cleanup;
    if (generation != _socketGeneration) throw StateError('Connect cancelled');
    if (!kIsWeb && !qriibKitPlatformIsTest()) {
      final result = await Connectivity().checkConnectivity();
      if (generation != _socketGeneration) {
        throw StateError('Connect cancelled');
      }
      final oldSubscription = _connectivitySubscription;
      _connectivitySubscription = null;
      await oldSubscription?.cancel();
      if (generation != _socketGeneration) {
        throw StateError('Connect cancelled');
      }
      _connectivityResult = result;
      _connectivitySubscription = Connectivity()
          .onConnectivityChanged
          .listen((List<ConnectivityResult> result) {
        if (_connectivityResult != result) {
          if (result.contains(ConnectivityResult.none)) {
            logger.warning('lost connectivity');
          } else {
            logger.info(
                'Connectivity changed, ${_connectivityResult} => ${result}');
          }
          events.emit(SignalConnectivityChangedEvent(
            oldState: _connectivityResult,
            state: result,
          ));
          _connectivityResult = result;
        }
      });

      if (_connectivityResult.contains(ConnectivityResult.none)) {
        logger.warning('no internet connection');
        throw ConnectException('no internet connection',
            reason: ConnectionErrorReason.InternalError, statusCode: 503);
      }
    }

    final rtcUri = await Utils.buildUri(
      uriString,
      token: token,
      connectOptions: connectOptions,
      roomOptions: roomOptions,
      reconnect: reconnect,
      sid: reconnect ? participantSid : null,
    );

    logger.fine(
      'SignalClient connecting to ${qriibKitUriOriginForLog(rtcUri)}',
    );

    if (generation != _socketGeneration) throw StateError('Connect cancelled');
    try {
      if (reconnect == true) {
        _connectionState = ConnectionState.reconnecting;
        events.emit(const SignalReconnectingEvent());
      } else {
        _connectionState = ConnectionState.connecting;
        events.emit(const SignalConnectingEvent());
      }
      // Attempt to connect
      var future = _wsConnector(
        rtcUri,
        options: WebSocketEventHandlers(
          onData: (data) {
            if (generation == _socketGeneration) _onSocketData(data);
          },
          onDispose: () {
            if (generation == _socketGeneration) _onSocketDispose();
          },
          onError: (error) {
            if (generation == _socketGeneration) _onSocketError(error);
          },
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      future = future.then((socket) async {
        if (generation != _socketGeneration) {
          await socket.dispose();
          throw StateError('Connect cancelled');
        }
        return socket;
      });
      final socket = await future.timeout(connectOptions.timeouts.connection);
      if (generation != _socketGeneration) {
        await socket.dispose();
        throw StateError('Connect cancelled');
      }
      _ws = socket;
      // Successful connection
      _connectionState = ConnectionState.connected;
      events.emit(const SignalConnectedEvent());
    } catch (socketError) {
      if (generation != _socketGeneration) rethrow;
      final failedGeneration = ++_socketGeneration;
      _connectionState = ConnectionState.disconnected;
      // Skip validation if reconnect mode
      if (reconnect) rethrow;

      // Attempt Validation
      var finalError = socketError;
      try {
        // Re-build same uri for validate mode
        final validateUri = await Utils.buildUri(
          uriString,
          token: token,
          connectOptions: connectOptions,
          roomOptions: roomOptions,
          validate: true,
          forceSecure: rtcUri.isSecureScheme,
        );

        final validateResponse = await http.get(
          validateUri,
          headers: {
            'Authorization': 'Bearer $token',
          },
        );
        if (validateResponse.statusCode != 200) {
          finalError = ConnectException(
              'QriibKit signal validation failed '
              '(status ${validateResponse.statusCode})',
              reason: validateResponse.statusCode >= 400
                  ? ConnectionErrorReason.NotAllowed
                  : ConnectionErrorReason.InternalError,
              statusCode: validateResponse.statusCode);
        }
      } catch (_) {
        // Validation requests include the access token in both the query and
        // authorization header. Do not surface transport errors that may echo
        // either value in their message.
        finalError = ConnectException(
          'QriibKit signal validation failed',
          reason: ConnectionErrorReason.InternalError,
        );
      } finally {
        if (failedGeneration == _socketGeneration) {
          events.emit(SignalDisconnectedEvent(
              reason: DisconnectReason.signalingConnectionFailure));
        }
        throw finalError;
      }
    }
  }

  Future<void> sendLeave() async {
    _sendRequest(qriibkitRtc.SignalRequest(
        leave: qriibkitRtc.LeaveRequest(
            canReconnect: false,
            reason: qriibkitModels.DisconnectReason.CLIENT_INITIATED)));
  }

  // resets internal state to a re-usable state
  @internal
  Future<void> cleanUp({bool notify = true}) => _cleanUp(notify: notify);

  Future<void> _cleanUp(
      {required bool notify, bool preserveQueue = false}) async {
    logger.fine('[${objectId}] cleanUp()');
    final wasConnected = _connectionState == ConnectionState.connected;
    ++_socketGeneration;
    _connectionState = ConnectionState.disconnected;
    final socket = _ws;
    _ws = null;
    if (!preserveQueue) _queue.clear();
    _clearPingInterval();
    if (notify && wasConnected && socket != null && !isDisposed) {
      events
          .emit(SignalDisconnectedEvent(reason: DisconnectReason.disconnected));
    }
    await socket?.dispose();
  }

  void _sendRequest(
    qriibkitRtc.SignalRequest req, {
    bool enqueueIfReconnecting = true,
  }) {
    if (isDisposed) {
      logger.warning('[$objectId] Could not send message, already disposed');
      return;
    }

    if (connectionState == ConnectionState.reconnecting &&
        req._canQueue() &&
        enqueueIfReconnecting) {
      _queue.add(req);
      return;
    }

    if (connectionState != ConnectionState.connected) {
      logger
          .warning('[$objectId] Could not send message, socket not connected');
      return;
    }

    _ws?.send(req.writeToBuffer());
  }

  Future<void> _onSocketData(dynamic message) async {
    if (message is! List<int>) return;
    final msg = qriibkitRtc.SignalResponse.fromBuffer(message);

    switch (msg.whichMessage()) {
      case qriibkitRtc.SignalResponse_Message.join:
        if (msg.join.pingTimeout > 0) {
          _pingTimeoutDuration = Duration(seconds: msg.join.pingTimeout);
          _pingIntervalDuration = Duration(seconds: msg.join.pingInterval);
          logger.info(
              'ping config timeout: ${msg.join.pingTimeout}, interval: ${msg.join.pingInterval} ');
          _startPingInterval();
        }
        participantSid = msg.join.participant.sid;
        events.emit(SignalJoinResponseEvent(response: msg.join));
        break;
      case qriibkitRtc.SignalResponse_Message.answer:
        events.emit(SignalAnswerEvent(sd: msg.answer.toSDKType()));
        break;
      case qriibkitRtc.SignalResponse_Message.offer:
        events.emit(SignalOfferEvent(sd: msg.offer.toSDKType()));
        break;
      case qriibkitRtc.SignalResponse_Message.trickle:
        events.emit(SignalTrickleEvent(
          candidate: RTCIceCandidateExt.fromJson(msg.trickle.candidateInit),
          target: msg.trickle.target,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.update:
        events.emit(SignalParticipantUpdateEvent(
            participants: msg.update.participants));
        break;
      case qriibkitRtc.SignalResponse_Message.trackPublished:
        events.emit(SignalLocalTrackPublishedEvent(
          cid: msg.trackPublished.cid,
          track: msg.trackPublished.track,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.trackUnpublished:
        events.emit(SignalTrackUnpublishedEvent(
          trackSid: msg.trackUnpublished.trackSid,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.trackSubscribed:
        events.emit(SignalLocalTrackSubscribedEvent(
          trackSid: msg.trackSubscribed.trackSid,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.speakersChanged:
        events.emit(
            SignalSpeakersChangedEvent(speakers: msg.speakersChanged.speakers));
        break;
      case qriibkitRtc.SignalResponse_Message.roomUpdate:
        events.emit(SignalRoomUpdateEvent(room: msg.roomUpdate.room));
        break;
      case qriibkitRtc.SignalResponse_Message.connectionQuality:
        events.emit(SignalConnectionQualityUpdateEvent(
          updates: msg.connectionQuality.updates,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.leave:
        events.emit(SignalLeaveEvent(request: msg.leave));
        break;
      case qriibkitRtc.SignalResponse_Message.mute:
        events.emit(SignalRemoteMuteTrackEvent(
          sid: msg.mute.sid,
          muted: msg.mute.muted,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.streamStateUpdate:
        events.emit(SignalStreamStateUpdatedEvent(
          updates: msg.streamStateUpdate.streamStates,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.subscribedQualityUpdate:
        events.emit(SignalSubscribedQualityUpdatedEvent(
          trackSid: msg.subscribedQualityUpdate.trackSid,
          // ignore: deprecated_member_use_from_same_package
          subscribedQualities: msg.subscribedQualityUpdate.subscribedQualities,
          subscribedCodecs: msg.subscribedQualityUpdate.subscribedCodecs,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.subscriptionPermissionUpdate:
        events.emit(SignalSubscriptionPermissionUpdateEvent(
          participantSid: msg.subscriptionPermissionUpdate.participantSid,
          trackSid: msg.subscriptionPermissionUpdate.trackSid,
          allowed: msg.subscriptionPermissionUpdate.allowed,
        ));
        break;
      case qriibkitRtc.SignalResponse_Message.refreshToken:
        events.emit(SignalTokenUpdatedEvent(token: msg.refreshToken));
        break;
      case qriibkitRtc.SignalResponse_Message.notSet:
        logger.info('signal message not set');
        break;
      case qriibkitRtc.SignalResponse_Message.pong:
        _pingCount++;
        _resetPingTimeout();
        break;
      case qriibkitRtc.SignalResponse_Message.reconnect:
        events.emit(SignalReconnectResponseEvent(response: msg.reconnect));
        break;
      default:
        logger.warning('received unknown signal message');
    }
  }

  void _onSocketError(dynamic error) {
    logger.warning('received websocket error');
  }

  void _onSocketDispose() {
    // don't emit event's when reconnecting state
    logger.fine('SignalClient did disconnect ${_connectionState}');
    if (_connectionState == ConnectionState.reconnecting) {
      return;
    }
    _connectionState = ConnectionState.disconnected;
    events.emit(SignalDisconnectedEvent(reason: DisconnectReason.disconnected));
  }

  void _sendPing() {
    _sendRequest(qriibkitRtc.SignalRequest()
      ..ping = Int64(DateTime.timestamp().millisecondsSinceEpoch));
  }

  void _startPingInterval() {
    _clearPingInterval();
    _resetPingTimeout();

    if (_pingIntervalDuration == null) {
      logger.warning('ping timeout duration not set');
      return;
    }

    _pingIntervalTimer ??=
        Timer.periodic(_pingIntervalDuration!, (_) => _sendPing());
  }

  void _clearPingInterval() {
    _clearPingTimeout();
    _pingIntervalTimer?.cancel();
    _pingIntervalTimer = null;
  }

  void _resetPingTimeout() {
    _clearPingTimeout();
    if (_pingTimeoutDuration == null) {
      logger.warning('ping timeout duration not set');
      return;
    }
    _pingTimeoutTimer ??= Timer(_pingTimeoutDuration!, () {
      logger.warning('ping timeout');
      _onSocketDispose();
    });
  }

  void _clearPingTimeout() {
    _pingTimeoutTimer?.cancel();
    _pingTimeoutTimer = null;
  }
}

extension SignalClientRequests on SignalClient {
  @internal
  void sendOffer(rtc.RTCSessionDescription offer) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        offer: offer.toPBType(),
      ));

  @internal
  void sendAnswer(rtc.RTCSessionDescription answer) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        answer: answer.toPBType(),
      ));

  @internal
  void sendIceCandidate(
          rtc.RTCIceCandidate candidate, qriibkitRtc.SignalTarget target) =>
      _sendRequest(
        qriibkitRtc.SignalRequest(
          trickle: qriibkitRtc.TrickleRequest(
            candidateInit: candidate.toJson(),
            target: target,
          ),
        ),
      );

  @internal
  void sendMuteTrack(String trackSid, bool muted) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        mute: qriibkitRtc.MuteTrackRequest(
          sid: trackSid,
          muted: muted,
        ),
      ));

  @internal
  void sendAddTrack(qriibkitRtc.AddTrackRequest req) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        addTrack: req,
      ));

  @internal
  void sendUpdateLocalMetadata(
          qriibkitRtc.UpdateParticipantMetadata metadata) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        updateMetadata: metadata,
      ));

  @internal
  void sendUpdateTrackSettings(qriibkitRtc.UpdateTrackSettings settings) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        trackSetting: settings,
      ));

  @internal
  void sendUpdateSubscription(qriibkitRtc.UpdateSubscription subscription) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        subscription: subscription,
      ));

  @internal
  void sendUpdateSubscriptionPermissions({
    required bool allParticipants,
    required Iterable<qriibkitRtc.TrackPermission> trackPermissions,
  }) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        subscriptionPermission: qriibkitRtc.SubscriptionPermission(
          allParticipants: allParticipants,
          trackPermissions: trackPermissions,
        ),
      ));

  @internal
  void sendLeave() => _sendRequest(qriibkitRtc.SignalRequest(
        leave: qriibkitRtc.LeaveRequest(),
      ));

  @internal
  void sendSyncState({
    required qriibkitRtc.SessionDescription? answer,
    required qriibkitRtc.UpdateSubscription subscription,
    required Iterable<qriibkitRtc.TrackPublishedResponse>? publishTracks,
    required Iterable<qriibkitRtc.DataChannelInfo>? dataChannelInfo,
    required List<String> trackSidsDisabled,
    List<qriibkitRtc.DataChannelReceiveState>? dataChannelReceiveStates,
  }) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        syncState: qriibkitRtc.SyncState(
          answer: answer,
          subscription: subscription,
          publishTracks: publishTracks,
          dataChannels: dataChannelInfo,
          trackSidsDisabled: trackSidsDisabled,
          datachannelReceiveStates: dataChannelReceiveStates,
        ),
      ));

  @internal
  void sendSimulateScenario({
    int? speakerUpdate,
    bool? nodeFailure,
    bool? migration,
    bool? serverLeave,
    bool? switchCandidate,
  }) =>
      _sendRequest(qriibkitRtc.SignalRequest(
        simulate: qriibkitRtc.SimulateScenario(
          speakerUpdate: speakerUpdate,
          nodeFailure: nodeFailure,
          migration: migration,
          serverLeave: serverLeave,
          switchCandidateProtocol: (switchCandidate != null && switchCandidate)
              ? qriibkitRtc.CandidateProtocol.TCP
              : null,
        ),
      ));
}

// private methods
extension on qriibkitRtc.SignalRequest {
  // returns if this request can be queued
  bool _canQueue() => ![
        // list of types that cannot be queued
        qriibkitRtc.SignalRequest_Message.syncState,
        qriibkitRtc.SignalRequest_Message.trickle,
        qriibkitRtc.SignalRequest_Message.answer,
        qriibkitRtc.SignalRequest_Message.simulate
      ].contains(whichMessage());
}

// internal methods
extension SignalClientInternalMethods on SignalClient {
  @internal
  void sendQueuedRequests() {
    // queue is empty
    if (_queue.isEmpty) return;
    // send requests
    for (final request in _queue) {
      _sendRequest(request, enqueueIfReconnecting: false);
    }
    _queue.clear();
  }

  @internal
  void clearQueue() => _queue.clear();
}
