import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'apple_health_export.dart';

Future<Uint8List?> pickAppleHealthFile() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.zip,.xml'
    ..style.display = 'none';
  final selected = Completer<web.File?>();
  input.onchange = ((web.Event _) {
    selected.complete(input.files?.item(0));
  }).toJS;
  input.oncancel = ((web.Event _) {
    selected.complete(null);
  }).toJS;
  web.document.body!.appendChild(input);
  try {
    input.click();
    final file = await selected.future;
    if (file == null) return null;
    if (file.size > maxAppleHealthFileBytes) {
      throw const FormatException('Choose an export smaller than 100 MB.');
    }
    return (await file.arrayBuffer().toDart).toDart.asUint8List();
  } finally {
    input.remove();
  }
}
