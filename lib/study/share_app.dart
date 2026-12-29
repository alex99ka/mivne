import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../core/app_info.dart';
import 'content/about.dart';

/// Sends this phone's own installer on. It holds the lessons and nothing of
/// the progress, which lives in the app's data.
Future<void> shareApp() async {
  final apk = await const MethodChannel('app/system').invokeMethod<String>('apkPath');
  final name = 'mivne-${AppInfo.version}.apk';
  // Installed, every app's file is called base.apk.
  final copy = await File(apk!).copy('${(await getTemporaryDirectory()).path}/$name');
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(copy.path, mimeType: 'application/vnd.android.package-archive')],
        text:
            '${AppConfig.name}: אפליקציית לימוד למבחן ב"${About.course}", '
            'לפי הקורס של ${About.lecturer}. '
            'הקובץ הזה לאנדרואיד. פותחים אותו, מאשרים התקנה ממקור לא מוכר, ומתקינים. '
            'ל-Windows ולגרסאות חדשות: https://github.com/${AppConfig.githubRepo}',
      ),
    );
  } finally {
    await copy.delete(); // share_plus keeps its own copy for the receiver
  }
}
