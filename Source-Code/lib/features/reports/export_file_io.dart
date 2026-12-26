import 'dart:io';

Future<String> downloadCsvFile(String csv, String fileName) async {
  final directory = await Directory.systemTemp.create();
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(csv);
  return 'Saved CSV to ${file.path}';
}
