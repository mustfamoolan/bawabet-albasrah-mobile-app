import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Opens or downloads an authenticated binary file (PDF / DOCX) cleanly on Web PWA.
class WebFileOpener {
  static void openOrDownload({
    required Uint8List bytes,
    required String mimeType,
    required String fileName,
    bool openInTab = false,
  }) {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);

    if (openInTab) {
      final opened = web.window.open(url, '_blank');
      if (opened == null) {
        // Fallback for strict iOS standalone PWA popup blockers
        _triggerAnchor(url, fileName);
      }
    } else {
      _triggerAnchor(url, fileName);
    }

    // Revoke after a safe window so mobile PDF viewer finishes reading the Blob
    Future<void>.delayed(const Duration(minutes: 2), () {
      try {
        web.URL.revokeObjectURL(url);
      } catch (_) {}
    });
  }

  static void _triggerAnchor(String url, String fileName) {
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = url;
    anchor.download = fileName;
    anchor.style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
  }
}
