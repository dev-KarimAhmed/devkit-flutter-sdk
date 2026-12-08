# V.cloud Flutter Meetings

[Qriib developer documentation](https://developers.qriib.dev/)

`vcloud_flutter_sdk_meetings` is the Flutter meeting-launch companion to the
lightweight [`vcloud`](../vcloud_flutter_sdk) REST SDK. It takes a V.cloud
meeting `finalLink` and opens the meeting UI supplied by `meet_tool` and
LiveKit, including camera, microphone, and participant views.

## Why this is a separate package

The core `vcloud` package remains a lightweight REST client that can be used
from Flutter or pure-Dart environments. Meeting participation needs WebRTC,
chat, polls, whiteboard, livestream, native permissions, and other Flutter
dependencies. Keeping those dependencies here prevents them from applying to
applications that only need V.cloud REST calls.

## Usage

First use `vcloud` to perform the appropriate V.cloud REST operation and
obtain its `finalLink`. Then pass that value to `VCloudMeetings.joinMeeting`:

```dart
import 'package:flutter/material.dart';
import 'package:vcloud_flutter_sdk_meetings/vcloud_flutter_sdk_meetings.dart';

Future<void> openMeeting(BuildContext context, String finalLink) async {
  // `finalLink` was obtained from the relevant V.cloud REST
  // room/meeting-creation operation.

  await VCloudMeetings.joinMeeting(
    context: context,
    finalLink: finalLink,
    roomName: 'Team standup',
    userName: 'Ada Lovelace',
  );
}
```

`finalLink` must contain a `token` query parameter. The package extracts the
outer token and its tool, LiveKit, and chat tokens internally.

`userName` and `userImage` are optional. If an application uses stored-profile
fallbacks, it must resolve those values before calling `joinMeeting`.

By default, returning from pre-join or disconnecting navigates to the named
`/` route. Applications with a different route structure must supply
`onBackFromPreJoin` and `onRoomDisconnected` callbacks.
