# Meeting tools and customization

The default meeting has camera, microphone, chat, hand, recording and leave
controls. Expand the dock and choose **Meeting tools** for participants,
waiting room, permissions, shared video/links, livestream, subtitles and settings.
The server determines which commands a participant may use. A sent command is
not confirmation: participant roles, admission and stream status update from
observed meeting metadata.

## Setup

```dart
final configuration = QriibMeetingConfiguration(
  trustedToolTokenRenewalEndpoint: Uri.parse('wss://your-tool-service/ws'),
  trustedChatServiceEndpoint: Uri.parse('https://your-chat-service'),
  features: QriibMeetingFeatures(
    livestreamEndpoint: Uri.parse('https://your-recorder-service/api/v1'),
    languageCode: 'en', // 'en' or 'ar'
    useIOSBroadcastExtension: false, // enable after configuring the host target
  ),
);
```

Endpoints are trusted application configuration, never derived from unverified
token claims. The existing link parser supplies chat/tool credentials from the
final link. Use the same deployment endpoints as the meeting tool. Missing
optional credentials leave the relevant controls unavailable; they do not
create new credentials or grant additional permissions.

## Participants, waiting room and permissions

The participants panel supports search, rename, mute/mute-all, remove, block,
presenter promotion/demotion, role changes and lowering a participant's hand.
Hosts and moderators can approve/reject waiting participants. Eligible former
hosts can request reclaiming the host role. Hosts can end the meeting for all.

Room and individual locks affect microphone, camera, screen sharing, chat,
message sending, file sharing, private conversations, hand raising, rename,
recording and visibility. The SDK also checks locks for direct session/chat
calls, so a replacement toolbar does not bypass them. Waiting users do not
initially publish camera/microphone and see an admission screen. Incoming audio
is suspended while waiting. A host cannot manage themselves or another host;
moderators cannot manage other moderators or grant the moderator role.

## Shared video and links

Moderators can share an HTTP(S) video/YouTube URL or a web link. Video uses the
tool's play/pause/seek messages; web links open inside the meeting. Participants
can hide/reopen shared content locally. Web navigation rejects non-web schemes
and URLs containing embedded credentials. Playback support still depends on
the resource's codec, availability and the platform player.

## Livestream and captions

Livestream start sends `{meetingId, outputs, layout: 'speaker'}` to
`/live-stream/start`; stop sends `{meetingId, egressIds}` to
`/live-stream/stop`. Both use the latest tool token as bearer authorization and
require HTTP 202. Stream rows follow room `stream_list` metadata. The SDK does
not display output stream keys. The user supplies their RTMP(S) output URL.

Subtitles displays received interim/final captions and language variants. The
history retains the latest 500 finalized entries in memory and is cleared on
session disposal. This UI consumes meeting-service/media transcription events;
it does not provision or start a separate speech-recognition service.

## Chat attachments

The default picker accepts files up to 25 MB. Images have an inline preview,
swipeable gallery and pinch zoom. Attachment actions include opening, copying
the link, native link sharing and saving images to Photos. Downloads use the
attachment URL without a meeting authorization header. Saving asks for the
platform's photo-library permission and reports success only after saving.

Add `NSPhotoLibraryAddUsageDescription` and `NSPhotoLibraryUsageDescription`
to the host's iOS `Info.plist`. Android uses the system picker; do not request
broad storage access simply to attach a file. Apps can override
`chatAttachmentPicker`, replace the complete `chatBuilder`, or use
`QriibChatView` with its message, attachment and composer builders.

## Preferences and language

Settings includes English/Arabic, chat previews, join/leave notifications, and
next-join microphone/camera preferences. UI preferences are stored using
SharedPreferences; tokens, messages, captions and output URLs are not stored.
Explicit `initialSettings` take precedence over saved values. Set
`persistSettings: false` for app-owned storage and use `onSettingsChanged` to
save values in your app. `joinMuted`/`joinCameraOff` configure initial defaults;
a pre-join selection can override them. Car mode disables the camera and shows
an audio-focused stage. Exiting it does not silently restart the camera.

The feature language translates built-in English labels. Custom strings remain
as supplied unless present in `features.labels`. For example:

```dart
const features = QriibMeetingFeatures(
  languageCode: 'ar',
  labels: {'Meeting tools': 'أدوات الجلسة', 'Recording': 'تسجيل الجلسة'},
  persistSettings: false,
  initialSettings: {'language': 'ar', 'joinMuted': true},
);
```

## Replace any part

`QriibMeetingUi` chooses the primary/secondary control order (including
`QriibMeetingControl.tools`). `QriibMeetingTheme` supplies styling, and existing
view/stage/control/chat/participant builders remain available. Feature switches
hide individual panels. `features.enabled: false` opts out of the feature layer.

```dart
final features = QriibMeetingFeatures(
  externalContent: false,
  panelBuilder: (context, panel, controller, defaultChild) {
    return defaultChild; // decorate it or return your own panel
  },
);
```

SDK-created sessions implement `QriibMeetingFeatureServices`. Its `features`
controller exposes observed participants, role checks, command methods,
captions and settings; `systemSession` exposes native hold/resume controls.
Custom session implementations do not have to implement this optional capability.

## Android picture in picture

Set `android:supportsPictureInPicture="true"` on the host meeting Activity.
The SDK enables automatic PiP while the meeting is active and offers a manual
action. It cancels automatic PiP on leave. Set `pictureInPicture: false` if the
host owns this behavior. Device support/policy may disable PiP. iOS PiP is not
implemented by this feature.

## Native call integration and interruption recovery

`onSystemSessionReady` supplies `leave`, `setMuted`, `setHeld`,
`setRecoveryRequired` and `restartAudioCapture`. Connect these callbacks to your
existing CallKit/Telecom owner. `onSystemSessionChanged` reports the associated
presentation state. The SDK does not register a second native phone account.

The default interruption observer suspends microphone, camera, screen sharing
and remote playback on audio interruption or route loss. The UI offers explicit
resume. Resume preserves the latest user mute/camera choices and respects
current room locks; screen sharing must be restarted explicitly. This avoids
unexpected capture after a phone call. Disable `systemInterruptions` when your
host handles this exclusively. Full call-UI behavior requires wiring the host
callbacks and testing on a physical device.

See [screen sharing](screen-sharing.md) for the iOS Broadcast Upload Extension.
Polls UI, Whiteboard and Shared Notepad are not included. Existing poll/tool
events remain available for integrations that already use them.
