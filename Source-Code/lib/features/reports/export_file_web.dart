// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

Future<String> downloadCsvFile(String csv, String fileName) async {
  final bytes = html.Blob([csv], 'text/csv;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(bytes);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return 'Downloaded $fileName';
}
