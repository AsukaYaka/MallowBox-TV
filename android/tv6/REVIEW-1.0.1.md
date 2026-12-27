# MallowBox TV 1.0.1 正式版审查记录

[正式版与校验文件](https://github.com/AsukaYaka/MallowBox-TV/releases/tag/tv-v1.0.1) · [发布源码 3093f941](https://github.com/AsukaYaka/MallowBox-TV/tree/3093f941) · [相对上个预发布版的修改](https://github.com/AsukaYaka/MallowBox-TV/compare/6bbd59e3...3093f941) · [安装与排错](README.md)

**结论**　1.0.1（构建号 5）通过了源码回归、API 23 ARMv7 全新安装和从 1.0.0 覆盖升级测试。ARM64 已校验包结构、原生库、更新选择与签名，仍需在 64 位系统上运行验证。建议在升级或覆盖恢复前另存备份，尤其是仅存于电视的本地 YAML。

## 审查范围

以 [Bettbox 基线 fcc1df4e](https://github.com/AsukaYaka/MallowBox-TV/commit/fcc1df4e) 到发布提交的 68 个差异文件为起点，按用户操作追踪到 Flutter、Android、Go 和 Rust。发布提交共 3,088 个跟踪文件，其中嵌入的 Mihomo 占 1,182 个，插件目录占 808 个。上游通用逻辑、桌面端和第三方插件按 TV 调用关系抽查，没有逐行审读所有上游文件。所有编译、依赖生成、自动化测试和模拟器运行均在 GitHub Actions 完成。

| 环节 | 核查结果 |
| --- | --- |
| 工程与兼容性 | 对照 [Gradle](../app/build.gradle.kts)、[TV 清单](AndroidManifest.xml)、[回移脚本](prepare_embedding.py) 与 [Flutter 补丁](flutter.patch)。TV 使用独立应用 ID、API 23、Leanback 入口与 ARM 双架构。回移脚本检查 Flutter 引擎版本、Java 源文件和编译依赖的摘要。 |
| 界面与导入 | 检查 TV 模式选择、首页焦点、底部导航、大字体和[扫码页面](../../lib/views/profiles/tv_qr_import_dialog.dart)。网页使用临时地址，JSON 请求上限 8 MiB。网页成功只表示已接收，最终结果以电视配置列表为准。仅在可信局域网使用。 |
| 配置与脚本 | 从 [Profile.update](../../lib/models/profile.dart) 跟到暂存文件、Go 解码、[运行参数校验](../../lib/state/global_params.dart) 和 [Go 配置准备](../../core/hub.go)。检查备份中的订阅 ID 映射、脚本外置、冷启动缓存及 [Rust 脚本引擎](../../plugins/code_forge/rust/src/script/mod.rs) 的时间与内存上限。 |
| VPN 与原生层 | 跟踪 VpnPlugin、BettboxVpnService、[JNI 入口](../core/src/main/cpp/core.cpp)、[Go TUN](../../core/lib_android.go) 的启动、系统授权、物理网络回调和停用。API 23 使用普通网络回调，默认网络回调从 API 24 开始注册。 |
| 安装与发布 | 核对 Android 安装会话、安装失败后恢复服务、ABI 选择、下载缓存和签名清单。TV 工作流使用 `tv-v*` 标签，原有上游工作流只匹配 `v*`。签名与编译分开执行。 |

## 修复与验证

| 优先级 | 原有问题 | 1.0.1 的处理 |
| --- | --- | --- |
| 高 | 覆盖恢复先清空原目录，再逐个复制。剩余空间不足可能留下部分文件。备份内的提供者 JSON 也会被配置筛选逻辑跳过。 | [恢复控制器](../../lib/controller/recovery.dart) 将 YAML 和提供者文件准备在同一文件系统，完成后[切换目录](../../lib/common/archive.dart)。第二次重命名失败会还原旧目录，若进程在两次重命名之间退出，下次启动时恢复缺失的目录。[测试](../../test/common/archive_test.dart)覆盖成功切换、第二步失败与重启恢复。 |
| 高 | 定时刷新、补偿刷新只做基础解析。空响应、部分响应或解压后的空内容可能替换可用订阅。 | [TV 自动刷新](../../lib/controller/profiles.dart)沿用手动校验。[下载层](../../lib/common/request.dart)要求 HTTP 200 和非空完整响应，[Go 导入](../../core/profile/import.go)拒绝空白内容，Android 文件替换失败时保留原件。新增[响应测试](../../test/common/request_encoding_test.dart)和[损坏配置保留原件测试](../../core/profile/import_test.go)。 |
| 中 | 只要第一个镜像给出比本机新的版本，就可能错过其他来源已经发布的更高版本。 | [清单查询](../../lib/common/tv_update.dart)并行检查两个镜像和 GitHub，逐份验签后选择适合当前架构的最高正式构建号。APK 仍按顺序下载并校验。[测试](../../test/common/tv_update_test.dart)包含中间版本、旧清单、错误签名、损坏文件与 ARM64 选择。 |
| 中 | 每次创建 HTTP 客户端都重新导入整份根证书，单张证书的 TLS 异常会使整批补充证书失效。 | [HTTP 客户端](../../lib/common/http.dart)复用当前 Dart 隔离区的信任上下文，单张证书出现 TLS 异常时继续加载。前台和服务冷启动均加载随包证书。 |
| 发布 | 内核显示版本可能取自构建当天的上游最新标签。原签名清单只列两个分包。 | [构建工作流](../../.github/workflows/android6-tv.yml)使用内嵌 Mihomo 的 Git 目录对象标识，记录规则、证书和原生核心的 SHA-256。签名清单覆盖三个 APK，保留旧版读取的 ARMv7 顶层字段。 |

## 构建与独立复核

| 证据 | 结果 |
| --- | --- |
| [Android 构建](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52140601539/job/161228406032) | 强制 TV 模式下 28 项通过，工具箱和标签显示测试 18 项通过。工作流核对三个包的版本、最低 API、入口、ABI、ELF 类型和原生依赖。 |
| [源码回归](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52140605733) | Linux Flutter 通过 672 项，跳过 2 项 macOS 图标测试。Rust 通过 58 项，忽略 2 项。Go Lite 下 `core`、`core/profile`、`core/toolbox`、`core/tun` 通过。Flutter 两组有重复用例，不合计。未单独运行嵌入的 Mihomo 模块测试。 |
| [签名](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52140601539/job/161231451788)与[全新安装](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52140601539/job/161228405705) | 三个包的 v1、v2 签名及证书指纹通过。Android TV 6.0 ARMv7 模拟器安装分包，拒绝空文件后在同一页面导入含示例 Token 的订阅，完成 VPN 授权并检查服务与 TUN 接口。 |
| [从 1.0.0 覆盖安装](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52141809252) | 校验旧版公开 APK，导入 `TV6 Kitchen`，使用 `adb install -r` 安装新版通用包。升级后同名配置及 1 个节点仍在，VPN 隧道正常建立。此项验证了系统覆盖安装，厂商应用内安装确认界面仍需另测。 |
| [正式发布](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52144095971) | 首次创建 Release 返回 HTTP 403。单独推送标签后，[发布流程](../../.github/workflows/tv6-publish.yml)改为检查已有标签解析出的提交与构建提交一致，并通过 `--verify-tag` 发布。复用原构建的签名文件，未重新打包。 |
| [发布后联网检查](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52144225531) | 在 Android TV 6.0 ARMv7 模拟器上用正式版打开“更多 → 检查更新”，界面显示“已是最新版”。该结果证明至少有一份有效的签名清单，未分别测试各镜像的同步速度。 |
| 公开下载复核 | GitHub Latest 指向正式版 `tv-v1.0.1`。公开清单和校验文件与 Actions 产物逐字节相同。重新下载三个 APK，逐一核对大小、SHA-256、[证书指纹](../../SIGNING-POLICY.md)和内置 CA 文件。用每个 APK 的签名证书验证公开清单，均通过。通用包内两组各 10 个原生库分别与对应分包一致。 |

| 文件 | 字节数 | SHA-256 |
| --- | ---: | --- |
| MallowBox-TV-universal.apk | 79,915,861 | `73dc9fc75950dd3b7d5b43a5ea6e3e7ef65b0d4aa7bb48f001d3a872f2ddf306` |
| MallowBox-TV-arm64-v8a.apk | 48,736,317 | `fc40b46bf9bca5039dde4718aee376b6a85f3669c2ba8e8fc42b91c27bf58d0c` |
| MallowBox-TV-armeabi-v7a.apk | 49,199,185 | `134d0e6293914728aa9dfe49152f3b0d8d83fb0e2c6a8282c09df1f64cb01d06` |

## 仍需跟进

以下按对用户数据及可用性的影响排序。前四项来自静态审查，尚未在故障环境中复现。

1. **覆盖恢复仍有跨文件一致性风险。** [目录切换](../../lib/common/archive.dart)完成后，旧目录会被清理，脚本、应用设置和 `config.json` 随后写入。[savePreferences](../../lib/controller.dart) 没有检查 [saveConfig](../../lib/common/preferences.dart) 写盘失败返回的 `false`。若此时存储耗尽或进程被终止，重启可能读到旧设置与新文件。建议为整个恢复过程记录持久化状态，配置写入确认后才移除回滚副本，并分别模拟每一步失败。兼容合并模式仍逐个提交。
2. **刷新与手动编辑、删除可能冲突。** [updateProfile](../../lib/controller/profiles.dart) 在等待下载后将旧快照衍生的配置交给 [setProfile](../../lib/providers/config.dart)。若期间同一配置已删除，列表中找不到该 ID 就会重新添加。建议为同一配置的更新、编辑和删除统一排序，补充慢下载期间删除及改名的测试。脚本或外部提供者在运行时失败时，导入校验也无法保证自动恢复到上次可用配置。
3. **大备份的内存峰值尚未受控。** [decodeBackupArchive](../../lib/common/archive.dart) 将全部文件展开到内存，Rust 脚本引擎和 Go 导入也有各自的内存占用。订阅下载的 64 MiB 限制不适用于整个备份。建议对 32 位电视测量峰值，按条目流式恢复并设置累计展开上限。
4. **VPN 快速启停需要压力测试。** [BettboxVpnService](../app/src/main/kotlin/com/appshub/bettbox/services/BettboxVpnService.kt) 使用 `detachFd()` 交出描述符后，[VpnPlugin](../app/src/main/kotlin/com/appshub/bettbox/plugins/VpnPlugin.kt) 仍可能因运行状态变化而在交给 Go 前返回。建议检查取消启动分支的描述符释放，在连续启停、撤销授权时观察描述符数量和隧道状态。
5. **构建可追溯性仍有限。** [setup.dart](../../setup.dart) 继续通过可变的 `latest` 地址获取规则。摘要可以识别本次输入，未来重建仍需固定资源版本并保留可下载的原始文件。
6. **设备覆盖有限。** 模拟器使用测试订阅和直连规则，无法证明第三方节点可用。建议用 ARM64 电视和低内存 ARMv7 盒子补测厂商安装器、真实遥控器、待机唤醒、断网重连和有线与无线网络切换。
