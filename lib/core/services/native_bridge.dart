import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class NativeBridge {
  static const channel = MethodChannel('paperwise/native');

  static Future<Uint8List> _run(String method, Map<String, Object> args) async {
    final dir = await (await getTemporaryDirectory()).createTemp('pdf');
    try {
      final out = File('${dir.path}/out.pdf');
      await channel.invokeMethod(method, {...args, 'output': out.path});
      return await out.readAsBytes();
    } finally {
      await dir.delete(recursive: true);
    }
  }

  static Future<Uint8List> merge(List<String> inputs) =>
      _run('merge', {'inputs': inputs});

  static Future<Uint8List> extract(String input, List<int> pages) =>
      _run('extract', {'input': input, 'pages': pages});
}
