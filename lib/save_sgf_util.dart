import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wqhub/settings/shared_preferences_inherited_widget.dart';

import 'package:file_selector/file_selector.dart';

Future<void> saveFile({
  required BuildContext context,
  required String fileName,
  required List<int> bytes,
  required String mimeType,
}) async {
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    final FileSaveLocation? result = await getSaveLocation(
      suggestedName: fileName,
      initialDirectory: context.settings.getSaveDirectory(),
    );
    if (result != null) {
      final f = File(result.path);
      await f.writeAsBytes(bytes);
      if (context.mounted) {
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Saved to ${result.path}'),
          showCloseIcon: true,
          behavior: SnackBarBehavior.floating,
        ));
      }
      context.settings.saveDirectory = dirname(result.path);
    }
  } else {
    Rect? sharePositionOrigin;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      if (iosInfo.model.toLowerCase().contains('ipad')) {
        final box = context.findRenderObject() as RenderBox?;
        sharePositionOrigin = box!.localToGlobal(Offset.zero) & box.size;
      }
    }
    final params = ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(bytes),
          mimeType: mimeType,
        )
      ],
      fileNameOverrides: [fileName],
      sharePositionOrigin: sharePositionOrigin,
    );
    await SharePlus.instance.share(params);
  }
}
