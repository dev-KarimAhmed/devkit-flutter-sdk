import 'dart:async';
import 'package:flutter/material.dart';
import '../meetings/qriib_meeting_texts.dart';
import '../meetings/qriib_meeting_configuration.dart';
import 'qriib_chat.dart';

/// Public/private chat for an existing client. The caller owns the client.
typedef ChatPanel = QriibChatView;

class QriibChatView extends StatefulWidget {
  const QriibChatView(
      {super.key,
      required this.client,
      required this.localUserId,
      this.texts = const QriibMeetingTexts(),
      this.theme = const QriibMeetingTheme(),
      this.messageBuilder,
      this.attachmentBuilder,
      this.composerBuilder,
      this.canSend = true,
      this.canShareFiles = true,
      this.canPrivateChat = true,
      this.onSelectAttachment});
  final bool canSend, canShareFiles, canPrivateChat;
  final QriibChatClient client;
  final String localUserId;
  final QriibMeetingTexts texts;
  final QriibMeetingTheme theme;
  final Widget Function(
          BuildContext, QriibChatMessage, bool isMine, Widget defaultBubble)?
      messageBuilder;
  final Widget Function(BuildContext, QriibChatAttachment)? attachmentBuilder;
  final Widget Function(BuildContext, String targetId, TextEditingController,
      VoidCallback onSend, Widget defaultComposer)? composerBuilder;

  /// Pick and upload using client.uploadAttachment; return null on cancellation.
  final Future<QriibChatAttachment?> Function(QriibChatClient)?
      onSelectAttachment;
  @override
  State<QriibChatView> createState() => _QriibChatViewState();
}

class _QriibChatViewState extends State<QriibChatView> {
  final _input = TextEditingController();
  final _attachments = <QriibChatAttachment>[];
  StreamSubscription? _events;
  String _target = 'all';
  bool _uploading = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    _events = widget.client.events.listen((event) {
      if (mounted &&
          const ['error', 'connect_error', 'invalid-payload']
              .contains(event.name)) {
        setState(() => _error = widget.texts.chatError);
      }
    });
  }

  @override
  void didUpdateWidget(covariant QriibChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client) {
      _events?.cancel();
      _input.clear();
      _attachments.clear();
      _target = 'all';
      _subscribe();
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    try {
      widget.client.sendMessage(
          content: _input.text, targetId: _target, attachments: _attachments);
      setState(() {
        _input.clear();
        _attachments.clear();
        _error = null;
      });
    } catch (_) {
      setState(() => _error = widget.texts.chatError);
    }
  }

  Future<void> _attach() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    final client = widget.client;
    try {
      final attachment = await widget.onSelectAttachment!(client);
      if (mounted && client == widget.client && attachment != null) {
        setState(() => _attachments.add(attachment));
      }
    } catch (_) {
      if (mounted) setState(() => _error = widget.texts.chatError);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.texts.chat,
      child: _content(context));
  Widget _content(BuildContext context) => Theme(
      data: widget.theme.materialTheme,
      child: Builder(
          builder: (context) => ValueListenableBuilder<QriibChatState>(
              valueListenable: widget.client.state,
              builder: (context, state, _) {
                final theme = widget.theme;
                final recipients = <String, String>{
                  'all': widget.texts.chatEveryone
                };
                for (final p in state.participants) {
                  if (widget.canPrivateChat && p.userId != widget.localUserId) {
                    recipients[p.userId] = p.userName;
                  }
                }
                if (!widget.canPrivateChat) _target = 'all';
                if (!recipients.containsKey(_target)) {
                  recipients[_target] = _target;
                }
                final messages = state.messages
                    .where((m) => _target == 'all'
                        ? m.targetId == 'all'
                        : (m.userId == _target &&
                                m.targetId == widget.localUserId) ||
                            (m.userId == widget.localUserId &&
                                m.targetId == _target))
                    .toList();
                final composer = Padding(
                    padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (widget.onSelectAttachment != null &&
                              widget.canShareFiles) ...[
                            IconButton.filled(
                                tooltip: widget.texts.chatAttach,
                                style: IconButton.styleFrom(
                                    backgroundColor: theme.inputColor,
                                    foregroundColor: theme.foregroundColor),
                                onPressed: widget.canSend &&
                                        state.connected &&
                                        !_uploading
                                    ? _attach
                                    : null,
                                icon: Icon(theme.attachmentIcon)),
                            const SizedBox(width: 6)
                          ],
                          Expanded(
                              child: TextField(
                                  key: const Key('qriib-chat-input'),
                                  controller: _input,
                                  enabled: widget.canSend && state.connected,
                                  minLines: 1,
                                  maxLines: 5,
                                  style: TextStyle(
                                      color: theme.foregroundColor,
                                      fontSize: 14),
                                  decoration: InputDecoration(
                                      hintText: widget.texts.chatMessage,
                                      filled: true,
                                      fillColor: theme.inputColor,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 12),
                                      border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(26),
                                          borderSide: BorderSide.none)),
                                  onSubmitted: (_) {
                                    if (widget.canSend &&
                                        state.connected &&
                                        !_uploading) {
                                      _send();
                                    }
                                  })),
                          const SizedBox(width: 6),
                          ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _input,
                              builder: (context, value, _) => IconButton.filled(
                                  key: const Key('qriib-chat-send'),
                                  tooltip: widget.texts.chatSend,
                                  style: IconButton.styleFrom(
                                      backgroundColor: theme.primaryColor,
                                      foregroundColor: theme.foregroundColor,
                                      disabledBackgroundColor:
                                          theme.inputColor),
                                  onPressed: widget.canSend &&
                                          state.connected &&
                                          !_uploading &&
                                          (value.text.trim().isNotEmpty ||
                                              _attachments.isNotEmpty)
                                      ? _send
                                      : null,
                                  icon: Icon(theme.sendIcon))),
                        ]));
                return ColoredBox(
                    color: theme.backgroundColor,
                    child: Column(children: [
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                  value: _target,
                                  isExpanded: true,
                                  dropdownColor: theme.surfaceColor,
                                  style: TextStyle(
                                      color: theme.foregroundColor,
                                      fontFamily: theme.fontFamily,
                                      fontSize: 14),
                                  items: recipients.entries
                                      .map((e) => DropdownMenuItem(
                                          value: e.key,
                                          child: Text(e.value.isEmpty
                                              ? e.key
                                              : e.value)))
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _target = value);
                                    }
                                  }))),
                      if (!state.connected)
                        Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(widget.texts.chatDisconnected,
                                style: TextStyle(
                                    color: theme.secondaryForegroundColor))),
                      if (_error != null)
                        Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(_error!,
                                style: TextStyle(color: theme.dangerColor))),
                      Expanded(
                          child: ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                final at = messages.length - 1 - index,
                                    message = messages[at];
                                final previous =
                                    at > 0 ? messages[at - 1] : null;
                                final own =
                                    message.userId == widget.localUserId;
                                final grouped = previous != null &&
                                    previous.userId == message.userId &&
                                    message.timestamp - previous.timestamp <
                                        300000;
                                final bubble = Align(
                                    alignment: own
                                        ? AlignmentDirectional.centerEnd
                                        : AlignmentDirectional.centerStart,
                                    child: Container(
                                        margin: EdgeInsets.only(
                                            top: grouped ? 3 : 10),
                                        constraints: BoxConstraints(
                                            maxWidth: MediaQuery.sizeOf(context)
                                                    .width *
                                                .76),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                            color: own
                                                ? theme.outgoingMessageColor
                                                : theme.incomingMessageColor,
                                            borderRadius: BorderRadiusDirectional.only(
                                                topStart: Radius.circular(
                                                    !own && grouped ? 6 : 18),
                                                topEnd: Radius.circular(
                                                    own && grouped ? 6 : 18),
                                                bottomStart:
                                                    const Radius.circular(18),
                                                bottomEnd:
                                                    const Radius.circular(18))),
                                        child:
                                            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                          if (!own && !grouped)
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 3),
                                                child: Text(
                                                    message.userName.isEmpty
                                                        ? message.userId
                                                        : message.userName,
                                                    style: TextStyle(
                                                        color: theme
                                                            .secondaryForegroundColor,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700))),
                                          if (message.content.isNotEmpty)
                                            SelectableText(message.content,
                                                style: TextStyle(
                                                    color:
                                                        theme.foregroundColor,
                                                    fontSize: 14)),
                                          for (final attachment
                                              in message.attachments)
                                            widget.attachmentBuilder?.call(
                                                    context, attachment) ??
                                                Container(
                                                    margin: const EdgeInsets
                                                        .symmetric(vertical: 4),
                                                    padding:
                                                        const EdgeInsets.all(
                                                            10),
                                                    decoration: BoxDecoration(
                                                        color: theme.inputColor,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12)),
                                                    child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                              Icons
                                                                  .insert_drive_file_outlined,
                                                              color: theme
                                                                  .foregroundColor,
                                                              size: 22),
                                                          const SizedBox(
                                                              width: 8),
                                                          Flexible(
                                                              child: SelectableText(
                                                                  '${attachment.name}\n${attachment.url}',
                                                                  style: TextStyle(
                                                                      color: theme
                                                                          .foregroundColor,
                                                                      fontSize:
                                                                          12))),
                                                        ])),
                                          Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 4),
                                              child: Text(
                                                  MaterialLocalizations.of(
                                                          context)
                                                      .formatTimeOfDay(TimeOfDay
                                                          .fromDateTime(DateTime
                                                              .fromMillisecondsSinceEpoch(
                                                                  message
                                                                      .timestamp))),
                                                  style: TextStyle(
                                                      color: theme
                                                          .secondaryForegroundColor,
                                                      fontSize: 10))),
                                        ])));
                                return widget.messageBuilder
                                        ?.call(context, message, own, bubble) ??
                                    bubble;
                              })),
                      for (final attachment in _attachments.toList())
                        InputChip(
                            label: Text(attachment.name),
                            onDeleted: () => setState(
                                () => _attachments.remove(attachment))),
                      if (_uploading)
                        LinearProgressIndicator(color: theme.primaryColor),
                      widget.composerBuilder?.call(
                              context, _target, _input, _send, composer) ??
                          composer,
                    ]));
              })));
}
