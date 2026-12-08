/// The direction an audio device is used for.
enum QriibAudioDeviceKind {
  /// A microphone or other audio capture source.
  input,

  /// A speaker, headset, or other playback destination.
  output
}

/// An enumerated microphone or playback device exposed by a session.
///
/// Availability, identifiers, and labels are platform-dependent. Use current
/// state device lists and capability flags rather than persisting assumptions
/// about the physical audio route.
class QriibAudioDevice {
  /// Describes a platform media device without selecting or validating it.
  const QriibAudioDevice({
    required this.id,
    required this.label,
    required this.kind,
  });

  /// Opaque platform device identifier used for selection.
  ///
  /// Re-enumerate devices rather than assuming IDs persist across sessions,
  /// device reconnections, or permission changes.
  final String id;

  /// Display label reported by the platform, which may be empty or non-unique.
  final String label;

  /// Whether this device captures or plays audio.
  final QriibAudioDeviceKind kind;

  /// Compares identifier, label, and direction, not just the identifier.
  @override
  bool operator ==(Object other) =>
      other is QriibAudioDevice &&
      other.id == id &&
      other.label == label &&
      other.kind == kind;

  /// Hash of the identifier, label, and direction used in equality.
  @override
  int get hashCode => Object.hash(id, label, kind);

  /// Diagnostic description containing the identifier, label, and direction.
  @override
  String toString() => 'QriibAudioDevice{id: $id, label: $label, kind: $kind}';
}
