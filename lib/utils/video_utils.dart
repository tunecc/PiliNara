import 'dart:math' show max;

import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/cdn_type.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart'
    show AudioItem, VideoItem, FormatItem;
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/utils/cdn_node_store.dart';
import 'package:PiliPlus/services/thread_ripper/classify.dart'
    show
        isAkamaiHost,
        normalizeUpgcxcodeUri,
        signatureFamilyOf,
        SignatureFamily;
import 'package:PiliPlus/services/thread_ripper/thread_ripper_manager.dart';
import 'package:PiliPlus/utils/extension/iterable_ext.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

abstract final class VideoUtils {
  static CDNService cdnService = Pref.defaultCDNService;
  static String? customCDNUrl = Pref.customCDNUrl;
  static String? liveCdnUrl = Pref.liveCdnUrl;
  static bool disableAudioCDN = Pref.disableAudioCDN;

  static const _proxyTf = 'proxy-tf-all-ws.bilivideo.com';

  static final _mirrorRegex = RegExp(
    r'^https?://(?:upos-\w+-(?!302)\w+|(?:upos|proxy)-tf-[^/]+)\.(?:bilivideo|akamaized)\.(?:com|net)/upgcxcode',
  );

  static final _mCdnTfRegex = RegExp(
    r'^https?://(?:(?:(?:\d{1,3}\.){3}\d{1,3}|[^/]+\.mcdn\.bilivideo\.(?:com|cn|net))(?:\:\d{1,5})?/v\d/resource)',
  );

  static const _mediaHostSuffixes = [
    '.bilivideo.com',
    '.bilivideo.cn',
    '.acgvideo.com',
    '.akamaized.net',
    '.edge.mountaintoys.cn',
  ];

  // host 首段为 API/上报类前缀的域名不参与自定义节点替换
  static final _blockedHostPrefix = RegExp(r'^(?:bvc|data|pbp|api)\w*\.');

  static bool _isReplaceableMediaHost(String host) {
    final lower = host.toLowerCase();
    if (_blockedHostPrefix.hasMatch(lower)) {
      return false;
    }
    return lower.endsWith('.edge.mountaintoys.cn') ||
        lower == 'edge.mountaintoys.cn' ||
        _mediaHostSuffixes.any(lower.endsWith);
  }

  /// 完整 URL 提取 host；纯 host 不得含路径/查询/锚点；空白视为 null
  static String? normalizeCustomCDNHost(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      return null;
    }
    if (uri.hasScheme) {
      return uri.host.isEmpty ? null : uri.host;
    }
    if (trimmed.contains('/') ||
        trimmed.contains('?') ||
        trimmed.contains('#') ||
        trimmed.contains(' ')) {
      return null;
    }
    return trimmed;
  }

  /// 当前生效 CDN 的展示文本：自定义节点优先反查节点表标注地区运营商
  static String effectiveCdnDesc() {
    final host = customCDNUrl;
    if (host == null) {
      return cdnService.desc;
    }
    return CdnNodeStore.labelOf(host) ?? '自定义：$host';
  }

  /// 播放器打开链接失败时的提示文案与展示时长
  static (String message, Duration displayTime) openFailureHint() {
    final customHost = customCDNUrl;
    if (customHost != null) {
      return (
        '视频链接打开失败，重试中\n当前自定义CDN节点：$customHost，持续失败可尝试更换或清除',
        const Duration(milliseconds: 3000),
      );
    }
    if (cdnService != CDNService.baseUrl) {
      return (
        '视频链接打开失败，重试中\n当前CDN：${cdnService.desc}，持续失败可尝试切换',
        const Duration(milliseconds: 3000),
      );
    }
    return ('视频链接打开失败，重试中', const Duration(milliseconds: 500));
  }

  /// 替换 CDN host 时统一规范为 HTTPS 默认端口，清除 MCDN/PCDN 携带的非标端口与 http 协议
  static String _replaceCdnHost(Uri uri, String host) =>
      uri.replace(scheme: 'https', host: host, port: 443).toString();

  /// 仅允许标准 /upgcxcode/ 根路径且 uparams 声明参数完整的链接换到 UPOS；
  /// /v1/resource/upgcxcode/... 等 MCDN 边缘专用路径或缺失签名参数（如 trid）
  /// 换到 UPOS 必触发 403。
  static bool _canReplaceAsUpos(Uri uri) {
    if (!uri.path.startsWith('/upgcxcode/')) {
      return false;
    }
    final uparams = uri.queryParameters['uparams'];
    if (uparams != null && uparams.isNotEmpty) {
      for (final rawKey in uparams.split(',')) {
        final key = rawKey.trim();
        if (key.isEmpty) continue;
        final value = uri.queryParameters[key];
        if (value == null || value.isEmpty) {
          return false;
        }
      }
    }
    return true;
  }

  /// [customHost] 显式指定自定义节点（节点测速用）；未传时按 [applyCustomCDN]
  /// 决定是否采用全局自定义节点。全局自定义生效时完全旁路枚举语义。
  ///
  /// [useThreadRipper] 仅由播放链路传入：Thread Ripper 开启时改写为本地代理
  /// URL（多 CDN 并发下载），失败或关闭时仍返回单节点结果；下载等其他
  /// 调用点不传该参数，行为不变。
  static String getCdnUrl(
    Iterable<String> urls, {
    CDNService? defaultCDNService,
    String? customHost,
    bool applyCustomCDN = true,
    bool isAudio = false,
    bool useThreadRipper = false,
    int? totalSize,
    String? mimeType,
    int? bandWidth,
    int? indexEnd,
  }) {
    final result = pickCdnUrl(
      urls,
      defaultCDNService: defaultCDNService,
      customHost: customHost,
      applyCustomCDN: applyCustomCDN,
      isAudio: isAudio,
      bypassCdnPreference: useThreadRipper && Pref.enableThreadRipper,
    );
    if (!useThreadRipper || !Pref.enableThreadRipper) {
      return result;
    }
    return ThreadRipperManager.I.rewritePlayable(
          candidateUrls: threadRipperCandidates(urls, result),
          listedUrls: urls.toSet(),
          isAudio: isAudio,
          fallback: result,
          totalSize: totalSize,
          contentType: mimeType,
          bandWidth: bandWidth,
          indexEnd: indexEnd,
        ) ??
        result;
  }

  /// Thread Ripper 候选 URL：播放信息给出的全部原始地址（PCDN 包装/直连
  /// 形态原样保留）+ [fallback] + 对每个含 `/upgcxcode/` 路径地址的节点池
  /// 换签。签名只绑定查询参数（`os=mcdn` 签名在官方镜像同样 206），换签前
  /// 剥离 `/v1/resource` 传输包装并清掉源端口（PCDN 边缘的 4483/8082 不适用
  /// 于官方镜像）；Akamai 主机不接受 upos 签名，两侧都不参与换签。
  static List<String> threadRipperCandidates(
    Iterable<String> urls,
    String fallback,
  ) {
    final list = <String>{...urls, fallback}.toList();
    for (final url in list.toList()) {
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !uri.path.contains('/upgcxcode/') ||
          isAkamaiHost(uri.host) ||
          signatureFamilyOf(uri) != SignatureFamily.upos ||
          !_isReplaceableMediaHost(uri.host) ||
          _blockedHostPrefix.hasMatch(uri.host)) {
        continue;
      }
      final stripped = normalizeUpgcxcodeUri(uri);
      if (!_canReplaceAsUpos(stripped)) continue;
      for (final svc in CDNService.values) {
        final host = svc.host;
        if (host == null ||
            host.isEmpty ||
            isAkamaiHost(host) ||
            host == uri.host ||
            _blockedHostPrefix.hasMatch(host)) {
          continue;
        }
        final candidate = Uri(
          scheme: 'https',
          host: host,
          path: stripped.path,
          query: stripped.hasQuery ? stripped.query : null,
        ).toString();
        if (!list.contains(candidate)) {
          list.add(candidate);
        }
      }
    }
    return list;
  }

  @visibleForTesting
  static String pickCdnUrl(
    Iterable<String> urls, {
    CDNService? defaultCDNService,
    String? customHost,
    bool applyCustomCDN = true,
    bool isAudio = false,
    bool bypassCdnPreference = false,
  }) {
    defaultCDNService ??= cdnService;
    if (!bypassCdnPreference) {
      customHost ??= applyCustomCDN ? customCDNUrl : null;
    }
    final skipAudioCdn = isAudio && disableAudioCDN;
    if (skipAudioCdn) {
      customHost = null;
    }

    // PCDN 边缘地址的 /v1/resource 传输包装剥离后用于换签/换 host：
    // 官方镜像没有该前缀路径，带着它换 host 会得到必 404 的地址；
    // 无法换源时仍返回 playinfo 原始地址，保持上游语义。
    final originalUrls = urls.toList();
    final preparedUrls = originalUrls.map((u) {
      final uri = Uri.tryParse(u);
      return uri == null ? u : normalizeUpgcxcodeUri(uri).toString();
    }).toList();

    if (!bypassCdnPreference &&
        customHost == null &&
        defaultCDNService == CDNService.baseUrl) {
      return originalUrls.first;
    }

    if (!bypassCdnPreference &&
        customHost == null &&
        defaultCDNService == CDNService.akamai &&
        !skipAudioCdn) {
      // Akamai URLs have their own signature (e.g. hdnts). Replacing another
      // CDN's host preserves the wrong signature and results in HTTP 403.
      // Keep the API-provided URL intact, including its encoded query string.
      // 线程撕裂者开启时不在这里早退：那条路径本就不换 host，且要保留全节点竞速。
      return originalUrls.firstWhere(
        (url) => Uri.tryParse(url)?.host == CDNService.akamai.host,
        orElse: () => originalUrls.first,
      );
    }

    String? mcdnTf;
    String? mcdnMirror;
    String? mcdnUpgcxcode;

    String last = '';
    for (var i = 0; i < originalUrls.length; i++) {
      final original = originalUrls[i];
      final url = preparedUrls[i];
      last = original;
      if (_mirrorRegex.hasMatch(url)) {
        if (bypassCdnPreference) {
          // 线程撕裂者竞速接管：节点偏好旁路，返回 playinfo 原始镜像地址
          return url;
        }
        final uri = Uri.parse(original);
        if (uri.queryParameters['os'] == 'mcdn') {
          // upos-sz-mirrorcoso1.bilivideo.com os=mcdn
          if (_canReplaceAsUpos(uri)) {
            mcdnMirror ??= original;
          }
          continue;
        } else {
          if (customHost != null) {
            return _replaceCdnHost(uri, customHost);
          }
          if (defaultCDNService == CDNService.backupUrl || skipAudioCdn) {
            return original;
          }
          return _replaceCdnHost(uri, defaultCDNService.host!);
        }
      }

      if (_mCdnTfRegex.hasMatch(url)) {
        mcdnTf ??= original;
        continue;
      }

      // upos-\w*-302.* & bcache & mcdn host with standard /upgcxcode/ path
      // （PCDN 包装 /v1/resource 剥离后按标准路径换源，无法换源则回退原始地址）
      if (url.contains('/upgcxcode/')) {
        final uri = Uri.tryParse(url);
        if (uri != null && _canReplaceAsUpos(uri)) {
          mcdnUpgcxcode ??= url;
        }
        continue;
      }

      // may be deprecated
      if (url.contains('szbdyd.com')) {
        final uri = Uri.parse(original);
        final hostname =
            uri.queryParameters['xy_usource'] ??
            (bypassCdnPreference
                ? null
                : (customHost ?? defaultCDNService.host));
        if (hostname == null) {
          continue;
        }
        return uri
            .replace(scheme: 'https', host: hostname, port: 443)
            .toString();
      }

      if (kDebugMode) {
        debugPrint('unknown cdn type: $url');
      }
    }

    final fallbackUpgcxcode = mcdnMirror ?? mcdnUpgcxcode;
    if (fallbackUpgcxcode != null) {
      // 线程撕裂者竞速接管：返回剥离包装后的兜底地址，原始签名 URL 另作候选
      if (bypassCdnPreference || skipAudioCdn) {
        return fallbackUpgcxcode;
      }
      final uri = Uri.parse(fallbackUpgcxcode);
      if (customHost != null && _isReplaceableMediaHost(uri.host)) {
        return _replaceCdnHost(uri, customHost);
      }
      return _replaceCdnHost(
        uri,
        defaultCDNService.host ?? CDNService.ali.host!,
      );
    }
    return mcdnTf == null
        ? last
        : Uri(
            scheme: 'https',
            host: _proxyTf,
            queryParameters: {'url': mcdnTf},
          ).toString();
  }

  static String getLiveCdnUrl(CodecItem e, {int index = 0}) {
    final urlInfo = e.urlInfo.getOrFirst(index);
    return (liveCdnUrl ?? urlInfo.host) + e.baseUrl + urlInfo.extra;
  }

  static VideoDecodeFormatType selectCodec(
    Iterable<String> codecs,
    List<VideoDecodeFormatType> preferCodecs,
  ) {
    if (preferCodecs.isNotEmpty) {
      int bestIndex = preferCodecs.length;
      for (final e in codecs) {
        for (int i = 0; i < bestIndex; i++) {
          if (preferCodecs[i].codes.any(e.startsWith)) {
            bestIndex = i;
            if (bestIndex == 0) {
              return preferCodecs[0];
            }
            break;
          }
        }
      }
      if (bestIndex < preferCodecs.length) {
        return preferCodecs[bestIndex];
      }
    }
    return VideoDecodeFormatType.fromString(codecs.first);
  }

  static int _selectFromCandidates(
    List<int> candidates,
    int preferredQuality,
    Set<int> blockedQualities,
  ) {
    if (blockedQualities.isNotEmpty) {
      final allowed = candidates
          .where((e) => !blockedQualities.contains(e))
          .toList();
      if (allowed.isNotEmpty) {
        return allowed.findClosestTarget((e) => e <= preferredQuality, max);
      }
    }
    return candidates.findClosestTarget((e) => e <= preferredQuality, max);
  }

  static int _findAvailableVideoQuality(
    List<VideoItem> videoList,
    List<int>? acceptQuality,
    int preferQuality, {
    Set<int> blockedQualities = const {},
  }) {
    final highestVideoQa = videoList.first.id;

    // 无屏蔽时沿用上游语义
    if (blockedQualities.isEmpty) {
      if (preferQuality >= highestVideoQa) {
        return highestVideoQa;
      }
      if (acceptQuality != null && acceptQuality.isNotEmpty) {
        return acceptQuality.findTargetMedia((e) => e, preferQuality);
      }
      return videoList.findTargetMedia((e) => e.id, preferQuality).quality.code;
    }

    final qualitys = acceptQuality;
    if (qualitys == null || qualitys.isEmpty) {
      return highestVideoQa;
    }
    if (preferQuality <= highestVideoQa) {
      return _selectFromCandidates(qualitys, preferQuality, blockedQualities);
    }
    if (blockedQualities.contains(highestVideoQa)) {
      final allowed = qualitys
          .where((e) => !blockedQualities.contains(e) && e <= highestVideoQa)
          .toList();
      if (allowed.isNotEmpty) return allowed.reduce(max);
    }
    return highestVideoQa;
  }

  static (
    int targetQuality,
    FormatItem targetFormat,
    VideoDecodeFormatType targetDecode,
    VideoItem targetVideo,
  )
  findTargetVideo(
    List<VideoItem> videoList,
    int preferQuality,
    List<int>? acceptQuality,
    List<FormatItem> supportFormats,
    List<VideoDecodeFormatType> preferCodecs, {
    Set<int> blockedQualities = const {},
  }) {
    assert(videoList.isNotEmpty);

    var targetQuality = _findAvailableVideoQuality(
      videoList,
      acceptQuality,
      preferQuality,
      blockedQualities: blockedQualities,
    );
    if (!videoList.any((e) => e.id == targetQuality)) {
      // 选定档位在实际流列表里不存在：退回实际存在且未屏蔽的最高档，
      // 否则下面按档位取流会得到空列表
      final available = videoList
          .where((e) => !blockedQualities.contains(e.id))
          .map((e) => e.id)
          .toList();
      if (available.isNotEmpty) {
        targetQuality = available.reduce(max);
      }
    }

    final targetFormat = supportFormats.firstWhere(
      (e) => e.quality == targetQuality,
      orElse: () => supportFormats.first,
    );

    final targetDecode = VideoUtils.selectCodec(
      targetFormat.codecs!,
      preferCodecs,
    );

    final targetQaVideoList = videoList
        .where((e) => e.id == targetQuality)
        .toList();

    final targetVideo = targetQaVideoList.firstWhere(
      (e) => targetDecode.codes.any(e.codecs!.startsWith),
      orElse: () => targetQaVideoList.first,
    );

    return (targetVideo.id, targetFormat, targetDecode, targetVideo);
  }

  static AudioItem findTargetAudio(
    List<AudioItem> audioList,
    int preferQuality,
  ) {
    assert(audioList.isNotEmpty);

    final preferredRank = AudioQuality.fromCode(preferQuality).rank;
    return audioList.findTargetMedia(
      (audio) => AudioQuality.fromCode(audio.id).rank,
      preferredRank,
    );
  }
}
