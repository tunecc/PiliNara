import 'package:PiliPlus/utils/device_utils.dart';
import 'package:PiliPlus/utils/desktop/window_bounds.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:collection/collection.dart';
import 'package:flutter/rendering.dart' show Offset;
import 'package:nativeapi/nativeapi.dart' as nativeapi;
import 'package:screen_retriever/screen_retriever.dart';

const _displayManager = nativeapi.DisplayManager.instance;

/// 光标所在的显示器，取不到时回退主显示器。
nativeapi.Display? _currentDisplay() {
  final cursorPosition = _displayManager.getCursorPosition().toOffset();
  return _displayManager.getAll().firstWhereOrNull(
        (display) => (display.position.toOffset() & display.size.toSize())
            .contains(cursorPosition),
      ) ??
      _displayManager.getPrimary();
}

/// 启动时恢复窗口的位置与尺寸，并判断是否需要改成最大化。
///
/// phosh 等 Wayland 手机/平板的面板占用 layer-shell 独占区，GDK 的
/// workArea 不包含面板高度；历史遗留的全屏状态/全屏尺寸恢复后会压在
/// 状态栏下面。尺寸接近整屏时改由合成器 maximize，按面板排除区排版。
({nativeapi.Rectangle bounds, nativeapi.Size minSize, bool shouldMaximize})
calcWindowBounds() {
  final savedSize = Pref.windowSize;
  final display = _currentDisplay();
  final area = display?.workArea.toRect();
  final windowSize = area == null
      ? savedSize
      : fitWindowSizeToWorkArea(savedSize, area);
  final position = Pref.windowPosition;
  final offset = area == null
      ? Offset.zero
      : calcWindowOffset(
          windowSize: windowSize,
          workArea: area,
          savedPosition: position != null && position.length >= 2
              ? Offset(position[0], position[1])
              : null,
        );
  return (
    bounds: nativeapi.Rectangle(
      x: offset.dx,
      y: offset.dy,
      width: windowSize.width,
      height: windowSize.height,
    ),
    minSize: area == null
        ? DeviceUtils.desktopMinSize
        : fitMinSizeToWorkArea(DeviceUtils.desktopMinSize, area),
    shouldMaximize: shouldMaximizeSavedWindow(
      display?.size.toSize(),
      savedSize,
    ),
  );
}
