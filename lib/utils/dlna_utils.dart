import 'package:dlna_dart/dlna.dart';

/// Treat legacy Lebo control URLs as relative paths, not URI schemes.
///
/// dlna_dart >=0.1.4 已能直接把 `_urn:...` 解析为路径，仅在旧版本抛
/// FormatException 时才补 `./` 前缀，避免新版本得到 `/./_urn...`。
void normalizeLegacyDlnaControlUrls(DLNADevice device) {
  for (final service in device.info.serviceList) {
    final path = service['controlURL'];
    if (path is! String || !path.startsWith('_urn:schemas-upnp-org:service:')) {
      continue;
    }
    final serviceType = service['serviceType']?.toString() ?? '';
    final name = RegExp(r'service:([^:]+):').firstMatch(serviceType)?.group(1);
    if (name == null) {
      continue;
    }
    try {
      device.controlURL(name);
    } on FormatException {
      service['controlURL'] = './$path';
    }
  }
}
