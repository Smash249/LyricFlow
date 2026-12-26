# Contributing to LyricFlow

[简体中文](#参与贡献)

1. Fork the repository and create a branch from the latest `main`, for example `fix/lyrics-delay`. Keep each pull request focused on one change.
2. Use the Flutter version in [the PR workflow](.github/workflows/pull-request.yml). Run `make check` on macOS and include a regression test for bug fixes where practical.
3. Open a pull request against `main`. Use the template to describe the problem, changes and verification. English and Chinese are both welcome. Link any related issue and attach screenshots for UI changes.
4. Address review comments and keep your branch current. The checks are **PR title** and **Flutter checks**. A maintainer may need to approve the first CI run from a fork.

## Flutter project layout

- Start at `lib/main.dart`. The settings engine loads `lib/app/app.dart` and the GetX pages in `lib/app/routes`. The lyrics overlay and Dock run in separate engines.
- Group features in `lib/app/modules/<feature>`. Use `views` for screens, `widgets` for components, `controllers` for state and `bindings` for dependencies shared by a route. Keep transient searches scoped to the sidebar.
- Put models, providers and repositories in `lib/app/data`. Shared themes, platform channels and lyric utilities live in `lib/app/core`. Keep translations in `lib/l10n` and constants in `lib/constant`.

## Titles and commits

Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) for PR titles. Follow the same style for commits. CI checks only the PR title, up to 100 characters. The scope is optional and uses lowercase ASCII letters, digits, dots, hyphens, underscores or slashes. Add `!` before the colon for a breaking change.

Allowed types are `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore` and `revert`.

- `fix(lyrics): keep the overlay visible when locking`
- `feat(spectrum): 增加频谱配色`
- `docs: update the installation guide`

Keep credentials, personal data, audio recordings and generated installers out of the repository. Flag changes to permissions, networking, workflows and packaging scripts in the PR description.

## 参与贡献

1. Fork 仓库，从最新的 `main` 创建分支，例如 `fix/lyrics-delay`。每个 PR 聚焦一项改动。
2. 使用 [PR 工作流](.github/workflows/pull-request.yml) 指定的 Flutter 版本，在 macOS 上运行 `make check`。修复问题时尽量补充回归测试。
3. 向 `main` 发起 PR，按模板说明问题、改动和验证结果。可以使用中文或英文。有关联问题时附上编号，界面改动请附截图。
4. 标题采用 `类型(范围): 简述`，最多 100 个字符。范围可省略，使用小写英文字母、数字或 `._/-`。破坏性变更在英文冒号前加 `!`。类型和示例见上方。建议提交信息也使用相同格式，CI 只校验 PR 标题。
5. 处理评审意见，确保 **PR title** 和 **Flutter checks** 通过。首次从 Fork 提交时，可能需要维护者批准运行 CI。

请勿提交密钥、个人信息、录音或生成的安装包。涉及权限、网络访问、工作流或打包脚本的改动，请在 PR 说明中单独注明。

### Flutter 目录约定

- 从 `lib/main.dart` 进入。配置窗口使用 `lib/app/app.dart` 和 `lib/app/routes` 中的 GetX 路由。桌面歌词与 Dock 频谱各自运行在独立引擎中。
- 在 `lib/app/modules/<功能名>` 下按需创建 `views`、`widgets`、`controllers`、`bindings`，分别放页面、组件、状态和路由依赖。搜索控制器随侧栏销毁，当前歌曲的查询缓存由配置页持有。
- 数据模型、歌词来源和仓库放在 `lib/app/data`。主题、平台通道和歌词工具放在 `lib/app/core`。翻译和常量分别保留在 `lib/l10n` 和 `lib/constant`。
