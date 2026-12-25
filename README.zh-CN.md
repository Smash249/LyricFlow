<div align="center">

<img src="docs/logo.png" alt="LyricFlow logo" width="128" height="128" />

# LyricFlow

[English](README.md) | 简体中文

</div>

macOS 桌面歌词。跟随正在播放的音乐客户端，把同步歌词和实时频谱显示在桌面上。

支持网易云音乐、QQ 音乐、Spotify 和 Apple Music。应用以菜单栏形式运行，可锁定歌词窗口的位置。

<p align="center">
  <img src="docs/desktop_cn.png" alt="LyricFlow 设置与预览" width="720" />
</p>

## 功能

- 按播放进度显示同步歌词，支持双行、译文和逐字高亮
- 优先匹配逐字时间轴；没有逐字歌词时，按整行时间估算
- 歌词动画：逐行流光、节拍呼吸、静态、逐字弹跳、波浪起伏、追光
- 换行过渡：平滑上滚、交叉淡化、滑动、翻页等 14 种效果，可调速度或直接切换
- 实时频谱：光幕、折纸、音柱、山峦、矩阵、琴弦、焰羽，可跟随歌词或固定在 Dock 上沿
- 自动识别播放器，也可固定跟随其中一个客户端
- 自动在线匹配歌词、歌词缓存
- 菜单栏性能监测

## 系统要求

- Apple Silicon Mac
- macOS 15 或更高版本
- 网易云音乐、QQ 音乐、Spotify 或 Apple Music 的 macOS 客户端

当前发布包面向 Apple Silicon。歌词同步依赖播放器向 macOS 提供曲名和进度。

## 安装

1. 如果 LyricFlow 正在运行，先右键单击菜单栏图标并选择「退出」。
2. 双击 `LyricFlow.pkg`，按照 macOS 安装器的提示完成安装。
3. 从「应用程序」打开 LyricFlow。安装和升级都使用 `/Applications/LyricFlow.app`。

可选开启「随音乐 App 启动」。macOS 会将 LyricFlow Music Launcher 添加到登录项。助手只监听播放器启动事件，打开网易云音乐、QQ 音乐、Spotify 或 Apple Music 时启动 LyricFlow，不抢占前台。退出 LyricFlow 后，下次打开播放器仍会触发。关闭开关会移除登录项。

当前构建供本机测试。应用使用本地签名，PKG 未使用 Developer ID Installer 证书签名，也未经过 Apple 公证。

安装后看屏幕右上角菜单栏。单击 LyricFlow 图标打开设置。

## 使用

默认按 macOS 首选语言顺序匹配简体中文、繁体中文、英语、日语、韩语、西班牙语、法语、德语、葡萄牙语（巴西）、意大利语或俄语。均不匹配时使用英文。使用设置右侧的「界面语言」下拉框可固定语言或恢复「跟随系统」。选择会自动保存，歌曲原文和译文保持不变。

1. 打开支持的音乐客户端并播放歌曲。LyricFlow 会自动显示桌面歌词；没有歌曲时保持等待。
2. 在设置右上角选择「自动识别」，或固定跟随某一个客户端。自动模式忽略浏览器播放。
3. 底栏显示封面、歌名、歌手和播放进度。点击封面重新匹配歌词，进度条上方可切歌、播放或暂停。
4. 如需频谱，打开「实时音频」，并允许系统提示的录音权限。只分析当前播放器音频，不写入磁盘，也不使用麦克风。
5. 暂停或停止播放时自动隐藏桌面歌词，恢复播放后自动显示。锁定时仅主歌词中央 80 × 28 点的区域接收点击，其余位置可点击下方应用。在中央按住鼠标左键 0.8 秒即可解锁，松开后可拖动歌词，单击锁形图标重新上锁。

设置会自动保存。左键单击菜单栏图标打开设置；右键或按住 Control 单击可查看性能监测，或退出应用。

### 歌词来源

应用会自动按歌名和歌手依次查询以下来源。

1. QQ 音乐 QRC
2. 酷狗音乐 KRC
3. 网易云音乐逐字歌词
4. AMLL TTML
5. LRCLIB

导入的 LRC 优先于在线缓存。本地文件位于：

`~/Library/Application Support/LyricFlow/Lyrics/`

- `.local.lrc`：手动导入
- `.cache.lrc`：在线缓存

升级后会保留此前导入的文件。

### 显示与同步

- 「提前」为正数时歌词提前，为负数时延后
- 有同时间戳译文时，第二行优先显示译文
- 没有逐字时间轴时，按当前句到下一句的时长均分到各字
- 设置页预览使用模拟数据；桌面歌词只显示真实播放内容
- 频谱可放在歌词窗口内，或固定在 Dock 上沿；宽度可在 20% 到 100% 之间调节

## 权限

实时频谱需要「屏幕与系统录音」权限。如果之前拒绝过，到 **系统设置 → 隐私与安全性 → 屏幕与系统录音** 打开 LyricFlow，然后退出并重新打开应用。

更换应用路径或重新签名后，可能需要重新授权。

## 从源码构建

需要 Flutter 3.50.1、Dart 3.14 和 Xcode。首次构建会下载并校验 media-control，不会全局安装。

```sh
make run      # 开发启动，按 r 热重载，按 q 退出
make start    # 打开上次构建的发布版，首次会自动构建
make build    # 构建发布版，并生成 LyricFlow.pkg
make package  # 与 make build 相同
make check    # 静态分析和测试
```

`make build` 生成：

- 应用：`build/macos/Build/Products/Release/LyricFlow.app`
- 安装包：项目根目录的 `LyricFlow.pkg`

自定义 Xcode 路径：

```sh
make build DEVELOPER_DIR=/path/to/Xcode.app/Contents/Developer
```

额外检查：

```sh
dart tool/check_lyrics.dart
swiftc macos/Runner/{Spectrum,Playback}.swift tool/CheckSpectrum.swift -o build/check-spectrum
build/check-spectrum
```

在线歌词检查只请求固定测试曲目。频谱检查只使用生成的正弦波和静音。

## 自动发布

合并 PR 到 `main` 后，[GitHub Actions](.github/workflows/release.yml) 会核对合并提交，在 macOS 上运行测试、构建并校验安装包，然后发布 GitHub Release。每个版本附带自动生成的更新说明、`LyricFlow.pkg` 和 `LyricFlow.pkg.sha256`。直接推送会跳过构建和发布。发布任务需要仓库内容写入权限。

工作流将运行序号分别加到 `pubspec.yaml` 的补丁号和构建号。例如，基础版本为 `1.0.0+1` 时，第 1 次运行生成 `v1.0.1`，构建号为 2。跳过或失败的运行可能造成跳号。重新运行同一次工作流会沿用原版本号。本地打包仍使用项目声明的版本。

下载两个附件后，在同一目录执行 `shasum -a 256 -c LyricFlow.pkg.sha256` 即可校验安装包。

## 限制

- 通过随应用打包的 media-control 0.9.1 / MediaRemoteAdapter 只读监听系统媒体信息，使用非公开 MediaRemote 接口。系统更新或播放器未提供媒体信息时，可能无法同步。
- 不使用辅助功能、界面截图或客户端注入。
- 在线歌词接口不保证稳定性和覆盖率。
- 两个窗口都隐藏后，会暂停媒体监听和音频采集。

## 第三方组件

media-control 与 MediaRemoteAdapter 使用 BSD 3-Clause 许可，见 [`tool/Media-LICENSE.txt`](tool/Media-LICENSE.txt)。

## 许可

LyricFlow 使用 [Apache License 2.0](LICENSE)。
