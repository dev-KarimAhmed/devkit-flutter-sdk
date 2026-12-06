//
//  Generated code. Do not modify.
//  source: meet_datamessage.proto
//
// @dart = 2.12

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_final_fields
// ignore_for_file: unnecessary_import, unnecessary_this, unused_import

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class DataMsgBodyType extends $pb.ProtobufEnum {
  static const DataMsgBodyType RAISE_HAND = DataMsgBodyType._(0, _omitEnumNames ? '' : 'RAISE_HAND');
  static const DataMsgBodyType LOWER_HAND = DataMsgBodyType._(1, _omitEnumNames ? '' : 'LOWER_HAND');
  static const DataMsgBodyType OTHER_USER_LOWER_HAND = DataMsgBodyType._(2, _omitEnumNames ? '' : 'OTHER_USER_LOWER_HAND');
  static const DataMsgBodyType FILE_UPLOAD = DataMsgBodyType._(3, _omitEnumNames ? '' : 'FILE_UPLOAD');
  static const DataMsgBodyType INFO = DataMsgBodyType._(4, _omitEnumNames ? '' : 'INFO');
  static const DataMsgBodyType ALERT = DataMsgBodyType._(5, _omitEnumNames ? '' : 'ALERT');
  static const DataMsgBodyType SEND_CHAT_MSGS = DataMsgBodyType._(6, _omitEnumNames ? '' : 'SEND_CHAT_MSGS');
  static const DataMsgBodyType CHAT = DataMsgBodyType._(19, _omitEnumNames ? '' : 'CHAT');
  static const DataMsgBodyType RENEW_TOKEN = DataMsgBodyType._(7, _omitEnumNames ? '' : 'RENEW_TOKEN');
  static const DataMsgBodyType UPDATE_LOCK_SETTINGS = DataMsgBodyType._(8, _omitEnumNames ? '' : 'UPDATE_LOCK_SETTINGS');
  static const DataMsgBodyType INIT_WHITEBOARD = DataMsgBodyType._(9, _omitEnumNames ? '' : 'INIT_WHITEBOARD');
  static const DataMsgBodyType ADD_WHITEBOARD_FILE = DataMsgBodyType._(22, _omitEnumNames ? '' : 'ADD_WHITEBOARD_FILE');
  static const DataMsgBodyType ADD_WHITEBOARD_OFFICE_FILE = DataMsgBodyType._(23, _omitEnumNames ? '' : 'ADD_WHITEBOARD_OFFICE_FILE');
  static const DataMsgBodyType PAGE_CHANGE = DataMsgBodyType._(24, _omitEnumNames ? '' : 'PAGE_CHANGE');
  static const DataMsgBodyType WHITEBOARD_APP_STATE_CHANGE = DataMsgBodyType._(25, _omitEnumNames ? '' : 'WHITEBOARD_APP_STATE_CHANGE');
  static const DataMsgBodyType USER_VISIBILITY_CHANGE = DataMsgBodyType._(10, _omitEnumNames ? '' : 'USER_VISIBILITY_CHANGE');
  static const DataMsgBodyType EXTERNAL_MEDIA_PLAYER_EVENTS = DataMsgBodyType._(11, _omitEnumNames ? '' : 'EXTERNAL_MEDIA_PLAYER_EVENTS');
  static const DataMsgBodyType POLL_CREATED = DataMsgBodyType._(12, _omitEnumNames ? '' : 'POLL_CREATED');
  static const DataMsgBodyType NEW_POLL_RESPONSE = DataMsgBodyType._(13, _omitEnumNames ? '' : 'NEW_POLL_RESPONSE');
  static const DataMsgBodyType POLL_CLOSED = DataMsgBodyType._(14, _omitEnumNames ? '' : 'POLL_CLOSED');
  static const DataMsgBodyType JOIN_BREAKOUT_ROOM = DataMsgBodyType._(15, _omitEnumNames ? '' : 'JOIN_BREAKOUT_ROOM');
  static const DataMsgBodyType SPEECH_SUBTITLE_TEXT = DataMsgBodyType._(16, _omitEnumNames ? '' : 'SPEECH_SUBTITLE_TEXT');
  static const DataMsgBodyType AZURE_COGNITIVE_SERVICE_SPEECH_TOKEN = DataMsgBodyType._(17, _omitEnumNames ? '' : 'AZURE_COGNITIVE_SERVICE_SPEECH_TOKEN');
  static const DataMsgBodyType UPDATE_ROOM_METADATA = DataMsgBodyType._(18, _omitEnumNames ? '' : 'UPDATE_ROOM_METADATA');
  static const DataMsgBodyType SCENE_UPDATE = DataMsgBodyType._(20, _omitEnumNames ? '' : 'SCENE_UPDATE');
  static const DataMsgBodyType POINTER_UPDATE = DataMsgBodyType._(21, _omitEnumNames ? '' : 'POINTER_UPDATE');
  static const DataMsgBodyType ANALYTICS_DATA = DataMsgBodyType._(26, _omitEnumNames ? '' : 'ANALYTICS_DATA');
  static const DataMsgBodyType RECLAIM_HOST = DataMsgBodyType._(27, _omitEnumNames ? '' : 'RECLAIM_HOST');

  static const $core.List<DataMsgBodyType> values = <DataMsgBodyType> [
    RAISE_HAND,
    LOWER_HAND,
    OTHER_USER_LOWER_HAND,
    FILE_UPLOAD,
    INFO,
    ALERT,
    SEND_CHAT_MSGS,
    CHAT,
    RENEW_TOKEN,
    UPDATE_LOCK_SETTINGS,
    INIT_WHITEBOARD,
    ADD_WHITEBOARD_FILE,
    ADD_WHITEBOARD_OFFICE_FILE,
    PAGE_CHANGE,
    WHITEBOARD_APP_STATE_CHANGE,
    USER_VISIBILITY_CHANGE,
    EXTERNAL_MEDIA_PLAYER_EVENTS,
    POLL_CREATED,
    NEW_POLL_RESPONSE,
    POLL_CLOSED,
    JOIN_BREAKOUT_ROOM,
    SPEECH_SUBTITLE_TEXT,
    AZURE_COGNITIVE_SERVICE_SPEECH_TOKEN,
    UPDATE_ROOM_METADATA,
    SCENE_UPDATE,
    POINTER_UPDATE,
    ANALYTICS_DATA,
    RECLAIM_HOST,
  ];

  static final $core.Map<$core.int, DataMsgBodyType> _byValue = $pb.ProtobufEnum.initByValue(values);
  static DataMsgBodyType? valueOf($core.int value) => _byValue[value];

  const DataMsgBodyType._($core.int v, $core.String n) : super(v, n);
}


const _omitEnumNames = $core.bool.fromEnvironment('protobuf.omit_enum_names');
