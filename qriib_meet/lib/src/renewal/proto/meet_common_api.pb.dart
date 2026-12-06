//
//  Generated code. Do not modify.
//  source: meet_common_api.proto
//
// @dart = 2.12

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_final_fields
// ignore_for_file: unnecessary_import, unnecessary_this, unused_import

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'meet_common_api.pbenum.dart';
import 'meet_datamessage.pbenum.dart' as $0;

export 'meet_common_api.pbenum.dart';

class CommonResponse extends $pb.GeneratedMessage {
  factory CommonResponse({
    $core.bool? status,
    $core.String? msg,
  }) {
    final $result = create();
    if (status != null) {
      $result.status = status;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    return $result;
  }
  CommonResponse._() : super();
  factory CommonResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CommonResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CommonResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'status')
    ..aOS(2, _omitFieldNames ? '' : 'msg')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CommonResponse clone() => CommonResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CommonResponse copyWith(void Function(CommonResponse) updates) => super.copyWith((message) => updates(message as CommonResponse)) as CommonResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CommonResponse create() => CommonResponse._();
  CommonResponse createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CommonResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CommonResponse>(create);
  static CommonResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get status => $_getBF(0);
  @$pb.TagNumber(1)
  set status($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get msg => $_getSZ(1);
  @$pb.TagNumber(2)
  set msg($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMsg() => $_has(1);
  @$pb.TagNumber(2)
  void clearMsg() => clearField(2);
}

class VerifyTokenReq extends $pb.GeneratedMessage {
  factory VerifyTokenReq({
    $core.bool? isProduction,
  }) {
    final $result = create();
    if (isProduction != null) {
      $result.isProduction = isProduction;
    }
    return $result;
  }
  VerifyTokenReq._() : super();
  factory VerifyTokenReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory VerifyTokenReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'VerifyTokenReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'isProduction')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  VerifyTokenReq clone() => VerifyTokenReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  VerifyTokenReq copyWith(void Function(VerifyTokenReq) updates) => super.copyWith((message) => updates(message as VerifyTokenReq)) as VerifyTokenReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static VerifyTokenReq create() => VerifyTokenReq._();
  VerifyTokenReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static VerifyTokenReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<VerifyTokenReq>(create);
  static VerifyTokenReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get isProduction => $_getBF(0);
  @$pb.TagNumber(1)
  set isProduction($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIsProduction() => $_has(0);
  @$pb.TagNumber(1)
  void clearIsProduction() => clearField(1);
}

class VerifyTokenRes extends $pb.GeneratedMessage {
  factory VerifyTokenRes({
    $core.bool? status,
    $core.String? msg,
    $core.String? serverVersion,
    $core.String? roomId,
    $core.String? userId,
  }) {
    final $result = create();
    if (status != null) {
      $result.status = status;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    if (serverVersion != null) {
      $result.serverVersion = serverVersion;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    return $result;
  }
  VerifyTokenRes._() : super();
  factory VerifyTokenRes.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory VerifyTokenRes.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'VerifyTokenRes', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'status')
    ..aOS(2, _omitFieldNames ? '' : 'msg')
    ..aOS(4, _omitFieldNames ? '' : 'serverVersion')
    ..aOS(5, _omitFieldNames ? '' : 'roomId')
    ..aOS(6, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  VerifyTokenRes clone() => VerifyTokenRes()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  VerifyTokenRes copyWith(void Function(VerifyTokenRes) updates) => super.copyWith((message) => updates(message as VerifyTokenRes)) as VerifyTokenRes;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static VerifyTokenRes create() => VerifyTokenRes._();
  VerifyTokenRes createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static VerifyTokenRes getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<VerifyTokenRes>(create);
  static VerifyTokenRes? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get status => $_getBF(0);
  @$pb.TagNumber(1)
  set status($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get msg => $_getSZ(1);
  @$pb.TagNumber(2)
  set msg($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMsg() => $_has(1);
  @$pb.TagNumber(2)
  void clearMsg() => clearField(2);

  @$pb.TagNumber(4)
  $core.String get serverVersion => $_getSZ(2);
  @$pb.TagNumber(4)
  set serverVersion($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(4)
  $core.bool hasServerVersion() => $_has(2);
  @$pb.TagNumber(4)
  void clearServerVersion() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get roomId => $_getSZ(3);
  @$pb.TagNumber(5)
  set roomId($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(5)
  $core.bool hasRoomId() => $_has(3);
  @$pb.TagNumber(5)
  void clearRoomId() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get userId => $_getSZ(4);
  @$pb.TagNumber(6)
  set userId($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(6)
  $core.bool hasUserId() => $_has(4);
  @$pb.TagNumber(6)
  void clearUserId() => clearField(6);
}

class MuteUnMuteTrackReq extends $pb.GeneratedMessage {
  factory MuteUnMuteTrackReq({
    $core.String? sid,
    $core.String? roomId,
    $core.String? userId,
    $core.String? trackSid,
    $core.bool? muted,
    $core.String? requestedUserId,
  }) {
    final $result = create();
    if (sid != null) {
      $result.sid = sid;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (trackSid != null) {
      $result.trackSid = trackSid;
    }
    if (muted != null) {
      $result.muted = muted;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    return $result;
  }
  MuteUnMuteTrackReq._() : super();
  factory MuteUnMuteTrackReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory MuteUnMuteTrackReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'MuteUnMuteTrackReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'sid')
    ..aOS(2, _omitFieldNames ? '' : 'roomId')
    ..aOS(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'trackSid')
    ..aOB(5, _omitFieldNames ? '' : 'muted')
    ..aOS(6, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  MuteUnMuteTrackReq clone() => MuteUnMuteTrackReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  MuteUnMuteTrackReq copyWith(void Function(MuteUnMuteTrackReq) updates) => super.copyWith((message) => updates(message as MuteUnMuteTrackReq)) as MuteUnMuteTrackReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MuteUnMuteTrackReq create() => MuteUnMuteTrackReq._();
  MuteUnMuteTrackReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MuteUnMuteTrackReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MuteUnMuteTrackReq>(create);
  static MuteUnMuteTrackReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sid => $_getSZ(0);
  @$pb.TagNumber(1)
  set sid($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasSid() => $_has(0);
  @$pb.TagNumber(1)
  void clearSid() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get roomId => $_getSZ(1);
  @$pb.TagNumber(2)
  set roomId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasRoomId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoomId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get userId => $_getSZ(2);
  @$pb.TagNumber(3)
  set userId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get trackSid => $_getSZ(3);
  @$pb.TagNumber(4)
  set trackSid($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasTrackSid() => $_has(3);
  @$pb.TagNumber(4)
  void clearTrackSid() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get muted => $_getBF(4);
  @$pb.TagNumber(5)
  set muted($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasMuted() => $_has(4);
  @$pb.TagNumber(5)
  void clearMuted() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get requestedUserId => $_getSZ(5);
  @$pb.TagNumber(6)
  set requestedUserId($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasRequestedUserId() => $_has(5);
  @$pb.TagNumber(6)
  void clearRequestedUserId() => clearField(6);
}

class RemoveParticipantReq extends $pb.GeneratedMessage {
  factory RemoveParticipantReq({
    $core.String? sid,
    $core.String? roomId,
    $core.String? userId,
    $core.String? msg,
    $core.bool? blockUser,
  }) {
    final $result = create();
    if (sid != null) {
      $result.sid = sid;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    if (blockUser != null) {
      $result.blockUser = blockUser;
    }
    return $result;
  }
  RemoveParticipantReq._() : super();
  factory RemoveParticipantReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory RemoveParticipantReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'RemoveParticipantReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'sid')
    ..aOS(2, _omitFieldNames ? '' : 'roomId')
    ..aOS(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'msg')
    ..aOB(5, _omitFieldNames ? '' : 'blockUser')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  RemoveParticipantReq clone() => RemoveParticipantReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  RemoveParticipantReq copyWith(void Function(RemoveParticipantReq) updates) => super.copyWith((message) => updates(message as RemoveParticipantReq)) as RemoveParticipantReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RemoveParticipantReq create() => RemoveParticipantReq._();
  RemoveParticipantReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static RemoveParticipantReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RemoveParticipantReq>(create);
  static RemoveParticipantReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sid => $_getSZ(0);
  @$pb.TagNumber(1)
  set sid($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasSid() => $_has(0);
  @$pb.TagNumber(1)
  void clearSid() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get roomId => $_getSZ(1);
  @$pb.TagNumber(2)
  set roomId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasRoomId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoomId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get userId => $_getSZ(2);
  @$pb.TagNumber(3)
  set userId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get msg => $_getSZ(3);
  @$pb.TagNumber(4)
  set msg($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasMsg() => $_has(3);
  @$pb.TagNumber(4)
  void clearMsg() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get blockUser => $_getBF(4);
  @$pb.TagNumber(5)
  set blockUser($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasBlockUser() => $_has(4);
  @$pb.TagNumber(5)
  void clearBlockUser() => clearField(5);
}

class DataMessageReq extends $pb.GeneratedMessage {
  factory DataMessageReq({
    $core.String? roomId,
    $core.String? roomSid,
    $core.String? userId,
    $core.String? userSid,
    $0.DataMsgBodyType? msgBodyType,
    $core.String? msg,
    $core.String? requestedUserId,
    $core.Iterable<$core.String>? sendTo,
    $core.bool? isAdmin,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (roomSid != null) {
      $result.roomSid = roomSid;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (userSid != null) {
      $result.userSid = userSid;
    }
    if (msgBodyType != null) {
      $result.msgBodyType = msgBodyType;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    if (sendTo != null) {
      $result.sendTo.addAll(sendTo);
    }
    if (isAdmin != null) {
      $result.isAdmin = isAdmin;
    }
    return $result;
  }
  DataMessageReq._() : super();
  factory DataMessageReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory DataMessageReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'DataMessageReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'roomSid')
    ..aOS(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'userSid')
    ..e<$0.DataMsgBodyType>(5, _omitFieldNames ? '' : 'msgBodyType', $pb.PbFieldType.OE, defaultOrMaker: $0.DataMsgBodyType.RAISE_HAND, valueOf: $0.DataMsgBodyType.valueOf, enumValues: $0.DataMsgBodyType.values)
    ..aOS(6, _omitFieldNames ? '' : 'msg')
    ..aOS(7, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..pPS(8, _omitFieldNames ? '' : 'sendTo')
    ..aOB(9, _omitFieldNames ? '' : 'isAdmin')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  DataMessageReq clone() => DataMessageReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  DataMessageReq copyWith(void Function(DataMessageReq) updates) => super.copyWith((message) => updates(message as DataMessageReq)) as DataMessageReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static DataMessageReq create() => DataMessageReq._();
  DataMessageReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static DataMessageReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DataMessageReq>(create);
  static DataMessageReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get roomSid => $_getSZ(1);
  @$pb.TagNumber(2)
  set roomSid($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasRoomSid() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoomSid() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get userId => $_getSZ(2);
  @$pb.TagNumber(3)
  set userId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get userSid => $_getSZ(3);
  @$pb.TagNumber(4)
  set userSid($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasUserSid() => $_has(3);
  @$pb.TagNumber(4)
  void clearUserSid() => clearField(4);

  @$pb.TagNumber(5)
  $0.DataMsgBodyType get msgBodyType => $_getN(4);
  @$pb.TagNumber(5)
  set msgBodyType($0.DataMsgBodyType v) { setField(5, v); }
  @$pb.TagNumber(5)
  $core.bool hasMsgBodyType() => $_has(4);
  @$pb.TagNumber(5)
  void clearMsgBodyType() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get msg => $_getSZ(5);
  @$pb.TagNumber(6)
  set msg($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasMsg() => $_has(5);
  @$pb.TagNumber(6)
  void clearMsg() => clearField(6);

  @$pb.TagNumber(7)
  $core.String get requestedUserId => $_getSZ(6);
  @$pb.TagNumber(7)
  set requestedUserId($core.String v) { $_setString(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasRequestedUserId() => $_has(6);
  @$pb.TagNumber(7)
  void clearRequestedUserId() => clearField(7);

  @$pb.TagNumber(8)
  $core.List<$core.String> get sendTo => $_getList(7);

  @$pb.TagNumber(9)
  $core.bool get isAdmin => $_getBF(8);
  @$pb.TagNumber(9)
  set isAdmin($core.bool v) { $_setBool(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasIsAdmin() => $_has(8);
  @$pb.TagNumber(9)
  void clearIsAdmin() => clearField(9);
}

class RoomEndAPIReq extends $pb.GeneratedMessage {
  factory RoomEndAPIReq({
    $core.String? roomId,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    return $result;
  }
  RoomEndAPIReq._() : super();
  factory RoomEndAPIReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory RoomEndAPIReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'RoomEndAPIReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  RoomEndAPIReq clone() => RoomEndAPIReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  RoomEndAPIReq copyWith(void Function(RoomEndAPIReq) updates) => super.copyWith((message) => updates(message as RoomEndAPIReq)) as RoomEndAPIReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RoomEndAPIReq create() => RoomEndAPIReq._();
  RoomEndAPIReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static RoomEndAPIReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RoomEndAPIReq>(create);
  static RoomEndAPIReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);
}

class ChangeVisibilityRes extends $pb.GeneratedMessage {
  factory ChangeVisibilityRes({
    $core.String? roomId,
    $core.bool? visibleNotepad,
    $core.bool? visibleWhiteBoard,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (visibleNotepad != null) {
      $result.visibleNotepad = visibleNotepad;
    }
    if (visibleWhiteBoard != null) {
      $result.visibleWhiteBoard = visibleWhiteBoard;
    }
    return $result;
  }
  ChangeVisibilityRes._() : super();
  factory ChangeVisibilityRes.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ChangeVisibilityRes.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ChangeVisibilityRes', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOB(2, _omitFieldNames ? '' : 'visibleNotepad')
    ..aOB(3, _omitFieldNames ? '' : 'visibleWhiteBoard')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ChangeVisibilityRes clone() => ChangeVisibilityRes()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ChangeVisibilityRes copyWith(void Function(ChangeVisibilityRes) updates) => super.copyWith((message) => updates(message as ChangeVisibilityRes)) as ChangeVisibilityRes;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ChangeVisibilityRes create() => ChangeVisibilityRes._();
  ChangeVisibilityRes createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ChangeVisibilityRes getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangeVisibilityRes>(create);
  static ChangeVisibilityRes? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.bool get visibleNotepad => $_getBF(1);
  @$pb.TagNumber(2)
  set visibleNotepad($core.bool v) { $_setBool(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasVisibleNotepad() => $_has(1);
  @$pb.TagNumber(2)
  void clearVisibleNotepad() => clearField(2);

  @$pb.TagNumber(3)
  $core.bool get visibleWhiteBoard => $_getBF(2);
  @$pb.TagNumber(3)
  set visibleWhiteBoard($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasVisibleWhiteBoard() => $_has(2);
  @$pb.TagNumber(3)
  void clearVisibleWhiteBoard() => clearField(3);
}

class SwitchPresenterReq extends $pb.GeneratedMessage {
  factory SwitchPresenterReq({
    SwitchPresenterTask? task,
    $core.String? userId,
    $core.String? roomId,
    $core.String? requestedUserId,
  }) {
    final $result = create();
    if (task != null) {
      $result.task = task;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    return $result;
  }
  SwitchPresenterReq._() : super();
  factory SwitchPresenterReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SwitchPresenterReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SwitchPresenterReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..e<SwitchPresenterTask>(1, _omitFieldNames ? '' : 'task', $pb.PbFieldType.OE, defaultOrMaker: SwitchPresenterTask.PROMOTE, valueOf: SwitchPresenterTask.valueOf, enumValues: SwitchPresenterTask.values)
    ..aOS(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'roomId')
    ..aOS(4, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SwitchPresenterReq clone() => SwitchPresenterReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SwitchPresenterReq copyWith(void Function(SwitchPresenterReq) updates) => super.copyWith((message) => updates(message as SwitchPresenterReq)) as SwitchPresenterReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SwitchPresenterReq create() => SwitchPresenterReq._();
  SwitchPresenterReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static SwitchPresenterReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SwitchPresenterReq>(create);
  static SwitchPresenterReq? _defaultInstance;

  @$pb.TagNumber(1)
  SwitchPresenterTask get task => $_getN(0);
  @$pb.TagNumber(1)
  set task(SwitchPresenterTask v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasTask() => $_has(0);
  @$pb.TagNumber(1)
  void clearTask() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get userId => $_getSZ(1);
  @$pb.TagNumber(2)
  set userId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get roomId => $_getSZ(2);
  @$pb.TagNumber(3)
  set roomId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasRoomId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRoomId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestedUserId => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestedUserId($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasRequestedUserId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestedUserId() => clearField(4);
}

class ExternalMediaPlayerReq extends $pb.GeneratedMessage {
  factory ExternalMediaPlayerReq({
    ExternalMediaPlayerTask? task,
    $core.String? url,
    $core.double? seekTo,
    $core.String? roomId,
    $core.String? userId,
  }) {
    final $result = create();
    if (task != null) {
      $result.task = task;
    }
    if (url != null) {
      $result.url = url;
    }
    if (seekTo != null) {
      $result.seekTo = seekTo;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    return $result;
  }
  ExternalMediaPlayerReq._() : super();
  factory ExternalMediaPlayerReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ExternalMediaPlayerReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ExternalMediaPlayerReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..e<ExternalMediaPlayerTask>(1, _omitFieldNames ? '' : 'task', $pb.PbFieldType.OE, defaultOrMaker: ExternalMediaPlayerTask.START_PLAYBACK, valueOf: ExternalMediaPlayerTask.valueOf, enumValues: ExternalMediaPlayerTask.values)
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..a<$core.double>(3, _omitFieldNames ? '' : 'seekTo', $pb.PbFieldType.OD)
    ..aOS(4, _omitFieldNames ? '' : 'roomId')
    ..aOS(5, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ExternalMediaPlayerReq clone() => ExternalMediaPlayerReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ExternalMediaPlayerReq copyWith(void Function(ExternalMediaPlayerReq) updates) => super.copyWith((message) => updates(message as ExternalMediaPlayerReq)) as ExternalMediaPlayerReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExternalMediaPlayerReq create() => ExternalMediaPlayerReq._();
  ExternalMediaPlayerReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ExternalMediaPlayerReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExternalMediaPlayerReq>(create);
  static ExternalMediaPlayerReq? _defaultInstance;

  @$pb.TagNumber(1)
  ExternalMediaPlayerTask get task => $_getN(0);
  @$pb.TagNumber(1)
  set task(ExternalMediaPlayerTask v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasTask() => $_has(0);
  @$pb.TagNumber(1)
  void clearTask() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => clearField(2);

  @$pb.TagNumber(3)
  $core.double get seekTo => $_getN(2);
  @$pb.TagNumber(3)
  set seekTo($core.double v) { $_setDouble(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasSeekTo() => $_has(2);
  @$pb.TagNumber(3)
  void clearSeekTo() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get roomId => $_getSZ(3);
  @$pb.TagNumber(4)
  set roomId($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasRoomId() => $_has(3);
  @$pb.TagNumber(4)
  void clearRoomId() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get userId => $_getSZ(4);
  @$pb.TagNumber(5)
  set userId($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasUserId() => $_has(4);
  @$pb.TagNumber(5)
  void clearUserId() => clearField(5);
}

class ExternalDisplayLinkReq extends $pb.GeneratedMessage {
  factory ExternalDisplayLinkReq({
    ExternalDisplayLinkTask? task,
    $core.String? url,
    $core.String? roomId,
    $core.String? userId,
  }) {
    final $result = create();
    if (task != null) {
      $result.task = task;
    }
    if (url != null) {
      $result.url = url;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    return $result;
  }
  ExternalDisplayLinkReq._() : super();
  factory ExternalDisplayLinkReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ExternalDisplayLinkReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ExternalDisplayLinkReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..e<ExternalDisplayLinkTask>(1, _omitFieldNames ? '' : 'task', $pb.PbFieldType.OE, defaultOrMaker: ExternalDisplayLinkTask.START_EXTERNAL_LINK, valueOf: ExternalDisplayLinkTask.valueOf, enumValues: ExternalDisplayLinkTask.values)
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOS(4, _omitFieldNames ? '' : 'roomId')
    ..aOS(5, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ExternalDisplayLinkReq clone() => ExternalDisplayLinkReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ExternalDisplayLinkReq copyWith(void Function(ExternalDisplayLinkReq) updates) => super.copyWith((message) => updates(message as ExternalDisplayLinkReq)) as ExternalDisplayLinkReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExternalDisplayLinkReq create() => ExternalDisplayLinkReq._();
  ExternalDisplayLinkReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ExternalDisplayLinkReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExternalDisplayLinkReq>(create);
  static ExternalDisplayLinkReq? _defaultInstance;

  @$pb.TagNumber(1)
  ExternalDisplayLinkTask get task => $_getN(0);
  @$pb.TagNumber(1)
  set task(ExternalDisplayLinkTask v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasTask() => $_has(0);
  @$pb.TagNumber(1)
  void clearTask() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => clearField(2);

  @$pb.TagNumber(4)
  $core.String get roomId => $_getSZ(2);
  @$pb.TagNumber(4)
  set roomId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(4)
  $core.bool hasRoomId() => $_has(2);
  @$pb.TagNumber(4)
  void clearRoomId() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get userId => $_getSZ(3);
  @$pb.TagNumber(5)
  set userId($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(5)
  $core.bool hasUserId() => $_has(3);
  @$pb.TagNumber(5)
  void clearUserId() => clearField(5);
}

class CreateEtherpadSessionRes extends $pb.GeneratedMessage {
  factory CreateEtherpadSessionRes({
    $core.bool? status,
    $core.String? msg,
    $core.String? padId,
    $core.String? readonlyPadId,
  }) {
    final $result = create();
    if (status != null) {
      $result.status = status;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    if (padId != null) {
      $result.padId = padId;
    }
    if (readonlyPadId != null) {
      $result.readonlyPadId = readonlyPadId;
    }
    return $result;
  }
  CreateEtherpadSessionRes._() : super();
  factory CreateEtherpadSessionRes.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CreateEtherpadSessionRes.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CreateEtherpadSessionRes', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'status')
    ..aOS(2, _omitFieldNames ? '' : 'msg')
    ..aOS(3, _omitFieldNames ? '' : 'padId')
    ..aOS(4, _omitFieldNames ? '' : 'readonlyPadId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CreateEtherpadSessionRes clone() => CreateEtherpadSessionRes()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CreateEtherpadSessionRes copyWith(void Function(CreateEtherpadSessionRes) updates) => super.copyWith((message) => updates(message as CreateEtherpadSessionRes)) as CreateEtherpadSessionRes;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CreateEtherpadSessionRes create() => CreateEtherpadSessionRes._();
  CreateEtherpadSessionRes createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CreateEtherpadSessionRes getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CreateEtherpadSessionRes>(create);
  static CreateEtherpadSessionRes? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get status => $_getBF(0);
  @$pb.TagNumber(1)
  set status($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get msg => $_getSZ(1);
  @$pb.TagNumber(2)
  set msg($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMsg() => $_has(1);
  @$pb.TagNumber(2)
  void clearMsg() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get padId => $_getSZ(2);
  @$pb.TagNumber(3)
  set padId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasPadId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPadId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get readonlyPadId => $_getSZ(3);
  @$pb.TagNumber(4)
  set readonlyPadId($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasReadonlyPadId() => $_has(3);
  @$pb.TagNumber(4)
  void clearReadonlyPadId() => clearField(4);
}

class CleanEtherpadReq extends $pb.GeneratedMessage {
  factory CleanEtherpadReq({
    $core.String? roomId,
    $core.String? nodeId,
    $core.String? padId,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (nodeId != null) {
      $result.nodeId = nodeId;
    }
    if (padId != null) {
      $result.padId = padId;
    }
    return $result;
  }
  CleanEtherpadReq._() : super();
  factory CleanEtherpadReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CleanEtherpadReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CleanEtherpadReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'nodeId')
    ..aOS(3, _omitFieldNames ? '' : 'padId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CleanEtherpadReq clone() => CleanEtherpadReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CleanEtherpadReq copyWith(void Function(CleanEtherpadReq) updates) => super.copyWith((message) => updates(message as CleanEtherpadReq)) as CleanEtherpadReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CleanEtherpadReq create() => CleanEtherpadReq._();
  CleanEtherpadReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CleanEtherpadReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CleanEtherpadReq>(create);
  static CleanEtherpadReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get nodeId => $_getSZ(1);
  @$pb.TagNumber(2)
  set nodeId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasNodeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearNodeId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get padId => $_getSZ(2);
  @$pb.TagNumber(3)
  set padId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasPadId() => $_has(2);
  @$pb.TagNumber(3)
  void clearPadId() => clearField(3);
}

class ChangeEtherpadStatusReq extends $pb.GeneratedMessage {
  factory ChangeEtherpadStatusReq({
    $core.String? roomId,
    $core.bool? isActive,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (isActive != null) {
      $result.isActive = isActive;
    }
    return $result;
  }
  ChangeEtherpadStatusReq._() : super();
  factory ChangeEtherpadStatusReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ChangeEtherpadStatusReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ChangeEtherpadStatusReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOB(2, _omitFieldNames ? '' : 'isActive')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ChangeEtherpadStatusReq clone() => ChangeEtherpadStatusReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ChangeEtherpadStatusReq copyWith(void Function(ChangeEtherpadStatusReq) updates) => super.copyWith((message) => updates(message as ChangeEtherpadStatusReq)) as ChangeEtherpadStatusReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ChangeEtherpadStatusReq create() => ChangeEtherpadStatusReq._();
  ChangeEtherpadStatusReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ChangeEtherpadStatusReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangeEtherpadStatusReq>(create);
  static ChangeEtherpadStatusReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.bool get isActive => $_getBF(1);
  @$pb.TagNumber(2)
  set isActive($core.bool v) { $_setBool(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasIsActive() => $_has(1);
  @$pb.TagNumber(2)
  void clearIsActive() => clearField(2);
}

class ApproveWaitingUsersReq extends $pb.GeneratedMessage {
  factory ApproveWaitingUsersReq({
    $core.String? roomId,
    $core.String? userId,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    return $result;
  }
  ApproveWaitingUsersReq._() : super();
  factory ApproveWaitingUsersReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ApproveWaitingUsersReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ApproveWaitingUsersReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'userId')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ApproveWaitingUsersReq clone() => ApproveWaitingUsersReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ApproveWaitingUsersReq copyWith(void Function(ApproveWaitingUsersReq) updates) => super.copyWith((message) => updates(message as ApproveWaitingUsersReq)) as ApproveWaitingUsersReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ApproveWaitingUsersReq create() => ApproveWaitingUsersReq._();
  ApproveWaitingUsersReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ApproveWaitingUsersReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ApproveWaitingUsersReq>(create);
  static ApproveWaitingUsersReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get userId => $_getSZ(1);
  @$pb.TagNumber(2)
  set userId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => clearField(2);
}

class UpdateWaitingRoomMessageReq extends $pb.GeneratedMessage {
  factory UpdateWaitingRoomMessageReq({
    $core.String? roomId,
    $core.String? msg,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (msg != null) {
      $result.msg = msg;
    }
    return $result;
  }
  UpdateWaitingRoomMessageReq._() : super();
  factory UpdateWaitingRoomMessageReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory UpdateWaitingRoomMessageReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'UpdateWaitingRoomMessageReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'msg')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  UpdateWaitingRoomMessageReq clone() => UpdateWaitingRoomMessageReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  UpdateWaitingRoomMessageReq copyWith(void Function(UpdateWaitingRoomMessageReq) updates) => super.copyWith((message) => updates(message as UpdateWaitingRoomMessageReq)) as UpdateWaitingRoomMessageReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static UpdateWaitingRoomMessageReq create() => UpdateWaitingRoomMessageReq._();
  UpdateWaitingRoomMessageReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static UpdateWaitingRoomMessageReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateWaitingRoomMessageReq>(create);
  static UpdateWaitingRoomMessageReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get msg => $_getSZ(1);
  @$pb.TagNumber(2)
  set msg($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMsg() => $_has(1);
  @$pb.TagNumber(2)
  void clearMsg() => clearField(2);
}

class UpdateUserLockSettingsReq extends $pb.GeneratedMessage {
  factory UpdateUserLockSettingsReq({
    $core.String? roomSid,
    $core.String? roomId,
    $core.String? userId,
    $core.String? service,
    $core.String? direction,
    $core.String? requestedUserId,
  }) {
    final $result = create();
    if (roomSid != null) {
      $result.roomSid = roomSid;
    }
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (service != null) {
      $result.service = service;
    }
    if (direction != null) {
      $result.direction = direction;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    return $result;
  }
  UpdateUserLockSettingsReq._() : super();
  factory UpdateUserLockSettingsReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory UpdateUserLockSettingsReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'UpdateUserLockSettingsReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomSid')
    ..aOS(2, _omitFieldNames ? '' : 'roomId')
    ..aOS(3, _omitFieldNames ? '' : 'userId')
    ..aOS(4, _omitFieldNames ? '' : 'service')
    ..aOS(5, _omitFieldNames ? '' : 'direction')
    ..aOS(6, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  UpdateUserLockSettingsReq clone() => UpdateUserLockSettingsReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  UpdateUserLockSettingsReq copyWith(void Function(UpdateUserLockSettingsReq) updates) => super.copyWith((message) => updates(message as UpdateUserLockSettingsReq)) as UpdateUserLockSettingsReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static UpdateUserLockSettingsReq create() => UpdateUserLockSettingsReq._();
  UpdateUserLockSettingsReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static UpdateUserLockSettingsReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateUserLockSettingsReq>(create);
  static UpdateUserLockSettingsReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomSid => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomSid($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomSid() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomSid() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get roomId => $_getSZ(1);
  @$pb.TagNumber(2)
  set roomId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasRoomId() => $_has(1);
  @$pb.TagNumber(2)
  void clearRoomId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get userId => $_getSZ(2);
  @$pb.TagNumber(3)
  set userId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserId() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get service => $_getSZ(3);
  @$pb.TagNumber(4)
  set service($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasService() => $_has(3);
  @$pb.TagNumber(4)
  void clearService() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get direction => $_getSZ(4);
  @$pb.TagNumber(5)
  set direction($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasDirection() => $_has(4);
  @$pb.TagNumber(5)
  void clearDirection() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get requestedUserId => $_getSZ(5);
  @$pb.TagNumber(6)
  set requestedUserId($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasRequestedUserId() => $_has(5);
  @$pb.TagNumber(6)
  void clearRequestedUserId() => clearField(6);
}

/// Alter Role Request
class AlterRoleReq extends $pb.GeneratedMessage {
  factory AlterRoleReq({
    $core.String? roomId,
    $core.String? userId,
    $core.String? role,
    $core.String? requestedUserRole,
    $core.String? requestedUserId,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (userId != null) {
      $result.userId = userId;
    }
    if (role != null) {
      $result.role = role;
    }
    if (requestedUserRole != null) {
      $result.requestedUserRole = requestedUserRole;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    return $result;
  }
  AlterRoleReq._() : super();
  factory AlterRoleReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory AlterRoleReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'AlterRoleReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'role')
    ..aOS(4, _omitFieldNames ? '' : 'RequestedUserRole', protoName: 'Requested_user_role')
    ..aOS(5, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  AlterRoleReq clone() => AlterRoleReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  AlterRoleReq copyWith(void Function(AlterRoleReq) updates) => super.copyWith((message) => updates(message as AlterRoleReq)) as AlterRoleReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AlterRoleReq create() => AlterRoleReq._();
  AlterRoleReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static AlterRoleReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AlterRoleReq>(create);
  static AlterRoleReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get userId => $_getSZ(1);
  @$pb.TagNumber(2)
  set userId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get role => $_getSZ(2);
  @$pb.TagNumber(3)
  set role($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasRole() => $_has(2);
  @$pb.TagNumber(3)
  void clearRole() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get requestedUserRole => $_getSZ(3);
  @$pb.TagNumber(4)
  set requestedUserRole($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasRequestedUserRole() => $_has(3);
  @$pb.TagNumber(4)
  void clearRequestedUserRole() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get requestedUserId => $_getSZ(4);
  @$pb.TagNumber(5)
  set requestedUserId($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasRequestedUserId() => $_has(4);
  @$pb.TagNumber(5)
  void clearRequestedUserId() => clearField(5);
}

class RenameReq extends $pb.GeneratedMessage {
  factory RenameReq({
    $core.String? roomId,
    $core.String? name,
    $core.String? requestedUserId,
  }) {
    final $result = create();
    if (roomId != null) {
      $result.roomId = roomId;
    }
    if (name != null) {
      $result.name = name;
    }
    if (requestedUserId != null) {
      $result.requestedUserId = requestedUserId;
    }
    return $result;
  }
  RenameReq._() : super();
  factory RenameReq.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory RenameReq.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'RenameReq', package: const $pb.PackageName(_omitMessageNames ? '' : 'vconnct'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'roomId')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'RequestedUserId', protoName: 'Requested_user_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  RenameReq clone() => RenameReq()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  RenameReq copyWith(void Function(RenameReq) updates) => super.copyWith((message) => updates(message as RenameReq)) as RenameReq;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RenameReq create() => RenameReq._();
  RenameReq createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static RenameReq getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RenameReq>(create);
  static RenameReq? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get roomId => $_getSZ(0);
  @$pb.TagNumber(1)
  set roomId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasRoomId() => $_has(0);
  @$pb.TagNumber(1)
  void clearRoomId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get requestedUserId => $_getSZ(2);
  @$pb.TagNumber(3)
  set requestedUserId($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasRequestedUserId() => $_has(2);
  @$pb.TagNumber(3)
  void clearRequestedUserId() => clearField(3);
}


const _omitFieldNames = $core.bool.fromEnvironment('protobuf.omit_field_names');
const _omitMessageNames = $core.bool.fromEnvironment('protobuf.omit_message_names');
