# 奶龙圣诞桌面 · 雪地邮局

Mac 上的一座圣诞邮局。桌面会下雪，邮差开上 Dock 送来信件，圣诞奶龙坐在灯线上撒礼物。

![邮差沿桌面底边驶入、上 Dock 送信，再驶出画面](preview/mail-van.gif)

## 下载 Mac 试用版

[**下载 Mac 试用版（ZIP）**](https://github.com/lw397425156-lgtm/snowpost-christmas-desktop/releases/download/v0.9.9/SnowPost-macOS-arm64-0.9.9.zip) · [版本说明](https://github.com/lw397425156-lgtm/snowpost-christmas-desktop/releases/tag/v0.9.9)

| 支持项目 | 本版要求 |
| --- | --- |
| 电脑 | 配备 Apple 芯片（M 系列）的 Mac |
| 操作系统 | macOS 26.0 或更高版本 |
| 版本 | 0.9.9（构建 23），Mac 试用版 |

## 安装与开场

1. 双击 ZIP 解压，将「奶龙圣诞桌面.app」拖入「应用程序」。
2. 打开 App，点「一键开始」。点邮差收信，点信封阅读，轻点奶龙头顶的灯线开关树形光束。
3. 点控制面板的「一键结束」收起桌面效果。右键点菜单栏的雪花图标，选「收摊并退出」可退出程序。

本试用版使用本地临时签名，尚未经过 Apple 公证。macOS 首次打开时可能提示无法验证开发者。遇到此提示，请参考 [Apple 的 Mac App 安全说明](https://support.apple.com/zh-cn/102445)。

如需核对下载内容，可在「下载」文件夹运行 `shasum -a 256 SnowPost-macOS-arm64-0.9.9.zip`，与同一版本附件里的 `SHA256SUMS.txt` 比较。

## 反馈

欢迎在 Issues 里留下 Mac 芯片型号、macOS 版本、操作步骤和遇到的现象。


## 从源码构建

使用装有 Xcode 命令行工具的 Mac（项目在 Apple 芯片和 macOS 26 上验证）。仓库包含 Swift 源代码、构建脚本和八音盒音频生成脚本。角色、图标及音频使用独立的素材分发范围。

要在本机复现 v0.9.9，请先解压同版本 Release 的 ZIP，然后从仓库根目录运行以下命令。将第一行路径换为你解压的 App 的实际位置。

```sh
app="/Applications/奶龙圣诞桌面.app"
assets="圣诞桌面/Art"
cp -R "$app/Contents/Resources/MilkDragon" "$assets/"
cp "$app/Contents/Resources/SnowPost.icns" "$assets/"
cp "$app/Contents/Resources/"*.wav "$assets/Music/"
zsh "圣诞桌面/build.sh"
```

编译结果位于仓库根目录的「奶龙圣诞桌面.app」。本地构建使用临时签名。

## 许可范围

本项目可授权的程序源代码和构建脚本适用 [MIT 许可证](LICENSE)。角色形象、美术、图标、音乐作品及音频文件单独管理，详见[素材说明](ASSETS.md)。
