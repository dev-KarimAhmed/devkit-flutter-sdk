import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mime_type/mime_type.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'qriib_chat.dart';

/// Default picker with bounded memory usage. Custom pickers remain supported.
Future<QriibChatAttachment?> pickQriibChatAttachment(QriibChatClient client,
    {int maxBytes = 25 * 1024 * 1024}) async {
  final result = await FilePicker.platform.pickFiles(withData: false);
  if (result == null) return null;
  final selected = result.files.single;
  if (selected.size <= 0 || selected.size > maxBytes) {
    throw ArgumentError('Attachment must be between 1 byte and 25 MB');
  }
  final bytes = selected.bytes ??
      (selected.path == null ? null : await File(selected.path!).readAsBytes());
  if (bytes == null || bytes.length > maxBytes) {
    throw ArgumentError('Attachment unavailable');
  }
  return client.uploadAttachment(
      filename: selected.name,
      mimeType: mime(selected.name) ?? 'application/octet-stream',
      bytes: bytes);
}

/// Image preview/gallery and safe file actions; no meeting credentials are sent
/// to attachment URLs. A developer can replace this using attachmentBuilder.
class QriibChatAttachmentView extends StatelessWidget {
  const QriibChatAttachmentView(
      {super.key,
      required this.attachment,
      this.gallery = const [],
      this.label});
  final QriibChatAttachment attachment;
  final List<QriibChatAttachment> gallery;
  final String Function(String)? label;
  String t(String value) => label?.call(value) ?? value;
  bool get _image => attachment.mimeType.startsWith('image/');
  Uri? get _uri {
    final uri = Uri.tryParse(attachment.url);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  Future<void> _action(BuildContext context, String action) async {
    try {
      final uri = _uri;
      if (uri == null) throw StateError('Invalid attachment');
      if (action == 'Copy link') {
        await Clipboard.setData(ClipboardData(text: uri.toString()));
      } else if (action == 'Open') {
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw StateError('Cannot open');
        }
      } else if (action == 'Share') {
        final box = context.findRenderObject() as RenderBox?;
        await Share.share(uri.toString(),
            subject: attachment.name,
            sharePositionOrigin:
                box == null ? null : box.localToGlobal(Offset.zero) & box.size);
      } else if (action == 'Save image') {
        final permission = await PhotoManager.requestPermissionExtend(
            requestOption: const PermissionRequestOption(
                iosAccessLevel: IosAccessLevel.addOnly));
        if (!permission.hasAccess) {
          throw StateError('Photo permission unavailable');
        }
        final dio = Dio();
        final cancel = CancelToken();
        File? temp;
        try {
          final dir = await getTemporaryDirectory();
          temp = File(
              '${dir.path}/qriib-image-${DateTime.now().microsecondsSinceEpoch}');
          await dio.download(uri.toString(), temp.path,
              cancelToken: cancel, options: Options(followRedirects: false),
              onReceiveProgress: (received, total) {
            if (received > 25 * 1024 * 1024 || total > 25 * 1024 * 1024) {
              cancel.cancel();
            }
          });
          await PhotoManager.editor
              .saveImage(await temp.readAsBytes(), filename: attachment.name);
        } finally {
          dio.close(force: true);
          if (temp != null && await temp.exists()) await temp.delete();
        }
      }
      if (context.mounted && ['Save image', 'Copy link'].contains(action)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('Done'))));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('Attachment action unavailable.'))));
      }
    }
  }

  void _gallery(BuildContext context) {
    final images =
        gallery.where((a) => a.mimeType.startsWith('image/')).toList();
    if (!images.contains(attachment)) images.insert(0, attachment);
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (context) => _Gallery(
            images: images,
            initial: images.indexOf(attachment),
            label: label)));
  }

  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_image && _uri != null)
              InkWell(
                  onTap: () => _gallery(context),
                  child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxHeight: 180, maxWidth: 240),
                      child: Image.network(_uri.toString(),
                          cacheWidth: 600,
                          fit: BoxFit.contain,
                          errorBuilder: (_, e, s) =>
                              const Icon(Icons.broken_image)))),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                  child: TextButton(
                      onPressed: _uri == null
                          ? null
                          : () => _image
                              ? _gallery(context)
                              : _action(context, 'Open'),
                      child: Text(attachment.name,
                          overflow: TextOverflow.ellipsis))),
              PopupMenuButton<String>(
                  onSelected: (v) => _action(context, v),
                  itemBuilder: (_) => [
                        for (final action in [
                          'Open',
                          'Copy link',
                          'Share',
                          if (_image) 'Save image'
                        ])
                          PopupMenuItem(value: action, child: Text(t(action)))
                      ])
            ])
          ]);
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images, required this.initial, this.label});
  final List<QriibChatAttachment> images;
  final int initial;
  final String Function(String)? label;
  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          title: Text('${_index + 1} / ${widget.images.length}'),
          actions: [
            PopupMenuButton<String>(
                onSelected: (action) => QriibChatAttachmentView(
                        attachment: widget.images[_index], label: widget.label)
                    ._action(context, action),
                itemBuilder: (_) => [
                      for (final action in ['Share', 'Save image', 'Copy link'])
                        PopupMenuItem(
                            value: action,
                            child: Text(widget.label?.call(action) ?? action))
                    ])
          ]),
      body: PageView.builder(
          controller: _pages,
          itemCount: widget.images.length,
          onPageChanged: (v) => setState(() => _index = v),
          itemBuilder: (context, index) {
            final item =
                QriibChatAttachmentView(attachment: widget.images[index]);
            return item._uri == null
                ? const Icon(Icons.broken_image)
                : InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                        child: Image.network(item._uri.toString(),
                            errorBuilder: (_, e, s) =>
                                const Icon(Icons.broken_image))));
          }));
}
