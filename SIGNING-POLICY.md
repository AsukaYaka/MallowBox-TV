# MallowBox TV 签名说明

MallowBox TV 的 Android 应用 ID 为 `io.github.asukayaka.mallowbox.tv`。正式版从 `1.0.0+1` 开始，使用独立的 Android 发布证书。上游 Bettbox 的 Windows 签名政策见[原文](https://github.com/appshubcc/Bettbox/blob/main/SIGNING-POLICY.md)。

**发布证书 SHA-256 指纹**

```text
26:BC:68:85:3C:09:34:11:33:31:79:CC:89:7B:0B:36:61:5F:97:3A:5B:DC:8F:19:0B:5E:FC:30:39:7C:29:16
```

可用 Android SDK Build Tools 中的 `apksigner verify --min-sdk-version 23 --verbose --print-certs MallowBox-TV-armeabi-v7a.apk` 检查签名和证书。APK 文件的 SHA-256 每次发布都会变化，详见 [Releases](https://github.com/AsukaYaka/MallowBox-TV/releases) 中的 `sha256sums.txt`。

## 签名与更新

- [Actions 构建](.github/workflows/android6-tv.yml)将编译与签名分开。签名任务使用仓库 Secrets 中的 `MALLOWBOX_TV_KEYSTORE` 和 `MALLOWBOX_TV_STORE_PASSWORD`，验证 Android 6 所需的 v1 及 v2 签名。密钥和密码应另存于安全备份，禁止提交至仓库。
- 签名任务从 APK 提取版本和包名，使用 SHA256withRSA 为 UTF-8 清单签名。1.0.1 正式版清单包含仓库、包名、版本、构建号和三个 APK 的文件名、大小与 SHA-256。顶层 APK 字段保留给 ARMv7，ARM64 和通用包分别存放在 `arm64` 和 `universal` 中。[发布任务](.github/workflows/tv6-publish.yml)再次核对签名、证书指纹、测试结果和版本号。
- 电视从已安装应用读取发布证书，验证清单后才使用其中的版本信息。安装包地址固定在本仓库，下载和安装前均检查大小与 SHA-256。Android 最终确认应用签名和升级权限。
- 检查更新和获取 APK 均使用公开下载地址。电视无需 GitHub Token，订阅地址也不会随版本检查发送。
