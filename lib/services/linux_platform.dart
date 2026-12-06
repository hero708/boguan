// 鸿蒙专属构建：Linux 桌面窗口管理（window_manager）与桌面通道接线已剥离。
// 仅保留 isLinuxDesktop 判定（鸿蒙上恒为 false）与 LinuxPlatform 的公共静态表面；
// install() 在鸿蒙上为 no-op。main.dart 据 isLinuxDesktop 守卫天然跳过桌面接线。
import 'dart:async';

import 'package:flutter/foundation.dart';

bool get isLinuxDesktop =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

/// 鸿蒙上为 no-op 桩：保留公共静态 API 表面供 main.dart 编译。
class LinuxPlatform {
  static Future<void> Function()? beforeClose;
  static Future<void>? localDataInitialization;

  static Future<void> install() async {}
}
