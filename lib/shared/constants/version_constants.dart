import 'package:clipshare/shared/models/app/version.dart';

/// 本机发布版本的最低兼容版本。
///
/// 握手版本低于该值的对端不允许与本机收发消息。
const minVersion = AppVersion('1.5.0', '27');

/// Beta 版本标记；开启时界面与更新检查使用该版本号而非安装包版本。
const betaInfo = BetaInfo(true, '2.0.0', 2026122802);

/// 支持历史 OCR 字段同步的对端最低版本。
///
/// 低于该版本的对端没有该模块与字段，推送只会在对端产生无法解析的载荷。
/// 版本发布后递增为 33。
const ocrSyncMinPeerVersion = AppVersion('2.0.0', '32');

/// 存储同步兼容的通知服务（WebSocket 服务端）最低版本。
///
/// 低于该版本的通知服务不具备存储同步所需接口，连接会直接判定不兼容。
const minCompatibleStorageWsVersion = SemanticVersion(1, 2, 0);
