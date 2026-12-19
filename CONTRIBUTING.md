# Contributing to LuoShift

Useful contributions include VPN compatibility observations, recovery regressions, localized interface improvements and reproducible fixes. Reports in English, 简体中文, 繁體中文 or 日本語 are welcome.

## Choose a contribution · 选择参与方式

- [Open tasks](ROADMAP.md) · Check the latest comments and name the part you want to take. A single language or test case is welcome. 认领前请查看最近留言，注明处理范围。
- [Compatibility and scenario guide](docs/community-testing.md) · A preview-only report is useful. 只观察过预览也可反馈。
- [Office profile discussion](https://github.com/zcofl/LuoShift/discussions/6) · Discuss the need before proposing a new interface or changing how privileges, stored profiles or recovery work. 涉及权限、配置格式或恢复逻辑时，请先讨论失败和回退方式。

Use “Refs #number” for partial work. Close a shared issue only when all items are complete. Maintainers review changes to CI, network writes and recovery, and handle signing and publishing. Never include signing credentials in a PR. 部分完成时请关联任务并保留未完成项。签名与发布由维护者负责。

## Report a compatibility issue

Search [existing issues](https://github.com/zcofl/LuoShift/issues) first. For vulnerabilities use [private reporting](SECURITY.md). Use the [issue forms](https://github.com/zcofl/LuoShift/issues/new/choose) for bugs, compatibility results and feature ideas. Share only what you observed.

**Preview-only example · 仅预览示例** ([compatibility form · 兼容性反馈表](https://github.com/zcofl/LuoShift/issues/new?template=compatibility.yml))

| Field · 字段 | English | 简体中文 |
| --- | --- | --- |
| Environment · 环境 | macOS X.Y, Apple silicon, LuoShift X.Y.Z, ExampleVPN X.Y (fictional) | macOS X.Y，Apple 芯片，络枢 X.Y.Z，ExampleVPN X.Y（虚构客户端） |
| Mode · 使用方式 | Keep an existing VPN | 保持已连接的 VPN |
| Observations · 观察结果 | Wi-Fi and Ethernet. The VPN was already connected. I selected Keep and expected no VPN change. The preview showed no change, so I cancelled before switching. Switch, VPN control, service access, quit and recovery are untested. | 同时使用 Wi-Fi 和以太网。VPN 已连接，我选择了保持连接，预期 VPN 不变。预览符合预期，我在切换前取消了操作。实际切换、VPN 控制、服务访问、退出和恢复均未测试。 |

For your own report, include the following details where applicable:

- What did you want the profile to do?
- OS version, CPU architecture, app version, official or local build
- VPN or proxy client name and version, system-managed or observed tunnel
- Connection types involved, such as Ethernet and Wi-Fi
- Expected and observed behavior at preview, switch, service check and recovery
- Was the VPN already connected? Did sign-in remain intact after quitting?
- Minimal steps using fictional labels and reserved example addresses

Leave out account identifiers, company names, routes to real services, IP addresses, secrets, configuration exports and raw logs. A compatibility report describes a tested environment, not universal support for a vendor or protocol.

## First contribution

Browse [good first issues](https://github.com/zcofl/LuoShift/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22) or the [roadmap](ROADMAP.md). You can improve the [four user guides](docs) or test the [shared examples](shared/README.md) without changing a network. For edits to a guide, check the corresponding client labels and open the links in the rendered Markdown.

欢迎用中文提交问题或改进建议。兼容性反馈可以只写已观察到的结果，请勿为了复现问题再次操作生产网络。首次贡献可以从校对四种语言的使用指南或补充虚构测试案例开始。

## Submit a change

1. Start a focused branch. Explain the user problem and keep unrelated changes separate.
2. Use synthetic data. Preserve existing settings, stable identifiers and recovery behavior. For UI changes check all four localizations including format placeholders.
3. Test in isolation. List the commands run, platform, results and anything you could not verify. For network changes include cancellation, failed authorization, loss of connectivity and rollback cases.
4. Keep credentials, package signing and privileged tests out of contributions and CI. Never run a live switch on a machine you can only reach over the connection being changed.
5. By submitting changes you agree to license your contributions under the [MIT License](LICENSE). Only submit work you have the right to license. No additional contributor agreement is required. Preserve required third-party notices. See [branding](BRAND.md) before distributing a fork.

### Shared decisions

Run `cargo test --locked --manifest-path core/Cargo.toml` with Rust 1.84+.
Update [the shared fixtures](shared/fixtures/probes.json) when behavior changes. Both clients consume these synthetic cases. See [the ABI and ownership boundaries](core/README.md).

### macOS

Run from the repository root on a Mac with Xcode. The runtime preparation step downloads the dependencies. Keep test bytecode outside signed application bundles.

```sh
rustup target add aarch64-apple-darwin x86_64-apple-darwin
cargo build --release --locked --manifest-path core/Cargo.toml --target-dir core/target
unset LUOSHU_SIGN_IDENTITY LUOSHU_NOTARY_PROFILE
zsh packaging/macos/prepare-runtime.sh
PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 PYTHONPATH="$PWD/platforms/macos" packaging/macos/.build/Runtime/bin/python3.13 -B -m unittest discover -s tests/macos -p 'test_*.py'
zsh packaging/macos/build.sh
zsh tests/macos/test-network-access.sh
zsh tests/macos/test-ui.sh
```

See the [Mac build guide](packaging/macos/BUILD.md) for prerequisites and additional tests. Use a separate test account and an isolated network for live verification.

### Windows

With .NET 10, run the cross-platform logic checks from the repository root.

```sh
dotnet run --project tests/windows/Luoshu.LogicChecks.csproj
```

Native networking, recovery, installation and removal require a Windows test machine. See the [Windows build guide](packaging/windows/BUILD.md).

### Schema checks

With Python and jsonschema 4.18+ installed, run `python3 tests/check_contracts.py`. Keep the [profile example](shared/fixtures/profile.json) free of local interface identifiers and credentials. [Native CI](.github/workflows/checks.yml) covers both platform builds and offline checks. Signing identities are only used outside CI.
