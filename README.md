<p align="center">
  <img src="android/tv6/res/drawable-xxhdpi/mallow_icon.png" alt="MallowBox TV" width="96" />
</p>

<h1 align="center">MallowBox TV</h1>

<p align="center">
  为 Android 6.0 / 6.0.1 电视和机顶盒提供的 ARM 订阅客户端<br>
  基于 <a href="https://github.com/appshubcc/Bettbox">Bettbox</a> 和 <a href="https://github.com/MetaCubeX/mihomo">Mihomo</a> 的非官方分支
</p>

<p align="center">
  <a href="https://github.com/AsukaYaka/MallowBox-TV/releases"><strong>下载 TV 安装包（含预发布版）</strong></a> ·
  <a href="https://github.com/AsukaYaka/MallowBox-TV/releases/latest">版本与校验值</a> ·
  <a href="android/tv6/README.md">安装与排错</a> ·
  <a href="readme/README_en.md">English</a>
</p>

<p align="center">
  <a href="readme/README_ja.md">日本語</a> · <a href="readme/README_ko.md">한국어</a> ·
  <a href="readme/README_ru.md">Русский</a> · <a href="readme/README_fa.md">فارسی</a>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/Upstream-GPL--3.0-blue?style=flat-square" alt="Upstream GPL-3.0"></a>
  <a href="LICENSE-MITNC"><img src="https://img.shields.io/badge/License-MITNC--1.1-red?style=flat-square" alt="MITNC-1.1"></a>
</p>

## 我的电视该装哪个包？

正式版 `1.0.1` 提供三种安装包，请按电视的 **Android 系统** 选包。升级前建议备份配置。

| 系统 | 安装包 |
| --- | --- |
| 不确定是 32 位还是 64 位 ARM | [`MallowBox-TV-universal.apk`](https://github.com/AsukaYaka/MallowBox-TV/releases/latest/download/MallowBox-TV-universal.apk)，含两种 ARM 架构 |
| 64 位 ARM | [`MallowBox-TV-arm64-v8a.apk`](https://github.com/AsukaYaka/MallowBox-TV/releases/latest/download/MallowBox-TV-arm64-v8a.apk) |
| 32 位 ARM，包括搭载 ARMv8-A 芯片的 32 位系统 | [`MallowBox-TV-armeabi-v7a.apk`](https://github.com/AsukaYaka/MallowBox-TV/releases/latest/download/MallowBox-TV-armeabi-v7a.apk) |

1. 在手机或电脑上下载 APK，用 U 盘或局域网传到电视，用文件管理器打开并按系统提示安装。
2. 电视桌面显示 **MallowBox TV**。首次启动请阅读使用声明。
3. 已装 Bettbox 或 Bettbox TV 6 的用户可保留原应用。新版有独立的包名和签名，需要重新导入订阅。确认新配置可用后再决定是否保留旧版。

## 用手机或电脑导入订阅

1. 电视进入 **配置 → 添加配置 → 二维码**，保持页面打开。
2. 手机连接同一可信局域网并扫码，或在电脑浏览器输入电视上的完整地址，包含端口和末尾的 8 位数字。
3. 选 **订阅链接**，粘贴完整的 Clash / Mihomo 订阅 URL。服务商链接中如有 `token` 参数，请一并保留。可填写配置名称，然后点 **推送至电视**。也可切换到 **本地配置文件** 上传 YAML。
4. 电视会自行下载并校验订阅。等 **配置** 页出现名称后选中它，在 **代理** 里选择节点。回 **首页** 选中 **已关闭**，按遥控器确认键，按系统提示允许 VPN 连接。

扫码网页由电视临时提供，使用局域网 HTTP。关闭二维码页后地址失效。请勿在公共网络中使用，也不要公开订阅链接或扫码页截图。应用不附带订阅服务。

## 在电视上更新

打开 **更多 → 检查更新**，也可从 **更多 → 关于** 检查。启动时的检查和自动下载可在 **更多 → 应用程序 → 自动更新** 中调整。下载完成后由你确认安装。

从 1.0.1 正式版起，电视同时向 `gh-proxy.com`、`gh-proxy.org` 和 GitHub Releases 查询清单，选择签名有效且适配当前架构的最高构建号。下载 APK 时依次尝试两个镜像和 GitHub。**检查和下载更新均无需 GitHub 账号或 Token**。镜像只接收公开的版本清单和 APK 请求。电视使用已安装应用的签名证书验证清单，再核对 APK 大小和 SHA-256。更新与订阅刷新是两个独立操作。

## 与上游 Bettbox 的差异

| 项目 | [上游 Bettbox](https://github.com/appshubcc/Bettbox) | MallowBox TV |
| --- | --- | --- |
| 发布目标 | 桌面与移动端，上游 Android 版从 7.0 起 | Android 6.0 / 6.0.1 TV，ARM 通用、ARM64 和 ARMv7 三种 APK |
| 系统兼容 | 使用上游 Flutter 和 Android 依赖 | 为 API 23 回移 Flutter 嵌入层，适配系统服务，启用旧版 Android 所需的 v1 签名 |
| 电视交互 | 支持电视模式及扫码导入 | 默认电视模式，扫码网页使用每次生成的临时地址，支持自定义配置名，成功提示隐藏订阅链接 |
| 应用身份 | `com.appshub.bettbox`，上游版本与签名 | `io.github.asukayaka.mallowbox.tv`，独立签名，版本从 1.0.0 开始 |
| 更新来源 | 上游发布渠道 | 本仓库 `tv-v*` 正式版，镜像回退、签名清单与安装包校验 |

## 构建与许可

[GitHub Actions](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/android6-tv.yml) 负责构建、签名和 Android TV 6.0 ARMv7 模拟器测试。测试使用临时订阅和直连规则，检查导入、系统 VPN 授权和隧道状态。具体电视固件可能限制 APK 安装或 VPN 服务。

感谢 [Bettbox](https://github.com/appshubcc/Bettbox)、[FlClash](https://github.com/chen08209/FlClash)、[Mihomo](https://github.com/MetaCubeX/mihomo) 及其贡献者。上游代码及衍生部分保留原有版权与 [GPL-3.0 许可](LICENSE)；本仓库维护者新增的原创修改与内容采用 [MITNC-1.1](LICENSE-MITNC)（[MIT + No Capture](https://github.com/the-shop/mitnc)）许可证。[1.0.1 审查与测试](android/tv6/REVIEW-1.0.1.md) · [签名说明](SIGNING-POLICY.md) · [构建和发布流程](android/tv6/README.md#维护与发布)
