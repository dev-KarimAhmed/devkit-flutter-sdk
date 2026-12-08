# Qriib Wiisaal screen sharing

This guide and its examples target **Qriib Wiisaal `^1.0.0`**, on supported
**Android and iOS** hosts. The public session can publish the local screen
alongside the camera. Screen sharing is distinct from server-side recording.
The older `qriib_meet` 0.2.1 has a different public API; confirm it against your installed
version; see the [README](../README.md) for installation.

## API and state

Import `package:qriib_wiisaal/qriib_wiisaal.dart`. Obtain the session from a meeting
builder/callback; `join()` itself returns `Future<void>`, not a session.

```dart
Future<bool> startSharing(QriibMeetingSession session) async {
  if (!session.state.value.canShareScreen) return false;
  await session.setScreenShareEnabled(true);
  return session.state.value.screenShareEnabled;
}

Future<void> stopSharing(QriibMeetingSession session) =>
    session.setScreenShareEnabled(false);
```

Catch action errors at your UI boundary and avoid overlapping start/stop calls.
The default Share button performs these operations; hide it with
`QriibMeetingConfiguration(showScreenShareControl: false)`. That flag does not
prevent direct calls or revoke platform/server permissions.

Use `session.state.value.canShareScreen` when building a custom share button.
Observe `session.state` for local `screenShareEnabled`, and each
`QriibMeetingParticipant.isScreenSharing` for participant display state.
`session.videoViewFor(participant)` prefers the share track over their camera
and renders it letterboxed (`contain`). In the default UI a sharer takes the
speaker stage; gallery spotlights the share above the other participants.

`onScreenShareChanged(session, enabled)` runs after a default-button action
completes; it reports the **requested** value, not guaranteed capture success.
On Android, declining the consent prompt returns without error and state stays
false, even though that callback can receive true. Direct session calls and
OS-initiated changes do not invoke this UI callback. Always observe state.

## Android

The engine follows Android's capture ordering:

1. Request `MediaProjection` consent using `Helper.requestCapturePermission`
   while the Activity is in the foreground.
   If declined, return with sharing off.
2. Start `QriibScreenShareService` and wait for it to enter the foreground.
3. Start screen capture using the stored consent, avoiding a second prompt.
4. Stop the service when sharing stops, including observed system-UI stops.

Android 14+ requires the capture consent before the `mediaProjection` service
starts. The plugin manifest declares the service, `FOREGROUND_SERVICE`, and
`FOREGROUND_SERVICE_MEDIA_PROJECTION`; normally no additional host manifest
entry is needed. Verify the merged manifest if your app overrides it. A
foreground-service notification ("Screen sharing is active") appears while capturing.

The service supports continuing capture when the presenter switches apps.
Actual behavior still depends on OS restrictions, resource pressure, and device
battery policies; this is not a guarantee of uninterrupted background media.
Start sharing from the foreground meeting UI, not a background isolate.

## iOS

The meeting enables Share on physical iOS devices when the host opts in, embeds the
configured Broadcast Upload Extension and has access to the configured App Group.
Otherwise the toolbar hides Share and the public session rejects start requests.
Configure the host extension and enable it in the meeting configuration.

```dart
const configuration = QriibMeetingConfiguration(
  features: QriibMeetingFeatures(useIOSBroadcastExtension: true),
);
```

The package includes a transport-compatible extension template in
`ios/BroadcastExtensionTemplate` and an idempotent setup script:

```sh
ruby /path/to/qriib_meet/tool/install_ios_broadcast.rb /path/to/your_app/ios
```

The script requires CocoaPods' `xcodeproj` Ruby gem. It creates/embeds a
`QriibBroadcast` target, sets `RTCAppGroupIdentifier` and
`RTCScreenSharingExtension`, and adds matching host/extension entitlements.
In Xcode, select your signing team and enable the matching App Group on both
App IDs/provisioning profiles. The script cannot provision Apple capabilities.
Keep extension bundle/version values aligned with your host when releasing.

The user must explicitly approve the system broadcast picker. The extension
sends screen video to the meeting through the shared container's `rtc_SSFD`
socket, and responds to the SDK's broadcast stop notification. This template
captures video; it does not promise system/app audio capture. Test on a physical
iPhone: simulator compilation alone does not verify ReplayKit capture or signing.
Do not enable this option in a host that has not embedded/configured the target.

## Encoding

For supported mobile hosts the engine requests 720p at 15 fps with a 1.5 Mbps
maximum bitrate and a `balanced` degradation preference. This lets the encoder
trade resolution for motion under bandwidth pressure; simulcast remains enabled
by the media publish defaults. These are encoding targets, not guaranteed
throughput, resolution, or frame rate.

The balanced preference can help avoid frame-rate starvation when a phone
uplink cannot sustain a high-resolution share. Internal non-mobile defaults
include 1080p at 15 fps and 2.5 Mbps, but do not mean desktop or web meeting support. There
is no public screen-share encoding configuration on `QriibMeetingConfiguration`.

## Troubleshooting

**Android closes or fails when Share is tapped.** Check that you're using the
current screen-share implementation, the merged service declaration is intact,
and consent/service/capture happen in that order. Inspect a sanitized local
log for `QriibScreenShare`, `SecurityException`, or `FATAL`; do not publish full
logs containing meeting credentials or links. For example, inspect locally:

```sh
adb logcat | grep -iE "QriibScreenShare|SecurityException|FATAL"
```

**The prompt was declined, but my callback says sharing is on.** Read
`session.state.value.screenShareEnabled`; the callback reports the requested
value, not the final track state.

**Viewers see a frozen or low-quality frame.** Check presenter/viewer uplinks,
encoder congestion, device load, and battery/background restrictions. Encoding
limits are defaults, not proof that a session can sustain them. On Android,
inspect encoder signals locally with `adb logcat | grep -iE
"quality-limitation|EncoderQueue"`, if available, and check battery optimisation.

**No consent dialog appears.** Start from an active foreground Activity and
check the returned session state/error. A background isolate cannot provide
the required Android UI consent flow.

**iOS shares only the app.** This is the supported behavior of this API.

For host permissions and broader failures, see the [README](../README.md) and
[troubleshooting guide](troubleshooting.md).
