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

The meeting tool owns pre-join, camera/microphone permissions, participants,
and the in-meeting UI. Consumers only provide the fresh `final_link`.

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

This workspace version uses the sibling `vconnct-meeting-tool` through a local
path dependency and is intentionally marked `publish_to: none`.
