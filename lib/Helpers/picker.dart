import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';

// ignore: avoid_classes_with_only_static_members
class Picker {
  static Future<String> selectFolder({
    required BuildContext context,
    String? message,
  }) async {
    final String? temp =
        await FilePicker.platform.getDirectoryPath(dialogTitle: message);
    Logger.root.info('Selected folder: $temp');
    return (temp == '/' || temp == null) ? '' : temp;
  }

  static Future<String> selectFile({
    required BuildContext context,
    // List<String>? ext,
    String? message,
  }) async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: message,
      withData: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final path = result.files.first.path;
      if (path != null && path.isNotEmpty && path != '/') {
        return path;
      }
    }
    return '';
  }
}
