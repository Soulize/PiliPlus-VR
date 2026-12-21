import 'dart:math' show max, min;

import 'package:PiliPlus/grpc/bilibili/app/playerunite/v1.pb.dart'
    show PlayViewUniteReply;
import 'package:PiliPlus/grpc/bilibili/playershared.pb.dart'
    show
        BizType,
        DashVideo,
        DrmTechType,
        PlayErr,
        QnTrialInfo,
        Stream,
        Stream_Content;
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models_new/sponsor_block/segment_item.dart';
import 'package:PiliPlus/utils/extension/iterable_ext.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

enum Trial4kResult {
  available('服务端已下发可播放的 4K 试看流', null),
  ordinary('服务端已下发可播放的普通 4K 流', null),
  notGranted('服务端未明确授予本次 4K 试看', '未获试看'),
  unboundGrant('服务端给出了试看许可，当前回复无法对应到 4K', '许可未对应 4K'),
  limitedTrial('已获 4K 试看，当前普通切档不支持服务端的次数或区间规则', '限次或区间试看'),
  restricted('服务端回复含播放限制', '播放受限'),
  noStream('服务端未提供可用于当前播放器的 4K 流', '无可播放流');

  const Trial4kResult(this.description, this.unavailableReason);

  final String description;
  final String? unavailableReason;
}

class PlayUrlModel {
  PlayUrlModel({
    this.from,
    this.result,
    this.message,
    this.quality,
    this.format,
    this.timeLength,
    this.acceptFormat,
    this.acceptDesc,
    this.acceptQuality,
    this.videoCodecid,
    this.seekParam,
    this.seekType,
    this.dash,
    this.supportFormats,
    this._lastPlayTime = 0,
    this.lastPlayCid,
  });

  String? from;
  String? result;
  String? message;
  int? quality;
  String? format;
  int? timeLength;
  String? acceptFormat;
  List<dynamic>? acceptDesc;
  List<int>? acceptQuality;
  int? videoCodecid;
  String? seekParam;
  String? seekType;
  Dash? dash;
  List<Durl>? durl;
  List<FormatItem>? supportFormats;
  Volume? volume;

  late int _lastPlayTime;
  int get lastPlayTime => _lastPlayTime;
  set lastPlayTime(int? value) {
    if (value != null && value > 0) {
      _lastPlayTime = value;
    } else {
      _lastPlayTime = 0;
    }
  }

  int? lastPlayCid;
  String? curLanguage;
  Language? language;
  List<SegmentItemModel>? clipInfoList;
  TrialInfo? trialInfo;

  static final _quality4k = VideoQuality.super4K.code;
  bool _usesGrpc4k = false;
  bool _advertised4k = false;
  bool _ordinary4kRestricted = false;
  Trial4kResult? _grpc4kResult;
  String? grpc4kStatus;

  bool isTrialQuality(int? qualityCode) {
    if (qualityCode == null) return false;
    if (usesGrpcStream(qualityCode))
      return _grpc4kResult == Trial4kResult.available;
    final info = trialInfo;
    return info != null && info.trialAble && info.qualityCode == qualityCode;
  }

  bool usesGrpcStream(int qualityCode) =>
      _usesGrpc4k && qualityCode == _quality4k;

  static bool _isPlaybackUrl(String url) {
    final parsed = Uri.tryParse(url);
    return parsed != null &&
        (parsed.scheme == 'https' || parsed.scheme == 'http') &&
        parsed.host.isNotEmpty &&
        parsed.userInfo.isEmpty;
  }

  static bool _hasUsable4kTrack(VideoItem video) {
    final codec = video.codecs;
    return !video.requiresDrm &&
        codec != null &&
        VideoDecodeFormatType.values.any(
          (type) => type.codes.any(codec.startsWith),
        ) &&
        video.playUrls.any(_isPlaybackUrl);
  }

  bool get hasPlayable4k =>
      !_ordinary4kRestricted &&
      (dash?.video?.any(
            (video) => video.id == _quality4k && _hasUsable4kTrack(video),
          ) ??
          false);

  bool get advertises4k =>
      _advertised4k ||
      quality == _quality4k ||
      acceptQuality?.contains(_quality4k) == true ||
      trialInfo?.qualityCode == _quality4k ||
      supportFormats?.any((format) => format.quality == _quality4k) == true ||
      dash?.video?.any((video) => video.id == _quality4k) == true;

  bool canSelectQuality(int? code) => code == _quality4k
      ? hasPlayable4k
      : dash?.video?.any((video) => video.id == code) == true;

  String? unavailableQualityReason(int? code) {
    if (code != _quality4k || !advertises4k || hasPlayable4k) return null;
    return _ordinary4kRestricted
        ? '播放受限'
        : _grpc4kResult?.unavailableReason ?? '无可播放流';
  }

  /// 4K 的档位说明独立于播放地址，使未下发播放流的档位也能显示。
  List<FormatItem> get qualityMenuFormats {
    final declared = supportFormats ?? const <FormatItem>[];
    final formats = dash?.video?.isNotEmpty == true
        ? declared
        : declared.where((item) => item.quality == _quality4k).toList();
    if (!advertises4k || formats.any((item) => item.quality == _quality4k)) {
      return formats;
    }
    return [
      ...formats,
      FormatItem(
        quality: _quality4k,
        newDesc: VideoQuality.super4K.desc,
        format: 'dash',
      ),
    ]..sort((a, b) => (b.quality ?? 0).compareTo(a.quality ?? 0));
  }

  void prepare4kQuality() {
    _advertised4k = advertises4k;
    final info = trialInfo;
    final videos = dash?.video;
    final tracks = videos?.where((video) => video.id == _quality4k);
    final hasTrialLimit =
        info?.requiresRestrictedPlayback == true &&
        (info?.qualityCode == _quality4k ||
            (info?.trialAble == true && tracks?.isNotEmpty == true));
    final onlyProtectedTracks =
        tracks?.any((video) => video.requiresDrm) == true &&
        tracks?.any(_hasUsable4kTrack) != true;
    _ordinary4kRestricted =
        !_usesGrpc4k && (hasTrialLimit || onlyProtectedTracks);
    videos?.removeWhere(
      (video) =>
          video.id == _quality4k &&
          (_ordinary4kRestricted || !_hasUsable4kTrack(video)),
    );
    if (hasPlayable4k) _ensure4kFormat(videos!);
  }

  void _ensure4kFormat(Iterable<VideoItem> tracks) {
    final quality = VideoQuality.super4K;
    final formats = supportFormats ??= <FormatItem>[];
    final existing = formats
        .where((item) => item.quality == quality.code)
        .firstOrNull;
    final format = existing ?? FormatItem(quality: quality.code);
    if (existing == null) formats.add(format);
    if (format.newDesc?.trim().isNotEmpty != true)
      format.newDesc = quality.desc;
    format.format ??= 'dash';
    format.codecs = {
      for (final track in tracks)
        if (track.id == quality.code && track.codecs != null) track.codecs!,
    }.toList();
    formats.sort((a, b) => (b.quality ?? 0).compareTo(a.quality ?? 0));
    final qualities = acceptQuality;
    if (qualities != null && !qualities.contains(quality.code)) {
      qualities.add(quality.code);
      qualities.sort((a, b) => b.compareTo(a));
    }
  }

  static Iterable<DashVideo> _dashTracks(Stream stream) =>
      switch (stream.whichContent()) {
        Stream_Content.dashVideo => [stream.dashVideo],
        Stream_Content.multiDashVideo => stream.multiDashVideo.dashVideos,
        _ => const [],
      };

  static Iterable<String> _trackUrls(DashVideo track) =>
      [track.baseUrl, ...track.backupUrl].where(_isPlaybackUrl);

  /// 只报告回包的结构和地址状态，不展示链接、凭据或未知字段内容。
  static String describeGrpc4kTracks(PlayViewUniteReply reply) {
    String addressState(Iterable<String> urls) {
      if (urls.any(_isPlaybackUrl)) return '有 HTTP(S) 地址';
      if (urls.any((url) => url.isNotEmpty)) return '地址格式不支持';
      return '无地址';
    }

    final descriptions = <String>{};
    for (final stream in reply.vodInfo.streamList) {
      final metadata = stream.streamInfo;
      if (metadata.quality != _quality4k) continue;
      final content = switch (stream.whichContent()) {
        Stream_Content.dashVideo =>
          'DASH ${addressState([stream.dashVideo.baseUrl, ...stream.dashVideo.backupUrl])}',
        Stream_Content.multiDashVideo =>
          '多轨 DASH ${addressState([
            for (final track in stream.multiDashVideo.dashVideos) ...[track.baseUrl, ...track.backupUrl],
          ])}',
        Stream_Content.segmentVideo =>
          '分段 ${addressState([
            for (final segment in stream.segmentVideo.segment) ...[segment.url, ...segment.backupUrl],
          ])}',
        Stream_Content.notSet => '无已知载荷',
      };
      descriptions.add(
        [
          content,
          if (metadata.hasNeedVip()) 'VIP 标记 ${metadata.needVip ? '有' : '无'}',
          if (metadata.unknownFields.hasField(4))
            '流错误类型未识别'
          else if (metadata.errCode != PlayErr.NoErr)
            '流错误 ${metadata.errCode.value}',
          if (stream.unknownFields.isNotEmpty) '含未识别流字段',
        ].join('，'),
      );
    }
    return descriptions.isEmpty
        ? '120 无流条目'
        : '120 ${descriptions.join(' / ')}';
  }

  static String describeGrpcTrialInfo(PlayViewUniteReply reply) {
    if (!reply.hasQnTrialInfo()) {
      return reply.unknownFields.hasField(7) ? '试看信息 7 号字段类型未识别' : '试看信息 无';
    }
    final trial = reply.qnTrialInfo;
    final grant = !trial.hasTrialAble()
        ? '未给出许可状态'
        : trial.trialAble
        ? '允许'
        : '未允许';
    return '试看信息 有（$grant${trial.hasTrialQualityType() ? '，类型 ${trial.trialQualityType}' : ''}）';
  }

  /// 120 来自选中档位或流信息。试看类型只描述会话的试看种类。
  Trial4kResult merge4kFromPlayViewUnite(
    PlayViewUniteReply reply, {
    required int aid,
    required int cid,
  }) {
    final arc = reply.playArc;
    final replyAid = arc.aid.toInt();
    final replyCid = arc.cid.toInt();
    if ((replyAid > 0 && replyAid != aid) ||
        (replyCid > 0 && replyCid != cid)) {
      return Trial4kResult.notGranted;
    }

    final vod = reply.vodInfo;
    final qualities = vod.streamList
        .map((stream) => stream.streamInfo.quality)
        .where((code) => code > 0)
        .toSet();
    _advertised4k =
        advertises4k ||
        vod.quality == _quality4k ||
        qualities.contains(_quality4k);

    Trial4kResult finish(Trial4kResult result) {
      _grpc4kResult = result;
      return result;
    }

    if (_ordinary4kRestricted ||
        arc.isPreview ||
        arc.drmTechType != DrmTechType.UNKNOWN_DRM ||
        (arc.videoType != BizType.BIZ_TYPE_UNKNOWN &&
            arc.videoType != BizType.BIZ_TYPE_UGC)) {
      return finish(Trial4kResult.restricted);
    }

    final target = dash?.video;
    if (!reply.hasVodInfo() || target == null) {
      return finish(Trial4kResult.noStream);
    }

    final trial = reply.qnTrialInfo;
    final boundTo4k =
        vod.quality == _quality4k ||
        (vod.quality == 0 &&
            qualities.length == 1 &&
            qualities.contains(_quality4k));
    final info = reply.hasQnTrialInfo()
        ? TrialInfo.fromQnTrialInfo(
            trial,
            qualityCode: boundTo4k ? _quality4k : null,
          )
        : null;
    final has4kTrial = boundTo4k && info?.trialAble == true;
    if (has4kTrial && info!.requiresRestrictedPlayback) {
      return finish(Trial4kResult.limitedTrial);
    }

    final videos = <VideoItem>[];
    final quality = VideoQuality.super4K;
    bool restrictedTrack = false;
    bool needsGrant = false;
    bool grantUnbound = false;
    for (final stream in vod.streamList) {
      if (!stream.hasStreamInfo()) continue;
      final metadata = stream.streamInfo;
      if (metadata.quality != quality.code) continue;
      final limit = metadata.limit;
      if (metadata.errCode != PlayErr.NoErr ||
          limit.title.isNotEmpty ||
          limit.msg.isNotEmpty ||
          limit.uri.isNotEmpty) {
        restrictedTrack = true;
        continue;
      }

      if (metadata.needVip && !has4kTrial) {
        if (info?.trialAble == true) {
          grantUnbound = true;
        } else {
          needsGrant = true;
        }
        continue;
      }
      if (info?.trialAble == true && vod.quality == 0 && !boundTo4k) {
        // 许可存在且响应未选定画质时，不能把有歧义的流当作普通流。
        grantUnbound = true;
        continue;
      }

      for (final track in _dashTracks(stream)) {
        if (track.widevinePssh.isNotEmpty || track.bilidrmUri.isNotEmpty) {
          restrictedTrack = true;
          continue;
        }
        final codec = switch (track.codecid) {
          13 => 'av01',
          12 => 'hev1',
          7 => 'avc1',
          _ => null,
        };
        if (codec == null) continue;
        final urls = _trackUrls(track).toList();
        if (urls.isEmpty) continue;
        videos.add(
          VideoItem(
            id: quality.code,
            quality: quality,
            baseUrl: urls.first,
            backupUrl: urls.skip(1).toList(),
            bandWidth: track.bandwidth,
            codecs: codec,
            width: track.width > 0 ? track.width : null,
            height: track.height > 0 ? track.height : null,
            frameRate: track.frameRate.isNotEmpty ? track.frameRate : null,
            codecid: track.codecid,
          ),
        );
      }
    }

    if (videos.isEmpty) {
      if (restrictedTrack) return finish(Trial4kResult.restricted);
      if (grantUnbound) return finish(Trial4kResult.unboundGrant);
      if (needsGrant) return finish(Trial4kResult.notGranted);
      return finish(Trial4kResult.noStream);
    }

    _ensure4kFormat(videos);
    target
      ..removeWhere((video) => video.id == quality.code)
      ..merge(videos);
    if (has4kTrial) trialInfo = info;
    _usesGrpc4k = true;
    return finish(
      has4kTrial ? Trial4kResult.available : Trial4kResult.ordinary,
    );
  }

  @pragma('vm:notify-debugger-on-exception')
  int get missingVideoQualityBelowHighest {
    int best = -1;
    try {
      final video = dash!.video!;
      final available = video.availableVideoQualities;
      final highest = video.first.id;

      for (final item in supportFormats!) {
        final quality = item.quality;
        if (quality != null &&
            best < quality &&
            quality < highest &&
            !available.contains(quality)) {
          best = quality;
        }
      }
    } catch (_) {}
    return best;
  }

  PlayUrlModel.fromJson(Map<String, dynamic> json) {
    from = json['from'];
    result = json['result'];
    message = json['message'];
    quality = json['quality'];
    format = json['format'];
    timeLength = json['timelength'];
    acceptFormat = json['accept_format'];
    acceptDesc = json['accept_description'];
    acceptQuality = (json['accept_quality'] as List?)
        ?.map<int>((e) => e as int)
        .toList();
    videoCodecid = json['video_codecid'];
    seekParam = json['seek_param'];
    seekType = json['seek_type'];
    supportFormats = (json['support_formats'] as List?)
        ?.map<FormatItem>((e) => FormatItem.fromJson(e))
        .toList();
    dash = json['dash'] != null
        ? Dash.fromJson(json['dash'], supportFormats)
        : null;
    durl = (json['durl'] as List?)?.map<Durl>((e) => Durl.fromJson(e)).toList();
    volume = json['volume'] == null ? null : Volume.fromJson(json['volume']);
    lastPlayTime = json['last_play_time'];
    lastPlayCid = json['last_play_cid'];
    curLanguage = json['cur_language'];
    language = json['language'] == null
        ? null
        : Language.fromJson(json['language']);
    final trialJson =
        json['qn_trial_info'] ??
        json['high_definition_trial_info'] ??
        json['trial_info'];
    if (trialJson is Map<String, dynamic>) {
      trialInfo = TrialInfo.fromJson(trialJson, qualityCode: quality);
    }
    // debug
    // final clipInfoList = [
    //   {
    //     "start": 0,
    //     "end": 150,
    //     "clipType": "CLIP_TYPE_OP",
    //   },
    //   {
    //     "start": timeLength! ~/ 1000 - 150,
    //     "end": timeLength! ~/ 1000,
    //     "clipType": "CLIP_TYPE_ED",
    //   },
    // ];
    try {
      final List? clipInfoList = json['clip_info_list'];
      if (clipInfoList != null && clipInfoList.isNotEmpty) {
        this.clipInfoList = clipInfoList
            .map((e) => SegmentItemModel.fromPgcJson(e, timeLength))
            .toList();
      }
    } catch (_) {
      if (kDebugMode) rethrow;
    }
  }
}

class Language {
  Language({
    this.support,
    this.items,
  });

  bool? support;
  List<LanguageItem>? items;

  Language.fromJson(Map<String, dynamic> json) {
    support = json['support'];
    items =
        (json['items'] as List?)?.map((e) => LanguageItem.fromJson(e)).toList()
          ?..sort(_sort);
  }
}

int _sort(LanguageItem a, LanguageItem b) {
  final aHasZh = a.lang?.contains('zh') ?? false;
  final bHasZh = b.lang?.contains('zh') ?? false;
  if (aHasZh != bHasZh) return aHasZh ? -1 : 1;
  if (a.isAi != b.isAi) return a.isAi ? 1 : -1;
  return 0;
}

class LanguageItem {
  LanguageItem({
    this.lang,
    this.title,
    this.subtitleLang,
  });

  String? lang;
  String? title;
  String? subtitleLang;
  bool isAi = false;

  LanguageItem.fromJson(Map<String, dynamic> json) {
    lang = json['lang'];
    isAi = json['production_type'] == 2;
    title = '${json['title']}${isAi ? '（AI）' : ''}';
    subtitleLang = json['subtitle_lang'];
  }
}

class Dash {
  Dash({
    this.duration,
    this.minBufferTime,
    this.video,
    this.audio,
  });

  int? duration;
  double? minBufferTime;
  List<VideoItem>? video;
  List<AudioItem>? audio;

  Dash.fromJson(Map<String, dynamic> json, List<FormatItem>? supportFormats) {
    duration = json['duration'];
    minBufferTime = json['minBufferTime'];
    video = (json['video'] as List?)
        ?.map<VideoItem>((e) => VideoItem.fromJson(e, supportFormats))
        .toList();
    final audio = [
      if (json['flac']?['audio'] case Map<String, dynamic> flac)
        AudioItem.fromJson(flac),
      if (json['dolby']?['audio'] case List list)
        ...list.map((e) => AudioItem.fromJson(e)),
      if (json['audio'] case List list)
        ...list.map((e) => AudioItem.fromJson(e)),
    ];
    this.audio = audio.isEmpty ? null : audio;
  }
}

class Durl {
  int? order;
  int? length;
  int? size;
  String? ahead;
  String? vhead;
  String? url;
  List<String>? backupUrl;

  Durl({
    this.order,
    this.length,
    this.size,
    this.ahead,
    this.vhead,
    this.url,
    this.backupUrl,
  });

  factory Durl.fromJson(Map<String, dynamic> json) {
    return Durl(
      order: json['order'],
      length: json['length'],
      size: json['size'],
      ahead: json['ahead'],
      vhead: json['vhead'],
      url: json['url'],
      backupUrl: (json['backup_url'] as List?)?.fromCast<String>(),
    );
  }

  Iterable<String> get playUrls sync* {
    if (url?.isNotEmpty == true) yield url!;
    if (backupUrl?.isNotEmpty == true) yield* backupUrl!;
  }
}

abstract class BaseItem {
  late int id;
  String? baseUrl;
  List<String>? backupUrl;
  int? bandWidth;
  String? mimeType;
  String? codecs;
  int? width;
  int? height;
  String? frameRate;
  String? sar;
  int? startWithSap;
  Map? segmentBase;
  int? codecid;

  BaseItem({
    required this.id,
    this.baseUrl,
    this.backupUrl,
    this.bandWidth,
    this.mimeType,
    this.codecs,
    this.width,
    this.height,
    this.frameRate,
    this.sar,
    this.startWithSap,
    this.segmentBase,
    this.codecid,
  });

  BaseItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    baseUrl = json['baseUrl'] ?? json['base_url'];
    backupUrl = ((json['backupUrl'] ?? json['backup_url']) as List?)
        ?.fromCast<String>();
    bandWidth = json['bandWidth'] ?? json['bandwidth'];
    mimeType = json['mime_type'];
    codecs = json['codecs'];
    width = json['width'];
    height = json['height'];
    frameRate = json['frameRate'] ?? json['frame_rate'];
    sar = json['sar'];
    startWithSap = json['startWithSap'] ?? json['start_with_sap'];
    segmentBase = json['segmentBase'] ?? json['segment_base'];
    codecid = json['codecid'];
  }

  Iterable<String> get playUrls sync* {
    if (baseUrl?.isNotEmpty == true) yield baseUrl!;
    if (backupUrl?.isNotEmpty == true) yield* backupUrl!;
  }
}

class VideoItem extends BaseItem {
  late VideoQuality quality;
  final bool requiresDrm;

  VideoItem({
    required super.id,
    super.baseUrl,
    super.backupUrl,
    super.bandWidth,
    super.mimeType,
    super.codecs,
    super.width,
    super.height,
    super.frameRate,
    super.sar,
    super.startWithSap,
    super.segmentBase,
    super.codecid,
    required this.quality,
    this.requiresDrm = false,
  });

  VideoItem.fromJson(Map<String, dynamic> json, List<FormatItem>? formats)
    : requiresDrm = [
        json['widevine_pssh'],
        json['widevinePssh'],
        json['bilidrm_uri'],
        json['bilidrmUri'],
      ].any((value) => value is String && value.isNotEmpty),
      super.fromJson(json) {
    quality = VideoQuality.fromFormat(json['id'], formats);
  }
}

class AudioItem extends BaseItem {
  late String quality;

  AudioItem.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    quality = AudioQuality.fromCode(json['id']).desc;
  }
}

extension BaseItemExt<T extends BaseItem> on List<T> {
  void merge(List<T>? other) {
    if (other == null) return;
    final keys = {for (final item in this) (item.id, item.codecid)};
    for (final item in other) {
      if (keys.add((item.id, item.codecid))) {
        add(item);
      }
    }
    sort((a, b) => b.id.compareTo(a.id));
  }

  Set<int> get availableVideoQualities => map((i) => i.id).toSet();
}

class FormatItem {
  FormatItem({
    this.quality,
    this.format,
    this.newDesc,
    this.displayDesc,
    this.codecs,
  });

  int? quality;
  String? format;
  String? newDesc;
  String? displayDesc;
  List<String>? codecs;

  FormatItem.fromJson(Map<String, dynamic> json) {
    quality = json['quality'];
    format = json['format'];
    newDesc = json['new_description'];
    displayDesc = json['display_desc'];
    codecs = (json['codecs'] as List?)?.fromCast<String>();
  }
}

class Volume {
  Volume({
    required this.measuredI,
    required this.measuredLra,
    required this.measuredTp,
    required this.measuredThreshold,
    required this.targetOffset,
    required this.targetI,
    required this.targetTp,
    // required this.multiSceneArgs,
  });

  final num measuredI;
  final num measuredLra;
  final num measuredTp;
  final num measuredThreshold;
  final num targetOffset;
  final num targetI;
  final num targetTp;

  // final MultiSceneArgs? multiSceneArgs;

  // FFmpeg loudnorm 滤镜的标准有效范围（https://ffmpeg.org/ffmpeg-filters.html#loudnorm）
  static const double minTpValue = -9.0;
  static const double maxTpValue = 0.0;

  factory Volume.fromJson(Map<String, dynamic> json) {
    return Volume(
      measuredI: json["measured_i"] ?? 0,
      measuredLra: json["measured_lra"] ?? 0,
      measuredTp: json["measured_tp"] ?? 0,
      measuredThreshold: json["measured_threshold"] ?? 0,
      targetOffset: json["target_offset"] ?? 0,
      targetI: json["target_i"] ?? 0,
      targetTp: json["target_tp"] ?? 0,
      // multiSceneArgs: json["multi_scene_args"] == null ? null : MultiSceneArgs.fromJson(json["multi_scene_args"]),
    );
  }

  String format(Map<String, num> config) {
    final lra = max(config['lra'] ?? 11, measuredLra);
    num i = config['i'] ?? targetI;
    final tp = min(
      config['tp'] ?? targetTp,
      measuredTp,
    ).clamp(minTpValue, maxTpValue);
    final offset = config['offset'] ?? targetOffset;
    num measuredI = this.measuredI;
    if (measuredI > 0) {
      i -= measuredI;
      measuredI = 0;
    }
    num measuredThreshold = this.measuredThreshold;
    if (measuredThreshold > 0) {
      measuredThreshold = 0;
    }

    return 'LRA=$lra:I=$i:TP=$tp:offset=$offset:linear=true:measured_I=$measuredI:measured_LRA=$measuredLra:measured_TP=$measuredTp:measured_thresh=$measuredThreshold';
  }

  bool get isNotEmpty =>
      measuredI != 0 ||
      measuredLra != 0 ||
      measuredTp != 0 ||
      measuredThreshold != 0;
}

/// 保存服务器的试看信息，未返回的字段保留为空。
class TrialInfo {
  const TrialInfo({
    this.trialAble = false,
    this.remainingTimes,
    this.start,
    this.timeLength,
    this.trialKind,
    this.qualityCode,
    this.startToast,
    this.endToast,
    this.tipBtnText,
    this.tipBtnLink,
  });

  final bool trialAble;
  final int? remainingTimes;
  final int? start;
  final int? timeLength;
  final int? trialKind;
  final int? qualityCode;
  final String? startToast;
  final String? endToast;
  final String? tipBtnText;
  final String? tipBtnLink;

  bool get requiresRestrictedPlayback =>
      remainingTimes != null || (start ?? 0) > 0 || (timeLength ?? 0) > 0;

  factory TrialInfo.fromQnTrialInfo(QnTrialInfo info, {int? qualityCode}) {
    final startText = info.hasStartToast() && info.startToast.text.isNotEmpty
        ? info.startToast.text
        : null;
    final endText = info.hasEndToast() && info.endToast.text.isNotEmpty
        ? info.endToast.text
        : null;
    final btnText =
        info.hasQualityOpenTipBtn() && info.qualityOpenTipBtn.text.isNotEmpty
        ? info.qualityOpenTipBtn.text
        : null;
    final btnLink =
        info.hasQualityOpenTipBtn() && info.qualityOpenTipBtn.link.isNotEmpty
        ? info.qualityOpenTipBtn.link
        : null;
    return TrialInfo(
      trialAble: info.trialAble,
      remainingTimes: info.hasRemainingTimes() ? info.remainingTimes : null,
      start: info.hasStart() ? info.start : null,
      timeLength: info.hasTimeLength() ? info.timeLength : null,
      trialKind: info.hasTrialQualityType() ? info.trialQualityType : null,
      qualityCode: qualityCode,
      startToast: startText,
      endToast: endText,
      tipBtnText: btnText,
      tipBtnLink: btnLink,
    );
  }

  factory TrialInfo.fromJson(Map<String, dynamic> json, {int? qualityCode}) {
    String? readToast(dynamic raw) {
      if (raw is String && raw.isNotEmpty) return raw;
      if (raw is Map<String, dynamic>) {
        final text = raw['text'];
        if (text is String && text.isNotEmpty) return text;
      }
      return null;
    }

    final tipBtn = json['quality_open_tip_btn'];
    return TrialInfo(
      trialAble: json['trial_able'] == true,
      remainingTimes: (json['remaining_times'] as num?)?.toInt(),
      start: (json['start'] as num?)?.toInt(),
      timeLength: (json['time_length'] as num?)?.toInt(),
      trialKind: (json['trial_quality_type'] as num?)?.toInt(),
      qualityCode: qualityCode,
      startToast: readToast(json['start_toast']),
      endToast: readToast(json['end_toast']),
      tipBtnText: tipBtn is Map<String, dynamic>
          ? (tipBtn['text'] as String?)
          : null,
      tipBtnLink: tipBtn is Map<String, dynamic>
          ? (tipBtn['link'] as String?)
          : null,
    );
  }
}
