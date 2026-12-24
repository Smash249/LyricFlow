<div align="center">

<img src="docs/logo.png" alt="LyricFlow logo" width="128" height="128" />

# LyricFlow

[English](README.md) | 简体中文

</div>

macOS 桌面歌词。跟随正在播放的音乐客户端，把同步歌词和实时频谱显示在桌面上。

支持网易云音乐、QQ 音乐、Spotify 和 Apple Music。应用以菜单栏形式运行，歌词窗口可锁定并穿透鼠标。

<p align="center">
  <img src="docs/desktop.png" alt="LyricFlow 设置与预览" width="720" />
</p>

## 功能

- 按播放进度显示同步歌词，支持双行、译文和逐字高亮
- 优先匹配逐字时间轴；没有逐字歌词时，按整行时间估算
- 歌词动画：逐行流光、节拍呼吸、静态、逐字弹跳、波浪起伏、追光
- 换行过渡：平滑上滚、交叉淡化、滑动、翻页等 14 种效果，可调速度或直接切换
- 实时频谱：光幕、折纸、音柱、山峦、矩阵、琴弦、焰羽，可跟随歌词或固定在 Dock 上沿
- 自动识别播放器，也可固定跟随其中一个客户端
- 在线歌词、本地 LRC 导入、歌词缓存
- 菜单栏性能监测

## 系统要求

- Apple Silicon Mac
- macOS 15 或更高版本
- 网易云音乐、QQ 音乐、Spotify 或 Apple Music 的 macOS 客户端

当前发布包面向 Apple Silicon。歌词同步依赖播放器向 macOS 提供曲名和进度。

## 安装

1. 打开 `LyricFlow.dmg`
2. 把 `LyricFlow` 拖到「应用程序」
3. 在「应用程序」中打开 LyricFlow

这是本地签名应用，未做 Apple 公证。如果第一次打开时提示无法验证开发者，在「应用程序」里对 LyricFlow 右键，选择「打开」。

安装后看屏幕右上角菜单栏。单击 LyricFlow 图标打开设置。

## 使用

1. 打开支持的音乐客户端并播放歌曲。LyricFlow 会自动显示桌面歌词；没有歌曲时保持等待。
2. 在设置右上角选择「自动识别」，或固定跟随某一个客户端。自动模式忽略浏览器播放。
3. 打开「在线歌词」，或为当前歌曲导入带时间戳的 UTF-8 LRC。
4. 如需频谱，打开「实时音频」，并允许系统提示的录音权限。只分析当前播放器音频，不写入磁盘，也不使用麦克风。
5. 歌词默认锁定并穿透鼠标。把指针移到歌词上，点击锁形图标即可解锁和拖动。

设置会自动保存。左键单击菜单栏图标打开设置；右键或按住 Control 单击可查看性能监测，或退出应用。

### 歌词来源

开启在线歌词后，按歌名和歌手依次查询：

1. 网易云音乐逐字歌词
2. AMLL TTML
3. 酷狗音乐 KRC
4. QQ 音乐 QRC
5. 整行歌词或 LRCLIB

导入的 LRC 优先于在线缓存。本地文件位于：

`~/Library/Application Support/LyricFlow/Lyrics/`

- `.local.lrc`：手动导入
- `.cache.lrc`：在线缓存

关闭在线查询不会删除缓存。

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
make build    # 构建发布版，并生成 LyricFlow.dmg
make package  # 与 make build 相同
make check    # 静态分析和测试
```

`make build` 生成：

- 应用：`build/macos/Build/Products/Release/LyricFlow.app`
- 安装盘：项目根目录的 `LyricFlow.dmg`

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

## 限制

- 通过随应用打包的 media-control 0.9.1 / MediaRemoteAdapter 只读监听系统媒体信息，使用非公开 MediaRemote 接口。系统更新或播放器未提供媒体信息时，可能无法同步。
- 不使用辅助功能、界面截图或客户端注入。
- 在线歌词接口不保证稳定性和覆盖率。
- 两个窗口都隐藏后，会暂停媒体监听和音频采集。

## 第三方组件

media-control 与 MediaRemoteAdapter 使用 BSD 3-Clause 许可，见 [`tool/Media-LICENSE.txt`](tool/Media-LICENSE.txt)。

## 许可

LyricFlow 使用 [Apache License 2.0](LICENSE)。
