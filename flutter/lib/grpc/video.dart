import 'package:PiliPlus/grpc/bilibili/app/playerunite/v1.pb.dart';
import 'package:PiliPlus/grpc/bilibili/playershared.pb.dart'
    show QnTrialInfo, VideoVod;
import 'package:PiliPlus/grpc/grpc_req.dart';
import 'package:PiliPlus/grpc/url.dart';
import 'package:PiliPlus/http/loading_state.dart';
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
    String spmid = 'main.ugc-video-detail.0.0',
    String fromSpmid = 'main.recommend.0.0',
  }) {
    return GrpcReq.request(
      GrpcUrl.playViewUnite,
      PlayViewUniteReq(
        vod: VideoVod(
          aid: aid != null ? Int64(aid) : null,
          cid: Int64(cid),
          qn: Int64(qn),
          fnver: 0,
          fnval: fnval,
          fourk: fourk,
          isNeedTrial: isNeedTrial,
        ),
        bvid: bvid,
        spmid: spmid,
        fromSpmid: fromSpmid,
      ),
      PlayViewUniteReply.fromBuffer,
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
