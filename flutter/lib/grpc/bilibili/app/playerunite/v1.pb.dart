// Minimal protobuf wire definitions for bilibili.app.playerunite.v1
// Field numbers verified directly against official Android client classes32.dex:
//   PlayViewUniteReq:   1=vod, 2=spmid, 3=from_spmid, 4=extra_content,
//                       5=bvid, 6=ad_extra, 8=from_scene, 9=play_ctrl
//   PlayViewUniteReply: 1=vod_info, 2=play_arc_conf, 3=play_device_conf,
//                       4=event, 6=play_arc, 7=qn_trial_info, 8=history,
//                       9=view_info, 11=video_ctrl

import 'dart:core' as $core;

import 'package:PiliPlus/grpc/bilibili/playershared.pb.dart' as $ps;
import 'package:protobuf/protobuf.dart' as $pb;

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');

class PlayViewUniteReq extends $pb.GeneratedMessage {
  factory PlayViewUniteReq({
    $ps.VideoVod? vod,
    $core.String? spmid,
    $core.String? fromSpmid,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? extraContent,
    $core.String? bvid,
    $core.String? adExtra,
    $core.String? fromScene,
  }) {
    final result = PlayViewUniteReq._();
    if (vod != null) result.vod = vod;
    if (spmid != null) result.spmid = spmid;
    if (fromSpmid != null) result.fromSpmid = fromSpmid;
    if (extraContent != null) result.extraContent.addEntries(extraContent);
    if (bvid != null) result.bvid = bvid;
    if (adExtra != null) result.adExtra = adExtra;
    if (fromScene != null) result.fromScene = fromScene;
    return result;
  }

  PlayViewUniteReq._();

  factory PlayViewUniteReq.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlayViewUniteReq()..mergeFromBuffer(data, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlayViewUniteReq',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'bilibili.app.playerunite.v1'),
      createEmptyInstance: PlayViewUniteReq.$_createMessage)
    ..aOM<$ps.VideoVod>(1, _omitFieldNames ? '' : 'vod',
        subBuilder: $ps.VideoVod.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'spmid')
    ..aOS(3, _omitFieldNames ? '' : 'fromSpmid')
    ..m<$core.String, $core.String>(4, _omitFieldNames ? '' : 'extraContent',
        entryClassName: 'PlayViewUniteReq.ExtraContentEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('bilibili.app.playerunite.v1'))
    ..aOS(5, _omitFieldNames ? '' : 'bvid')
    ..aOS(6, _omitFieldNames ? '' : 'adExtra')
    ..aOS(8, _omitFieldNames ? '' : 'fromScene')
    ..hasRequiredFields = false;

  @$core.override
  PlayViewUniteReq clone() => deepCopy();

  @$core.override
  PlayViewUniteReq copyWith(void Function(PlayViewUniteReq) updates) =>
      super.copyWith((message) => updates(message as PlayViewUniteReq))
          as PlayViewUniteReq;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$pb.pragma('dart2js:noInline')
  static PlayViewUniteReq create() => PlayViewUniteReq._();
  static $pb.GeneratedMessage $_createMessage() => PlayViewUniteReq._();
  @$core.override
  PlayViewUniteReq createEmptyInstance() => PlayViewUniteReq._();
  static PlayViewUniteReq getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PlayViewUniteReq>(
          PlayViewUniteReq.$_createMessage);
  static PlayViewUniteReq? _defaultInstance;

  @$pb.TagNumber(1)
  $ps.VideoVod get vod => $_getN(0);
  @$pb.TagNumber(1)
  set vod($ps.VideoVod value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasVod() => $_has(0);
  @$pb.TagNumber(1)
  void clearVod() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get spmid => $_getSZ(1);
  @$pb.TagNumber(2)
  set spmid($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSpmid() => $_has(1);
  @$pb.TagNumber(2)
  void clearSpmid() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get fromSpmid => $_getSZ(2);
  @$pb.TagNumber(3)
  set fromSpmid($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFromSpmid() => $_has(2);
  @$pb.TagNumber(3)
  void clearFromSpmid() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbMap<$core.String, $core.String> get extraContent => $_getMap(3);

  @$pb.TagNumber(5)
  $core.String get bvid => $_getSZ(4);
  @$pb.TagNumber(5)
  set bvid($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBvid() => $_has(4);
  @$pb.TagNumber(5)
  void clearBvid() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get adExtra => $_getSZ(5);
  @$pb.TagNumber(6)
  set adExtra($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAdExtra() => $_has(5);
  @$pb.TagNumber(6)
  void clearAdExtra() => $_clearField(6);

  @$pb.TagNumber(8)
  $core.String get fromScene => $_getSZ(6);
  @$pb.TagNumber(8)
  set fromScene($core.String value) => $_setString(6, value);
  @$pb.TagNumber(8)
  $core.bool hasFromScene() => $_has(6);
  @$pb.TagNumber(8)
  void clearFromScene() => $_clearField(8);
}

class PlayViewUniteReply extends $pb.GeneratedMessage {
  factory PlayViewUniteReply({
    $ps.VodInfo? vodInfo,
    $ps.PlayArcConf? playArcConf,
    $ps.PlayDeviceConf? playDeviceConf,
    $ps.Event? event,
    $ps.PlayArc? playArc,
    $ps.QnTrialInfo? qnTrialInfo,
    $ps.History? history,
    $ps.ViewInfo? viewInfo,
    $ps.VideoCtrl? videoCtrl,
  }) {
    final result = PlayViewUniteReply._();
    if (vodInfo != null) result.vodInfo = vodInfo;
    if (playArcConf != null) result.playArcConf = playArcConf;
    if (playDeviceConf != null) result.playDeviceConf = playDeviceConf;
    if (event != null) result.event = event;
    if (playArc != null) result.playArc = playArc;
    if (qnTrialInfo != null) result.qnTrialInfo = qnTrialInfo;
    if (history != null) result.history = history;
    if (viewInfo != null) result.viewInfo = viewInfo;
    if (videoCtrl != null) result.videoCtrl = videoCtrl;
    return result;
  }

  PlayViewUniteReply._();

  factory PlayViewUniteReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PlayViewUniteReply()..mergeFromBuffer(data, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PlayViewUniteReply',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'bilibili.app.playerunite.v1'),
      createEmptyInstance: PlayViewUniteReply.$_createMessage)
    ..aOM<$ps.VodInfo>(1, _omitFieldNames ? '' : 'vodInfo',
        subBuilder: $ps.VodInfo.$_createMessage)
    ..aOM<$ps.PlayArcConf>(2, _omitFieldNames ? '' : 'playArcConf',
        subBuilder: $ps.PlayArcConf.$_createMessage)
    ..aOM<$ps.PlayDeviceConf>(3, _omitFieldNames ? '' : 'playDeviceConf',
        subBuilder: $ps.PlayDeviceConf.$_createMessage)
    ..aOM<$ps.Event>(4, _omitFieldNames ? '' : 'event',
        subBuilder: $ps.Event.$_createMessage)
    ..aOM<$ps.PlayArc>(6, _omitFieldNames ? '' : 'playArc',
        subBuilder: $ps.PlayArc.$_createMessage)
    ..aOM<$ps.QnTrialInfo>(7, _omitFieldNames ? '' : 'qnTrialInfo',
        subBuilder: $ps.QnTrialInfo.$_createMessage)
    ..aOM<$ps.History>(8, _omitFieldNames ? '' : 'history',
        subBuilder: $ps.History.$_createMessage)
    ..aOM<$ps.ViewInfo>(9, _omitFieldNames ? '' : 'viewInfo',
        subBuilder: $ps.ViewInfo.$_createMessage)
    ..aOM<$ps.VideoCtrl>(11, _omitFieldNames ? '' : 'videoCtrl',
        subBuilder: $ps.VideoCtrl.$_createMessage)
    ..hasRequiredFields = false;

  @$core.override
  PlayViewUniteReply clone() => deepCopy();

  @$core.override
  PlayViewUniteReply copyWith(void Function(PlayViewUniteReply) updates) =>
      super.copyWith((message) => updates(message as PlayViewUniteReply))
          as PlayViewUniteReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$pb.pragma('dart2js:noInline')
  static PlayViewUniteReply create() => PlayViewUniteReply._();
  static $pb.GeneratedMessage $_createMessage() => PlayViewUniteReply._();
  @$core.override
  PlayViewUniteReply createEmptyInstance() => PlayViewUniteReply._();
  static PlayViewUniteReply getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PlayViewUniteReply>(
          PlayViewUniteReply.$_createMessage);
  static PlayViewUniteReply? _defaultInstance;

  @$pb.TagNumber(1)
  $ps.VodInfo get vodInfo => $_getN(0);
  @$pb.TagNumber(1)
  set vodInfo($ps.VodInfo value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasVodInfo() => $_has(0);
  @$pb.TagNumber(1)
  void clearVodInfo() => $_clearField(1);

  @$pb.TagNumber(2)
  $ps.PlayArcConf get playArcConf => $_getN(1);
  @$pb.TagNumber(2)
  set playArcConf($ps.PlayArcConf value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPlayArcConf() => $_has(1);
  @$pb.TagNumber(2)
  void clearPlayArcConf() => $_clearField(2);

  @$pb.TagNumber(3)
  $ps.PlayDeviceConf get playDeviceConf => $_getN(2);
  @$pb.TagNumber(3)
  set playDeviceConf($ps.PlayDeviceConf value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasPlayDeviceConf() => $_has(2);
  @$pb.TagNumber(3)
  void clearPlayDeviceConf() => $_clearField(3);

  @$pb.TagNumber(4)
  $ps.Event get event => $_getN(3);
  @$pb.TagNumber(4)
  set event($ps.Event value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasEvent() => $_has(3);
  @$pb.TagNumber(4)
  void clearEvent() => $_clearField(4);

  @$pb.TagNumber(6)
  $ps.PlayArc get playArc => $_getN(4);
  @$pb.TagNumber(6)
  set playArc($ps.PlayArc value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasPlayArc() => $_has(4);
  @$pb.TagNumber(6)
  void clearPlayArc() => $_clearField(6);

  @$pb.TagNumber(7)
  $ps.QnTrialInfo get qnTrialInfo => $_getN(5);
  @$pb.TagNumber(7)
  set qnTrialInfo($ps.QnTrialInfo value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasQnTrialInfo() => $_has(5);
  @$pb.TagNumber(7)
  void clearQnTrialInfo() => $_clearField(7);

  @$pb.TagNumber(8)
  $ps.History get history => $_getN(6);
  @$pb.TagNumber(8)
  set history($ps.History value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasHistory() => $_has(6);
  @$pb.TagNumber(8)
  void clearHistory() => $_clearField(8);

  @$pb.TagNumber(9)
  $ps.ViewInfo get viewInfo => $_getN(7);
  @$pb.TagNumber(9)
  set viewInfo($ps.ViewInfo value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasViewInfo() => $_has(7);
  @$pb.TagNumber(9)
  void clearViewInfo() => $_clearField(9);

  @$pb.TagNumber(11)
  $ps.VideoCtrl get videoCtrl => $_getN(8);
  @$pb.TagNumber(11)
  set videoCtrl($ps.VideoCtrl value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasVideoCtrl() => $_has(8);
  @$pb.TagNumber(11)
  void clearVideoCtrl() => $_clearField(11);
}
