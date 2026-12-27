# MallowBox TV 1.0.1-pre.1 审查记录

审查日期为 2026 年 12 月 27 日。目标设备是 Android 6.0 / 6.0.1、API 23、32 位 ARMv7 电视或机顶盒。

## 范围和证据

从上游基线 [fcc1df4e](https://github.com/AsukaYaka/MallowBox-TV/commit/fcc1df4e) 追踪电视分支，接手时为 [8b128ca8](https://github.com/AsukaYaka/MallowBox-TV/commit/8b128ca8)。审查以电视分支改动的 51 个文件为起点。[本次代码变更](https://github.com/AsukaYaka/MallowBox-TV/compare/8b128ca8...ab0baf48)涉及 17 个文件，预发布标签指向 `ab0baf48`。

以电视版相对上游的差异为主，沿调用路径检查 Flutter 层、原生层和核心之间的数据流。仓库有三千多个跟踪文件。对继承的 Mihomo、桌面端、插件和第三方工具按与电视版的关联抽查，未逐行审读全部上游代码。未在本机执行编译、依赖生成或模拟器任务。

| 环节 | 检查内容 |
| --- | --- |
| 工程和兼容层 | 核对 SDK 与 NDK、Gradle 的 TV 开关、独立应用 ID、资源覆盖、Flutter 引擎固定版本与六处 Java 源文件回移、ABI 与签名验证脚本。 |
| 电视界面 | 检查 `lib/state.dart`、首页导航、遥控器输入、二维码页面、首页预览标记和两个更新入口。强制 TV 模式优先于系统设备类型。 |
| 导入和配置 | 从扫码表单跟到 `Profile.update`、暂存文件、Go 解码与校验、当前配置选择。另查了偏好设置、自动刷新、备份恢复和同源订阅的 ID 映射。 |
| Android 服务 | 对照冷启动、权限确认、API 23 物理网络回调、前台通知、系统 VPN 服务、JNI 引用及 Go TUN 的启停逻辑。 |
| 构建与发布 | 检查 APK 包名、版本、入口、原生库、签名证书、签名清单和 SHA-256 的对应关系。核对上游 `v*` 与电视 `tv-v*` 工作流的触发条件。 |

## 本次已修复

| 优先级 | 问题与影响 | 修复及验证位置 |
| --- | --- | --- |
| 高 | 下载远程订阅时原本没有应用层的总时限或传输大小限制。下载后 Go 会将文件读入内存，旧电视容易长期等待或内存吃紧。 | [request.dart](../../lib/common/request.dart) 为 TV 增加 64 MiB 下载上限，检查声明长度和实际字节数，30 秒无数据或单次请求超过 3 分钟会取消。沿用原有暂存文件清理。测试覆盖 gzip 保留和超限声明。手机网页的 8 MiB 上传上限保持不变。 |
| 高 | 手机已收到成功响应，电视端若在 1.2 秒提示期间退出，原实现会丢弃导入。未取得 IPv4 时重试还可能遗留监听。 | [扫码对话框](../../lib/views/profiles/tv_qr_import_dialog.dart) 先选可用 IPv4 再绑定端口，接收后继续处理，延时关闭扫码弹窗前确认它仍在前台。模拟器测试先拒绝空文件，再在同一页面提交带自定义名称和示例查询参数的订阅。手机提示只代表已接收，最终导入结果看电视。 |
| 中 | 镜像仍返回已安装版本时会漏掉更新。预发布构建号高于所有正式清单时又会误报检查失败。 | [tv_update.dart](../../lib/common/tv_update.dart) 继续尝试后续来源。至少一份清单有效但无更高构建号时返回无更新，全部无效才报错。客户端只接受纯数字三段式正式版本。 |
| 中 | Android 6 安装写入失败时，未提交的系统安装会话可能残留。无法打开确认界面时，安装前停掉的服务可能无法收到恢复通知。 | [AppPlugin.kt](../../android/app/src/main/kotlin/com/appshub/bettbox/plugins/AppPlugin.kt) 清理失败会话，[InstallResultReceiver.kt](../../android/app/src/main/kotlin/com/appshub/bettbox/receivers/InstallResultReceiver.kt) 通知 Flutter 走失败恢复路径。这两项按代码路径检查，仍需实机注入低存储和安装器异常。 |
| 中 | 仅代理模式使用 fd 为 0 的启动路径，JNI 仍创建全局引用，Go 端没有对应的 TunHandler 负责释放。 | [core.cpp](../../android/core/src/main/cpp/core.cpp) 对该路径传空指针。VPN 模式仍由 [Go 侧](../../core/lib_android.go) 持有并释放回调。未做长时间内存压测。 |
| 中 | 固定行高下，放大字体会裁掉部分无头像标签的文字。 | [chip.dart](../../lib/widgets/chip.dart) 先测量完整文本行，再约束外层高度。[像素对比测试](../../test/widgets/chip_test.dart) 对齐绘制坐标，保留原容差，覆盖明暗主题、标准和紧凑布局及 1.0、1.2、1.3 倍文字缩放。 |
| 发布 | 原流程只接受正式版本，创建 Release 时总会指定 Latest。 | [构建](../../.github/workflows/android6-tv.yml) 和 [发布](../../.github/workflows/tv6-publish.yml) 从 APK 版本名区分 `-pre.N`，预发布带 PRE 标识，使用独立标签并保留现有 Latest。下一个正式版需使用更高构建号，例如 `1.0.1+3`。 |

## 构建、测试与发布

所有编译和测试均由 GitHub Actions 完成。构建内的 Flutter 用例与 Linux 套件有重叠，分开计数。

| 记录 | 结果 |
| --- | --- |
| [Android 构建与签名](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52098960228) | 强制 TV 模式下的更新、恢复、下载和首页测试通过 17 项。工具箱与标签测试通过 18 项。确认包名、ARMv7、版本、证书指纹和 APK v1、v2 签名。 |
| [Android TV 6.0 ARMv7 模拟器](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52098960228/job/161098297402) | 安装并启动签名包，扫码页拒绝空文件后可原页重试，成功导入名为 `TV6 Kitchen` 的测试订阅，Android VPN 隧道建立。 |
| [Linux 回归](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52098962717) | Flutter 通过 667 项，跳过 2 项 macOS 专用测试。Rust 编辑器通过 58 项，忽略 2 项基准测试。Go Lite 下 `core`、`core/profile`、`core/toolbox`、`core/tun` 均通过，未单独运行内嵌 Mihomo 模块测试。 |
| [电视界面联网检查](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52096902294) | 在较早的 `b08e3504` 签名包上，预发布构建号高于线上正式版时，界面显示已是最新版。此后更新逻辑未改动。最终签名包的模拟器任务覆盖导入和 VPN。 |
| [发布校验](https://github.com/AsukaYaka/MallowBox-TV/actions/runs/52101941671) | 复核同一次构建的 APK、更新清单签名与哈希后发布。发布后从公开下载地址读取完整 APK，SHA-256 与构建产物、签名清单和校验文件一致。GitHub Latest 与应用使用的 `latest/download/tv-update.json` 仍指向 `1.0.0+1`。 |

[预发布版 1.0.1-pre.1+2](https://github.com/AsukaYaka/MallowBox-TV/releases/tag/tv-v1.0.1-pre.1) 需手动安装。与正式版共用包名和签名，**请先备份配置**，降级可能需要卸载。

- 文件为 `MallowBox-TV-armeabi-v7a.apk`，共 49,088,493 字节。
- SHA-256 为 `761b788192dd0385c5430e47489e9d5874a864b3e051f901b6ae25ef7a960360`。

## 仍需跟进的风险

1. **优先处理覆盖恢复中断。** [recovery.dart](../../lib/controller/recovery.dart) 先暂存并校验，再在覆盖模式下清理原目录，随后逐个复制。若复制中途存储耗尽，没有整批回滚。建议先保留可还原的旧目录，在全部文件与配置写入成功后清理。应补充复制中途失败及重启恢复测试。
2. **自动刷新与手动导入的校验深度不同。** [profiles.dart](../../lib/controller/profiles.dart) 的定时和补偿刷新使用 `validate: false`。[import.go](../../core/profile/import.go) 仍会解码配置，但不会完整执行运行时解析。可解析却无法应用的配置可能替换旧文件。建议为当前配置保留上次成功应用的副本，并在应用失败时回滚。完整校验在旧设备上的耗时应单独评估。
3. **构建结果难以完全复现。** [setup.dart](../../setup.dart) 默认查询上游最新内核版本并下载可变的规则资源。相同提交在不同日期打包，版本标识或规则内容可能不同。建议记录内置源码提交、每个资源的版本和校验值。发布时以本次测试的签名 APK 为准。
4. **更新延迟和网络覆盖。** 当前版本命中旧镜像时会继续查其他源，三个来源的取消计时分别为 10 秒。首个高于本机版本的有效清单会被采用，多个镜像不同步时可能先获得中间版本。模拟器联网无法代表电视所在地区的镜像可达性。
5. **真机边界。** 仍需分别覆盖厂商安装器、用遥控器从首次启动走完整个流程、以太网与 Wi-Fi 切换、待机唤醒、断电恢复和大配置内存峰值。模拟器用测试订阅和直连规则，隧道建立不能证明第三方订阅或节点可用。
