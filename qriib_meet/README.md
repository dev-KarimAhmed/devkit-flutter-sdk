# qriib_meet

Flutter room and meeting APIs for V.cloud applications.

`QriibMeetClient` keeps room REST calls and the meeting experience together:

```dart
final qriib = QriibMeetClient(vcloudClient);

final room = await qriib.rooms.createQuickVideoRoom(
  projectId: projectId,
  clientRoomId: clientRoomId,
  metadata: const V4RoomMetadata(roomTitle: 'Daily meeting'),
);

await qriib.meetings.join(
  context: context,
  finalLink: room['final_link'] as String,
);
```

Always obtain a fresh `final_link` before joining. Do not store or log it.

## Host permissions

Android requires:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

On iOS, add `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` to
the host application's `Info.plist`.

## Local development

The package uses hosted `vcloud` in `pubspec.yaml`. Until the matching core SDK
version is published, local development can use an uncommitted
`pubspec_overrides.yaml` pointing at a sibling checkout. Never publish that
override or add a `path:` dependency to the package manifest.
