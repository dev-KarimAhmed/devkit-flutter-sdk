// Modified by Qriib.
// To parse this JSON data, do
//
//     final agentAttributes = agentAttributesFromJson(jsonString);
//     final transcriptionAttributes = transcriptionAttributesFromJson(jsonString);

import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';

part 'attribute_typings.g.dart';

AgentAttributes agentAttributesFromJson(String str) =>
    AgentAttributes.fromJson(json.decode(str));

String agentAttributesToJson(AgentAttributes data) =>
    json.encode(data.toJson());

TranscriptionAttributes transcriptionAttributesFromJson(String str) =>
    TranscriptionAttributes.fromJson(json.decode(str));

String transcriptionAttributesToJson(TranscriptionAttributes data) =>
    json.encode(data.toJson());

@JsonSerializable()
class AgentAttributes {
  @JsonKey(name: 'lk.agent.inputs')
  List<AgentInput>? qriibKitAgentInputs;

  @JsonKey(name: 'lk.agent.outputs')
  List<AgentOutput>? qriibKitAgentOutputs;

  @JsonKey(name: 'lk.agent.state')
  AgentState? qriibKitAgentState;

  @JsonKey(name: 'lk.publish_on_behalf')
  String? qriibKitPublishOnBehalf;

  AgentAttributes({
    this.qriibKitAgentInputs,
    this.qriibKitAgentOutputs,
    this.qriibKitAgentState,
    this.qriibKitPublishOnBehalf,
  });

  factory AgentAttributes.fromJson(Map<String, dynamic> json) =>
      _$AgentAttributesFromJson(json);
  Map<String, dynamic> toJson() => _$AgentAttributesToJson(this);
}

@JsonEnum()
enum AgentInput {
  @JsonValue('audio')
  audio,
  @JsonValue('text')
  text,
  @JsonValue('video')
  video,
}

@JsonEnum()
enum AgentOutput {
  @JsonValue('audio')
  audio,
  @JsonValue('transcription')
  transcription,
}

@JsonEnum()
enum AgentState {
  @JsonValue('idle')
  idle,
  @JsonValue('initializing')
  initializing,
  @JsonValue('listening')
  listening,
  @JsonValue('speaking')
  speaking,
  @JsonValue('thinking')
  thinking,
}

///Schema for transcription-related attributes
@JsonSerializable()
class TranscriptionAttributes {
  ///The segment id of the transcription
  @JsonKey(name: 'lk.segment_id')
  String? qriibKitSegmentId;

  ///The associated track id of the transcription
  @JsonKey(name: 'lk.transcribed_track_id')
  String? qriibKitTranscribedTrackId;

  ///Whether the transcription is final
  @JsonKey(name: 'lk.transcription_final')
  bool? qriibKitTranscriptionFinal;

  TranscriptionAttributes({
    this.qriibKitSegmentId,
    this.qriibKitTranscribedTrackId,
    this.qriibKitTranscriptionFinal,
  });

  factory TranscriptionAttributes.fromJson(Map<String, dynamic> json) =>
      _$TranscriptionAttributesFromJson(json);
  Map<String, dynamic> toJson() => _$TranscriptionAttributesToJson(this);
}
