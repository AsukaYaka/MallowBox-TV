# Bettbox TV 6

`android6-tv` 分支提供 Android 6.0 / 6.0.1（API 23）的 32 位 ARM 电视兼容版。按系统支持的 ABI 选包。即使处理器是 ARMv8，只要系统支持 `armeabi-v7a`，就可以使用这个版本。

## 安装

登录 GitHub，在 [Bettbox Android 6 TV](https://github.com/AsukaYaka/Bettbox/actions/workflows/android6-tv.yml) 选择一次成功的构建。在页面底部的 Artifacts 下载 **Bettbox-Android6-TV-armeabi-v7a.apk**，传到电视安装。跳过中间文件 `tv6-signing-input`。

桌面名称为 **Bettbox TV 6**，包名为 `com.appshub.bettbox.tv6`。这个分支独立签名，关闭了上游应用更新检查。升级时使用同一签名的 TV 6 APK 覆盖安装，保留已有配置。

## 从手机导入订阅

1. 电视打开 Bettbox TV 6，阅读首次使用声明。进入 **配置 → 添加配置 → 二维码**。
2. 手机与电视接入同一个可信局域网。用手机扫电视上的二维码，或在浏览器输入电视显示的完整地址和端口。电视用网线、手机用 Wi-Fi 也可以，前提是两台设备能互相访问。
3. 在手机网页选 **订阅链接**，粘贴 Clash / Mihomo 兼容的订阅地址，点 **推送至电视**。手机提示推送成功后，等电视的 **配置** 页出现配置名称。订阅由电视下载和校验。
4. 选中该配置，在 **代理** 里选择所需节点。回到 **首页**，选中 **已关闭** 开关并按遥控器确认键。首次启动时，阅读并决定是否允许 Android 的 VPN 连接请求。

二维码页开启临时 HTTP 服务。只在自己信任的网络中使用，操作后关闭该页面。也可以在电视选择 **配置 → 添加配置 → URL** 直接输入地址。请勿在 GitHub、公开日志或截图中分享私人订阅链接。

## 云端构建与复测

应用修改推送到 `android6-tv` 后，GitHub Actions 构建 ARMv7 APK 并检查最低系统版本、电视入口和原生库。签名单独在一个任务里完成，使用仓库的 `TV6_KEYSTORE` 与 `TV6_STORE_PASSWORD`，并校验 Android 6 需要的 v1 签名。

仅修改测试脚本时，可在 [Test a signed Android 6 TV APK](https://github.com/AsukaYaka/Bettbox/actions/workflows/tv6-test.yml) 输入已有构建的运行编号，选择 `tv` 复测。模拟器使用临时订阅和直连规则，测试不需要私人订阅。
