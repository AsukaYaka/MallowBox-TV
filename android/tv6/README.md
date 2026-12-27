# MallowBox TV 安装与排错

[返回首页](../../README.md) · [正式版下载](https://github.com/AsukaYaka/MallowBox-TV/releases/latest) · [构建记录](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/android6-tv.yml)

[1.0.1 正式版审查与测试](REVIEW-1.0.1.md) · [1.0.1-pre.1 审查记录与测试结果](REVIEW-1.0.1-pre.1.md)

## 选包与安装

目标系统为 Android 6.0 / 6.0.1（API 23）。从 `1.0.1-pre.3` 起，发布页同时提供 `armeabi-v7a`、`arm64-v8a` 和通用 APK。ARMv8-A 芯片运行 32 位 Android 时使用 `armeabi-v7a`，不确定系统 ABI 时使用通用包。已连接 ADB 的用户可用 `adb shell getprop ro.product.cpu.abilist` 查看系统 ABI。

从[发布页](https://github.com/AsukaYaka/MallowBox-TV/releases)下载对应 ABI 的 APK。用文件管理器在电视上打开，若受系统限制，请在电视安全设置里核对安装权限。安装完成后可恢复原来的安全设置。

| 电视上的应用 | 应用包名 | 迁移方式 |
| --- | --- | --- |
| Bettbox | `com.appshub.bettbox` | 保留或卸载均可，新应用中重新导入订阅 |
| 早期 Bettbox TV 6 | `com.appshub.bettbox.tv6` | 可并存，数据独立 |
| MallowBox TV | `io.github.asukayaka.mallowbox.tv` | 使用同一证书签名、版本号更高的 MallowBox TV 正式版覆盖升级 |

## 从手机或电脑推送

- 电视打开 **配置 → 添加配置 → 二维码**。手机扫码，或电脑在浏览器地址栏输入电视显示的完整 HTTP 地址。每次重新打开都会生成新的 8 位数字路径。
- 在 **订阅链接** 中粘贴完整 URL，包括服务商提供的查询参数。配置名称可以留空。推送成功表示电视已接收地址，最终结果以电视配置列表为准。需要定期刷新的配置请使用订阅链接。
- 若只有 YAML 文件，可使用 **本地配置文件**。该方式只导入当前内容。网页请求上限为 8 MiB，包含 JSON 编码的开销。
- 电视通过订阅链接下载配置时，单次下载上限为 64 MiB，连续 30 秒未收到数据或总计超过 3 分钟会停止下载。刷新失败时保留上次导入的配置。
- 在电视上选中配置，进入 **代理** 选择节点。回到 **首页** 选中开关并确认。首次启用时需要系统 VPN 授权。请先停止旧版或其他 VPN 服务。
- 二维码页面通过临时 HTTP 服务接收配置，仅在可信局域网中使用。关闭页面后服务停止。也可以直接在电视选择 **配置 → 添加配置 → URL**。

## 常见问题

| 现象 | 检查方法 |
| --- | --- |
| 扫码打不开 | 手机与电视需要能相互访问。电视用网线、手机用 Wi-Fi 也可以。检查访客网络、设备隔离和末尾的 8 位数字，尝试在浏览器中输入完整地址。 |
| 网页显示成功但没有节点 | 检查电视是否可访问该订阅，日期时间是否正确，链接是否完整有效，内容是否为 Clash / Mihomo 支持的配置。可先用本地 YAML 验证配置。 |
| 点击开关后没有 VPN 授权 | 先关闭其他 VPN，检查系统是否保留了 Android VPN 授权组件。部分厂商固件会移除或限制它。 |
| 无法检查更新 | 核对时间和网络，稍后在 **更多 → 检查更新** 重试。也可从正式版页面下载 APK 并查看 `sha256sums.txt`。签名或校验不匹配时请停止安装。 |

**更多 → 应用程序 → 自动更新** 提供自动检查和自动下载开关。更新清单按 `versionCode` 判断新旧。应用按当前进程的 ARM 架构下载对应分包，通用包也按此规则更新。发现新版时，首页会显示更新标记。安装前会提示停止运行中的服务，安装需要系统确认。

## 维护与发布

1. 只在 `android6-tv` 分支维护电视版。发布新版本时递增 `pubspec.yaml` 中的版本名与构建号。例如 `1.0.0+1` → `1.0.1-pre.1+2` → … → `1.0.1-pre.3+4` → `1.0.1+5`。每个预发布版也占一个构建号。
2. 推送应用修改后，[构建工作流](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/android6-tv.yml) 在 GitHub Actions 上运行更新单元测试、构建、验证 ABI 与版本、签名，并在 Android TV API 23 ARMv7 模拟器上测试。文档修改不会触发构建。签名使用 [MallowBox TV 独立证书](../../SIGNING-POLICY.md)。
3. 在 [发布工作流](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/tv6-publish.yml) 输入通过测试的构建运行 ID。工作流检查来源、证书指纹和签名清单，将三个已签名的 APK、`tv-update.json` 和 `sha256sums.txt` 一起发布到对应提交的 `tv-v版本号` 标签。
4. [复测工作流](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/tv6-test.yml) 使用已有签名包。选择 `tv` 和 `subscription` 可重测含示例 Token 的订阅导入与 VPN。选择 `tv` 和 `upgrade` 会先校验并安装 1.0.0，导入测试订阅，再用通用包覆盖升级并检查订阅与 VPN。正式版上线后选择 `tv` 和 `update` 可通过电视界面验证线上更新清单。这些测试都无需私人订阅。

版本名以 `-pre.数字` 结尾时，构建会显示预览标记，发布工作流自动选择 GitHub Pre-release，保留原有正式版下载入口。预发布版需手动安装，应用内只提示构建号更高的正式版。预发布版与正式版共用包名和证书，安装前请备份配置，降级可能需要卸载。

[源码回归测试](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/tv6-regression.yml)可手动运行 Linux 上的 Flutter 全套测试、Rust 编辑器测试和 Go 应用核心测试。Android 专属逻辑仍由构建工作流和模拟器验证。
