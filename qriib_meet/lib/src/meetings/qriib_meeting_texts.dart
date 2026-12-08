/// Text used by the built-in meeting UI.
class QriibMeetingTexts {
  final String raiseHand, lowerHand, more, close, controlError, unavailable;

  /// Creates meeting labels with their default English values.
  const QriibMeetingTexts({
    this.raiseHand = 'Raise hand',
    this.lowerHand = 'Lower hand',
    this.more = 'More',
    this.close = 'Close',
    this.controlError = 'Unable to update this control. Try again.',
    this.unavailable = 'Not available in this meeting',
    this.chat = 'Chat',
    this.chatEveryone = 'Everyone',
    this.chatDisconnected = 'Chat disconnected. Reconnecting…',
    this.chatMessage = 'Message',
    this.chatSend = 'Send',
    this.chatAttach = 'Attach file',
    this.chatError =
        'Chat request failed. Check your connection and try again.',
    this.audio = 'Audio',
    this.switchCamera = 'Switch camera',
    this.galleryView = 'Gallery view',
    this.speakerView = 'Speaker view',
    this.leave = 'Leave',
    this.mute = 'Mute',
    this.unmute = 'Unmute',
    this.startVideo = 'Start Video',
    this.stopVideo = 'Stop Video',
    this.share = 'Share',
    this.stopShare = 'Stop Share',
    this.record = 'Record',
    this.recordingUnavailable = 'Recording is not available in this meeting',
    this.recordingStopped = 'Recording stopped.',
    this.stopRecording = 'Stop Recording',
    this.recordingInProgress = 'Recording...',
    this.participants = 'Participants',
    this.flip = 'Flip',
    this.audioOutput = 'Audio output',
    this.speaker = 'Speaker',
    this.microphone = 'Microphone',
    this.sharingScreen = 'Sharing screen',
    this.leaveMeetingTitle = 'Leave meeting?',
    this.leaveMeetingMessage = 'You can rejoin later using the same link.',
    this.confirmLeave = 'Leave Meeting',
    this.cancel = 'Cancel',
    this.you = 'You',
    this.recordingError =
        'Unable to confirm the recording request. Check its status before retrying.',
    this.recordingUnknown = 'Recording status unknown',
    this.recordingAwaitingConfirmation = 'Awaiting recording confirmation',
    this.recordingOutcomeUnconfirmed = 'Recording request outcome unconfirmed',
  });

  /// Applies a translation to every built-in label; custom strings are preserved by the translator.
  QriibMeetingTexts translated(String Function(String) translate) =>
      QriibMeetingTexts(
        raiseHand: translate(raiseHand),
        lowerHand: translate(lowerHand),
        more: translate(more),
        close: translate(close),
        controlError: translate(controlError),
        unavailable: translate(unavailable),
        chat: translate(chat),
        chatEveryone: translate(chatEveryone),
        chatDisconnected: translate(chatDisconnected),
        chatMessage: translate(chatMessage),
        chatSend: translate(chatSend),
        chatAttach: translate(chatAttach),
        chatError: translate(chatError),
        audio: translate(audio),
        switchCamera: translate(switchCamera),
        galleryView: translate(galleryView),
        speakerView: translate(speakerView),
        leave: translate(leave),
        mute: translate(mute),
        unmute: translate(unmute),
        startVideo: translate(startVideo),
        stopVideo: translate(stopVideo),
        share: translate(share),
        stopShare: translate(stopShare),
        record: translate(record),
        recordingUnavailable: translate(recordingUnavailable),
        recordingStopped: translate(recordingStopped),
        stopRecording: translate(stopRecording),
        recordingInProgress: translate(recordingInProgress),
        participants: translate(participants),
        flip: translate(flip),
        audioOutput: translate(audioOutput),
        speaker: translate(speaker),
        microphone: translate(microphone),
        sharingScreen: translate(sharingScreen),
        leaveMeetingTitle: translate(leaveMeetingTitle),
        leaveMeetingMessage: translate(leaveMeetingMessage),
        confirmLeave: translate(confirmLeave),
        cancel: translate(cancel),
        you: translate(you),
        recordingError: translate(recordingError),
        recordingUnknown: translate(recordingUnknown),
        recordingAwaitingConfirmation: translate(recordingAwaitingConfirmation),
        recordingOutcomeUnconfirmed: translate(recordingOutcomeUnconfirmed),
      );

  /// Labels and status messages for the built-in chat.
  final String chat,
      chatEveryone,
      chatDisconnected,
      chatMessage,
      chatSend,
      chatAttach,
      chatError;

  /// Label for audio.
  final String audio;

  /// Label for switchCamera.
  final String switchCamera;

  /// Label for galleryView.
  final String galleryView;

  /// Label for speakerView.
  final String speakerView;

  /// Label for leave.
  final String leave;

  /// Label for mute.
  final String mute;

  /// Label for unmute.
  final String unmute;

  /// Label for startVideo.
  final String startVideo;

  /// Label for stopVideo.
  final String stopVideo;

  /// Label for share.
  final String share;

  /// Label for stopShare.
  final String stopShare;

  /// Label for record.
  final String record;

  /// Tooltip when recording credentials or a recording service are absent.
  final String recordingUnavailable;

  /// Confirms recording stopped; does not imply its file is ready to download.
  final String recordingStopped;

  /// Label for stopRecording.
  final String stopRecording;

  /// Label for recordingInProgress.
  final String recordingInProgress;

  /// Label for participants.
  final String participants;

  /// Label for flip.
  final String flip;

  /// Label for audioOutput.
  final String audioOutput;

  /// Label for speaker.
  final String speaker;

  /// Label for microphone.
  final String microphone;

  /// Label for sharingScreen.
  final String sharingScreen;

  /// Label for leaveMeetingTitle.
  final String leaveMeetingTitle;

  /// Label for leaveMeetingMessage.
  final String leaveMeetingMessage;

  /// Label for confirmLeave.
  final String confirmLeave;

  /// Label for cancel.
  final String cancel;

  /// Label for you.
  final String you;

  /// Label for recordingError.
  final String recordingError;

  /// Recording status is not known.
  final String recordingUnknown;

  /// Recording request is awaiting confirmation.
  final String recordingAwaitingConfirmation;

  /// Recording request outcome has not been confirmed.
  final String recordingOutcomeUnconfirmed;

  /// Formats the participants sheet heading. Override for localization.
  String participantsCount(int count) => '$participants ($count)';

  /// Formats a local participant name. Override for localization.
  String localParticipant(String name) => name == 'You' || name.isEmpty
      ? you
      : name == you
          ? name
          : '$name ($you)';
}
