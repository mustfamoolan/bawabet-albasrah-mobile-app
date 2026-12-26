import 'dart:js_interop';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../../core/theme/arsif_tokens.dart';
import '../../core/utils/web_file_opener.dart';

/// In-app crisp PDF.js Viewer Modal (ZERO popups, ZERO auto-download).
/// Renders PDF bytes directly inside an embedded iframe backed by self-hosted `/pdfjs/`.
class InAppPdfViewer {
  static Future<void> show({
    required BuildContext context,
    required String title,
    required String fileName,
    required Uint8List bytes,
    required bool isAr,
    required bool isDark,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InAppPdfSheet(
        title: title,
        fileName: fileName,
        bytes: bytes,
        isAr: isAr,
        isDark: isDark,
      ),
    );
  }
}

class _InAppPdfSheet extends StatefulWidget {
  final String title;
  final String fileName;
  final Uint8List bytes;
  final bool isAr;
  final bool isDark;

  const _InAppPdfSheet({
    required this.title,
    required this.fileName,
    required this.bytes,
    required this.isAr,
    required this.isDark,
  });

  @override
  State<_InAppPdfSheet> createState() => _InAppPdfSheetState();
}

class _InAppPdfSheetState extends State<_InAppPdfSheet> {
  web.HTMLIFrameElement? _iframe;
  bool _sent = false;
  late final JSFunction _msgListener;

  @override
  void initState() {
    super.initState();
    _msgListener = ((web.MessageEvent event) {
      if (_sent) return;
      final data = event.data;
      if (data != null && data.isA<JSObject>()) {
        final obj = data as _ViewerReadyMsg;
        if (obj.type?.toDart == 'PDF_VIEWER_READY') {
          _postPdfToIframe();
        }
      }
    }).toJS;
    web.window.addEventListener('message', _msgListener);
  }

  void _postPdfToIframe() {
    final win = _iframe?.contentWindow;
    if (win == null || _sent) return;
    _sent = true;
    final payload = _RenderPdfMsg(
      type: 'RENDER_PDF'.toJS,
      bytes: widget.bytes.toJS,
      dark: widget.isDark.toJS,
      isAr: widget.isAr.toJS,
    );
    win.postMessage(payload, '*'.toJS);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _msgListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final height = MediaQuery.of(context).size.height * 0.92;

    return Directionality(
      textDirection: widget.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // Clean Header with optional manual download button & Close button
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.floatingSurface,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Icon(Icons.picture_as_pdf_rounded, size: 20, color: c.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: widget.isAr ? 'تحميل PDF' : 'Download PDF',
                    onPressed: () {
                      WebFileOpener.openOrDownload(
                        bytes: widget.bytes,
                        mimeType: 'application/pdf',
                        fileName: widget.fileName,
                        openInTab: false,
                      );
                    },
                    icon: Icon(Icons.download_rounded, size: 20, color: c.ink),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, size: 22, color: c.inkMuted),
                  ),
                ],
              ),
            ),

            // Embedded PDF.js Canvas Iframe (0 popups, 0 auto-downloads)
            Expanded(
              child: HtmlElementView.fromTagName(
                tagName: 'iframe',
                onElementCreated: (Object el) {
                  final iframe = el as web.HTMLIFrameElement;
                  _iframe = iframe;
                  iframe.src = 'pdf_viewer.html';
                  iframe.style.border = 'none';
                  iframe.style.width = '100%';
                  iframe.style.height = '100%';
                  iframe.onload = ((web.Event _) {
                    if (!_sent) {
                      Future<void>.delayed(
                        const Duration(milliseconds: 120),
                        _postPdfToIframe,
                      );
                    }
                  }).toJS;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension type _ViewerReadyMsg(JSObject _) implements JSObject {
  external JSString? get type;
}

extension type _RenderPdfMsg._(JSObject _) implements JSObject {
  external factory _RenderPdfMsg({
    required JSString type,
    required JSUint8Array bytes,
    required JSBoolean dark,
    required JSBoolean isAr,
  });
}
