# MallowBox TV

[Download the universal ARM APK](https://github.com/AsukaYaka/MallowBox-TV/releases/latest/download/MallowBox-TV-universal.apk) · [Releases and checksums](https://github.com/AsukaYaka/MallowBox-TV/releases/latest) · [简体中文](../README.md)

MallowBox TV is an independent [Bettbox](https://github.com/appshubcc/Bettbox) fork for Android 6.0 and 6.0.1 TVs. Use **armeabi-v7a** for 32-bit ARM Android, **arm64-v8a** for 64-bit ARM Android, or **universal** if unsure. Transfer the APK to the TV by USB or LAN and open it with a file manager.

## Changes from Bettbox

- Upstream targets several platforms and requires Android 7 or newer. This fork ships 32-bit, 64-bit and universal ARM TV APKs with an API 23 Flutter embedding backport and Android 6 signing support.
- TV mode is always on. Each QR import session uses a temporary address, accepts an optional profile name and hides the subscription URL on the success screen.
- The Android ID is `io.github.asukayaka.mallowbox.tv`. Releases use their own signing certificate and version sequence starting with 1.0.0. Bettbox and Bettbox TV 6 can stay installed. Import your profile again in MallowBox TV.
- The TV checks two mirrors and GitHub in parallel for the newest signed release matching its architecture. APK downloads try each mirror before GitHub. The TV verifies the release metadata against the installed certificate and checks the file size and SHA-256 before installation. No GitHub token is needed.

## Import and connect

1. On the TV, open **Profiles → Add Profile → QR Code**. Leave the dialog open.
2. On the same trusted LAN, scan the QR code with a phone or type the full address on a computer, including the port and eight-digit path. The temporary page uses HTTP.
3. Paste your complete Clash / Mihomo subscription URL with any provider token and choose **Push to TV**. A local YAML file can also be uploaded.
4. Wait for the TV to fetch and validate the profile, select a node under **Proxies**, then choose **Disabled** on **Home** and confirm the Android VPN prompt. Only one VPN can run at a time.

For app updates, open **More → Check for Updates**. You can change background checks and downloads in the application settings. Installation requires your confirmation.

[Builds and API 23 tests](https://github.com/AsukaYaka/MallowBox-TV/actions/workflows/android6-tv.yml) · [Signing certificate](../SIGNING-POLICY.md) · [GPL-3.0](../LICENSE)
