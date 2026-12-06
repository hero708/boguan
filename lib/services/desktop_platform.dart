// 鸿蒙专属构建：桌面（Windows/Linux）的窗口管理、media_kit 播放、SMTC 媒体卡片、
// flutter_tts 与 webview 登录实现已全部剥离。本文件仅保留：
//   1. 平台判定 getter（isMediaDesktop / isWindowsDesktop，在鸿蒙上恒为 false）；
//   2. 平台中立的生命周期辅助函数与 DesktopSystemSession；
//   3. DesktopPlatform 的公共 API 表面（鸿蒙上为 no-op 桩）。
// 既有 27 个引用方据 isWindowsDesktop / isMediaDesktop 守卫天然跳过桌面分支，
// 无需改动；fullscreen / readerBrightness 等 ValueNotifier 保持真实对象，
// 鸿蒙上可观察的副作用（setFullscreen 更新 fullscreen.value）原样保留。
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app_log.dart';
import 'linux_platform.dart';

bool get isMediaDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux);

bool get isWindowsDesktop =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

/// On Windows an inactive window is still visible; it simply lacks input focus.
/// Only hidden/paused/detached windows should defer foreground video playback.
bool playbackAppIsActive(AppLifecycleState? state) =>
    !(isLinuxDesktop && DesktopSystemSession.instance.blocked) &&
    (state == null ||
        state == AppLifecycleState.resumed ||
        (isMediaDesktop && state == AppLifecycleState.inactive));

/// 桌面窗口只是失焦时，是否仍算「在前台」。
///
/// Flutter 3.13 起桌面端有真正的生命周期：窗口失去焦点报 `inactive`，
/// 最小化报 `hidden` / `paused`。**失焦不是退到后台** —— 窗口还在、渲染还在
/// 跑；把它当后台会让听书跟随停止翻页（鼠标点一下别的窗口，页面就不跟了）。
///
/// 与 [playbackAppIsActive] 是同一件事的两处用法：那个管视频前台播放，这个
/// 管阅读页的跟随与高亮。平台范围比它宽一点，三个桌面平台都成立。
bool desktopInactiveStillVisible(AppLifecycleState state) =>
    !(isLinuxDesktop && DesktopSystemSession.instance.blocked) &&
    (state == AppLifecycleState.resumed ||
        ((!kIsWeb &&
                (defaultTargetPlatform == TargetPlatform.windows ||
                    defaultTargetPlatform == TargetPlatform.macOS ||
                    defaultTargetPlatform == TargetPlatform.linux)) &&
            state == AppLifecycleState.inactive));

/// logind hints are observable, but compositor lock reliability is unverified.
class DesktopSystemSession extends ChangeNotifier {
  static final instance = DesktopSystemSession();
  bool locked = false;
  bool suspended = false;
  bool serviceAvailable = false;
  bool get blocked => locked || suspended;
  void accept(dynamic event) {
    if (event is! Map || event['value'] is! bool) return;
    final value = event['value'] as bool;
    switch (event['type']) {
      case 'locked':
        if (locked == value) return;
        locked = value;
      case 'suspend':
        if (suspended == value) return;
        suspended = value;
      case 'service':
        serviceAvailable = value;
        if (!value) AppLog.w('session', 'logind 不可用，无法保证锁屏/挂起通知');
      default:
        return;
    }
    notifyListeners();
  }

  AppLifecycleState get lifecycle => blocked
      ? AppLifecycleState.hidden
      : WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
}

/// 鸿蒙上为 no-op 桩：保留公共 API 表面供既有引用方编译。
/// 所有桌面行为恒不触发（isWindowsDesktop 在鸿蒙上为 false）。
class DesktopPlatform {
  DesktopPlatform._();
  static final instance = DesktopPlatform._();
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final readerBrightness = ValueNotifier<double>(1);
  static final fullscreen = ValueNotifier<bool>(false);
  static final maximized = ValueNotifier<bool>(false);
  Future<void> Function()? beforeClose;

  Stream<dynamic> events(String name) => Stream<dynamic>.empty();

  Future<void> initialize() async {}

  Future<void> disposeMedia() async {}

  Widget videoSurface(int id, {Key? key}) => SizedBox.shrink(key: key);

  Future<void> setFullscreen(bool value) async {
    // 保留平台中立副作用：鸿蒙上 drama_page / comic_reader_page / reader 仍读取
    // fullscreen.value（原版在鸿蒙上 windowManager 调用被 try/catch 吞掉，仅此赋值生效）。
    fullscreen.value = value;
  }

  Future<void> minimizeWindow() async {}

  Future<void> toggleMaximizeWindow() async {}

  Future<void> closeWindow() async {}

  Future<void> startWindowDragging() async {}

  Future<dynamic> invoke(
    String channel,
    String method,
    dynamic arguments,
  ) async => null;

  Future<Map<String, dynamic>?> pickBook() async => null;
}
