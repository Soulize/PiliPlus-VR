import 'package:PiliPlus/grpc/bilibili/app/playerunite/v1.pb.dart';
import 'package:PiliPlus/grpc/bilibili/playershared.pb.dart'
    show CodeType, QnTrialInfo, VideoVod;
import 'package:PiliPlus/grpc/grpc_req.dart';
import 'package:PiliPlus/grpc/url.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:fixnum/fixnum.dart';

abstract final class VideoGrpc {
  /// 请求官方 PlayViewUnite 接口，携带 fourk=true 与 isNeedTrial=true
  /// 用于获取登录后官方免费高清 / 4K 试看元数据（QnTrialInfo）。
  static Future<LoadingState<PlayViewUniteReply>> playViewUnite({
    int? aid,
    String? bvid,
    required int cid,
    int qn = 120,
    int fnval = 4048,
    bool fourk = true,
    bool isNeedTrial = true,
    bool voiceBalance = false,
    List<VideoDecodeFormatType> preferCodecs = const [],
    String spmid = 'main.ugc-video-detail.0.0',
    String fromSpmid = 'main.recommend.0.0',
    String? fromScene,
  }) {
    final preferredCodec = preferCodecs
        .map(
          (codec) => switch (codec) {
            VideoDecodeFormatType.AVC => CodeType.CODE264,
            VideoDecodeFormatType.HEVC => CodeType.CODE265,
            VideoDecodeFormatType.AV1 => CodeType.CODEAV1,
            VideoDecodeFormatType.DVH1 => null,
          },
        )
        .nonNulls
        .firstOrNull;
    return GrpcReq.request(
      GrpcUrl.playViewUnite,
      PlayViewUniteReq(
        vod: VideoVod(
          aid: aid != null ? Int64(aid) : null,
          cid: Int64(cid),
          qn: Int64(qn),
          fnver: 0,
          fnval: fnval,
          download: 0,
          forceHost: 2, // 使用 HTTPS，和其他正常播放请求一致。
          fourk: fourk,
          preferCodecType: preferredCodec,
          voiceBalance: voiceBalance ? Int64.ONE : Int64.ZERO,
          isNeedTrial: isNeedTrial,
        ),
        bvid: bvid,
        spmid: spmid,
        fromSpmid: fromSpmid,
        fromScene: fromScene,
      ),
      PlayViewUniteReply.fromBuffer,
      includeTransportCode: true,
    );
  }

  /// 便捷方法：仅查询官方登录后 4K / 高画质试看信息。
  static Future<QnTrialInfo?> fetchQnTrialInfo({
    int? aid,
    String? bvid,
    required int cid,
    int qn = 120,
  }) async {
    final res = await playViewUnite(
      aid: aid,
      bvid: bvid,
      cid: cid,
      qn: qn,
      fourk: true,
      isNeedTrial: true,
    );
    if (res case Success(:final response) when response.hasQnTrialInfo()) {
      return response.qnTrialInfo;
    }
    return null;
  }
}
