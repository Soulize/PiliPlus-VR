import 'dart:math' show max, min;

import 'package:PiliPlus/grpc/bilibili/app/playerunite/v1.pb.dart'
    show PlayViewUniteReply;
import 'package:PiliPlus/grpc/bilibili/playershared.pb.dart' show QnTrialInfo;
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/sponsor_block/segment_item.dart';
import 'package:PiliPlus/utils/extension/iterable_ext.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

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

  final Set<int> _trialQualities = {};

  bool isTrialQuality(int? qualityCode) {
    if (qualityCode == null) return false;
    final info = trialInfo;
    return _trialQualities.contains(qualityCode) ||
        (info != null &&
            info.trialAble &&
            info.trialQualityType == qualityCode);
  }

  /// 将有实际播放地址的试看流加入普通 DASH 画质列表，供播放器和 VR 共用。
  int mergeTrialFromPlayViewUnite(PlayViewUniteReply reply) {
    if (!reply.hasVodInfo()) return 0;
    if (reply.hasQnTrialInfo()) {
      trialInfo = TrialInfo.fromQnTrialInfo(reply.qnTrialInfo);
    }

    final targetVideos = dash?.video;
    if (targetVideos == null) {
      return 0;
    }

    final formats = supportFormats ??= <FormatItem>[];
    final qualities = acceptQuality ??= <int>[];
    final originalQualities = targetVideos.availableVideoQualities;
    final addedVideos = <VideoItem>[];

    for (final stream in reply.vodInfo.streamList) {
      if (!stream.hasDashVideo() || !stream.hasStreamInfo()) continue;
      final streamInfo = stream.streamInfo;
      final dashVideo = stream.dashVideo;
      final q = streamInfo.quality;
      if (q <= 0 || dashVideo.baseUrl.isEmpty) continue;
      if (originalQualities.contains(q) && !isTrialQuality(q)) {
        continue;
      }
      if (streamInfo.needVip || streamInfo.vipFree || isTrialQuality(q)) {
        _trialQualities.add(q);
      }

      final codecName = switch (dashVideo.codecid) {
        13 => 'av01',
        12 => 'hev1',
        7 => 'avc1',
        _ => 'avc1',
      };
      final existingFormatIdx = formats.indexWhere((f) => f.quality == q);
      if (existingFormatIdx == -1) {
        formats.add(
          FormatItem(
            quality: q,
            format: streamInfo.format,
            newDesc: streamInfo.newDescription.isNotEmpty
                ? streamInfo.newDescription
                : streamInfo.description,
            displayDesc: streamInfo.displayDesc,
            codecs: [codecName],
          ),
        );
      } else {
        final existingFormat = formats[existingFormatIdx];
        final list = existingFormat.codecs ??= <String>[];
        if (!list.contains(codecName)) {
          list.add(codecName);
        }
      }
      if (!qualities.contains(q)) {
        qualities.add(q);
      }

      addedVideos.add(
        VideoItem(
          id: q,
          baseUrl: dashVideo.baseUrl,
          backupUrl: dashVideo.backupUrl.isEmpty
              ? null
              : dashVideo.backupUrl.toList(),
          bandWidth: dashVideo.bandwidth,
          codecs: codecName,
          width: dashVideo.width > 0 ? dashVideo.width : null,
          height: dashVideo.height > 0 ? dashVideo.height : null,
          frameRate: dashVideo.frameRate.isNotEmpty
              ? dashVideo.frameRate
              : null,
          codecid: dashVideo.codecid > 0 ? dashVideo.codecid : null,
          quality: VideoQuality.fromFormat(q, formats),
        ),
      );
    }

    if (addedVideos.isEmpty) {
      return 0;
    }
    formats.sort((a, b) => (b.quality ?? 0).compareTo(a.quality ?? 0));
    qualities.sort((a, b) => b.compareTo(a));
    final previousCount = targetVideos.length;
    targetVideos.merge(addedVideos);
    return targetVideos.length - previousCount;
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
      trialInfo = TrialInfo.fromJson(trialJson);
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
  });

  VideoItem.fromJson(Map<String, dynamic> json, List<FormatItem>? formats)
    : super.fromJson(json) {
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

/// 对应 B 站官方 QnTrialInfo / HighDefinitionTrialInfo 的免费试看元数据
class TrialInfo {
  const TrialInfo({
    this.trialAble = false,
    this.remainingTimes = 0,
    this.start = 0,
    this.timeLength = 0,
    this.trialQualityType = 0,
    this.startToast,
    this.endToast,
    this.tipBtnText,
    this.tipBtnLink,
  });

  final bool trialAble;
  final int remainingTimes;
  final int start;
  final int timeLength;
  final int trialQualityType;
  final String? startToast;
  final String? endToast;
  final String? tipBtnText;
  final String? tipBtnLink;

  factory TrialInfo.fromQnTrialInfo(QnTrialInfo info) {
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
      remainingTimes: info.remainingTimes,
      start: info.start,
      timeLength: info.timeLength,
      trialQualityType: info.trialQualityType,
      startToast: startText,
      endToast: endText,
      tipBtnText: btnText,
      tipBtnLink: btnLink,
    );
  }

  factory TrialInfo.fromJson(Map<String, dynamic> json) {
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
      remainingTimes: (json['remaining_times'] as num?)?.toInt() ?? 0,
      start: (json['start'] as num?)?.toInt() ?? 0,
      timeLength: (json['time_length'] as num?)?.toInt() ?? 0,
      trialQualityType: (json['trial_quality_type'] as num?)?.toInt() ?? 0,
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
