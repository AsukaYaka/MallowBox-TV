# MallowBox TV

[APK をダウンロード](https://github.com/AsukaYaka/MallowBox-TV/releases/latest) · [English](README_en.md) · [简体中文](../README.md)

[Bettbox](https://github.com/appshubcc/Bettbox) から派生した Android 6.0 / 6.0.1 TV 向けの非公式版です。CPU が ARMv8 でも、OS が 32 ビット ARM の場合は `armeabi-v7a` を選びます。64 ビット ARM では `arm64-v8a`、不明な場合は `universal` を選びます。上流版とはパッケージ名、署名、バージョン番号、更新先が異なります。以前のアプリと併用できますが、設定は再度取り込んでください。

テレビのプロファイル追加画面で QR コードを表示します。信頼できる同じ LAN 上のスマートフォンで読み取るか、パソコンで画面の URL を末尾の 8 桁まで入力します。トークンを含む購読 URL 全体を貼り付けて送信し、テレビでプロファイルを選びます。ホーム画面で接続を開始し、Android の VPN 要求を確認してください。

更新はミラー経由で取得し、署名と SHA-256 を検証します。GitHub トークンは不要です。[GPL-3.0](../LICENSE)
