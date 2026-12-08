// Modified by Qriib.
// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attribute_typings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AgentAttributes _$AgentAttributesFromJson(Map<String, dynamic> json) =>
    AgentAttributes(
      qriibKitAgentInputs: (json['lk.agent.inputs'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$AgentInputEnumMap, e))
          .toList(),
      qriibKitAgentOutputs: (json['lk.agent.outputs'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$AgentOutputEnumMap, e))
          .toList(),
      qriibKitAgentState:
          $enumDecodeNullable(_$AgentStateEnumMap, json['lk.agent.state']),
      qriibKitPublishOnBehalf: json['lk.publish_on_behalf'] as String?,
    );

Map<String, dynamic> _$AgentAttributesToJson(AgentAttributes instance) =>
    <String, dynamic>{
      if (instance.qriibKitAgentInputs
              ?.map((e) => _$AgentInputEnumMap[e]!)
              .toList()
          case final value?)
        'lk.agent.inputs': value,
      if (instance.qriibKitAgentOutputs
              ?.map((e) => _$AgentOutputEnumMap[e]!)
              .toList()
          case final value?)
        'lk.agent.outputs': value,
      if (_$AgentStateEnumMap[instance.qriibKitAgentState] case final value?)
        'lk.agent.state': value,
      if (instance.qriibKitPublishOnBehalf case final value?)
        'lk.publish_on_behalf': value,
    };

const _$AgentInputEnumMap = {
  AgentInput.audio: 'audio',
  AgentInput.text: 'text',
  AgentInput.video: 'video',
};

const _$AgentOutputEnumMap = {
  AgentOutput.audio: 'audio',
  AgentOutput.transcription: 'transcription',
};

const _$AgentStateEnumMap = {
  AgentState.idle: 'idle',
  AgentState.initializing: 'initializing',
  AgentState.listening: 'listening',
  AgentState.speaking: 'speaking',
  AgentState.thinking: 'thinking',
};

TranscriptionAttributes _$TranscriptionAttributesFromJson(
        Map<String, dynamic> json) =>
    TranscriptionAttributes(
      qriibKitSegmentId: json['lk.segment_id'] as String?,
      qriibKitTranscribedTrackId: json['lk.transcribed_track_id'] as String?,
      qriibKitTranscriptionFinal: json['lk.transcription_final'] as bool?,
    );

Map<String, dynamic> _$TranscriptionAttributesToJson(
        TranscriptionAttributes instance) =>
    <String, dynamic>{
      if (instance.qriibKitSegmentId case final value?) 'lk.segment_id': value,
      if (instance.qriibKitTranscribedTrackId case final value?)
        'lk.transcribed_track_id': value,
      if (instance.qriibKitTranscriptionFinal case final value?)
        'lk.transcription_final': value,
    };
