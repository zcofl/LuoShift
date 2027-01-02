# LuoShift roadmap · 络枢开源路线图

**Use Wi-Fi for internet and Ethernet for a private host. See what would change, keep your existing VPN and undo only what LuoShift changed.**

**让 Wi-Fi 上网、有线访问办公主机。切换前看得懂，切换时保留已有 VPN，离开时只撤销络枢管理的改动。**

[Mac preview · Mac 预览版](https://github.com/zcofl/LuoShift/releases) · [Windows source · Windows 源码](https://github.com/zcofl/LuoShift/tree/main/apps/windows) · [Contribute · 参与开发](https://github.com/zcofl/LuoShift/blob/main/CONTRIBUTING.md)

## Start here · 从这里参与

| You have · 你可以提供 | First step · 现在可以做什么 |
| --- | --- |
| A real setup · 实际使用经验 | [Report one observation · 提交一次观察](https://github.com/zcofl/LuoShift/issues/new?template=compatibility.yml). Preview alone counts. Mark the rest untested. 只看过预览也有价值，其余步骤写未测。 |
| Language skills · 语言能力 | [#3](https://github.com/zcofl/LuoShift/issues/3) Pick 繁體中文 or 日本語 for the Mac quit and recovery guide. 英文和简体中文已合并，欢迎补充繁体中文或日文。 |
| Offline tests · 离线测试 | [Open recovery tasks](https://github.com/zcofl/LuoShift/issues?q=is%3Aissue+is%3Aopen+label%3Arecovery) · Check the comments before choosing a case. 先看认领留言，再选一个尚未覆盖的场景。 |
| Mac recovery · Mac 恢复 | [#19](https://github.com/zcofl/LuoShift/issues/19) Discard a preview with pending changes and check the previous undo record. 模拟取消有改动的预览，核对之前的撤销记录。 |
| Network diagnostics · 线路诊断 | [Review a sample preview](https://github.com/zcofl/LuoShift/discussions/6#discussioncomment-20542625). Would you proceed if a browser proxy makes the path uncertain? 浏览器走代理时，哪些信息能帮你决定是否切换？ |
| A recurring problem · 反复出现的困扰 | [Discuss the workflow · 讨论场景](https://github.com/zcofl/LuoShift/discussions/6). What were you doing, what did you expect and how did you recover? 说明目标、预期和恢复方式即可。 |

Check recent comments before starting. Comment with the part you want to work on. Small fixes can go straight to a PR. Discuss changes to privileges, stored settings, recovery or public interfaces first. Reports in English, 简体中文, 繁體中文 and 日本語 are welcome.

认领前先看最近留言，说明自己准备处理哪一部分。小修复可直接提 PR。涉及权限、存储、恢复语义或公共接口的修改，先讨论再编码。

## Milestones · 版本目标

Pick one small task above, or help review one of the outcomes below. 按兴趣选择一项小任务，也可只参与某个场景的设计或验证。

| [Milestone · 里程碑](https://github.com/zcofl/LuoShift/milestones) | Evidence needed · 如何参与验收 |
| --- | --- |
| [0.5.x · Reliability & recovery](https://github.com/zcofl/LuoShift/milestone/1) | [#9](https://github.com/zcofl/LuoShift/issues/9) Review a simulated interruption or a previous recovery result. 核对中断、取消与恢复。 |
| [0.6 · Network diagnostics](https://github.com/zcofl/LuoShift/milestone/2) | [#10](https://github.com/zcofl/LuoShift/issues/10) Describe what a route preview must explain. 提供一个线路难以判断的场景。 |
| [0.7 · VPN & proxy compatibility](https://github.com/zcofl/LuoShift/milestone/3) | [Report format and scenario template](docs/community-testing.md). 按客户端版本记录已观察和未测行为，或贡献场景说明。 |
| [0.8 · Windows public preview](https://github.com/zcofl/LuoShift/milestone/4) | [#11](https://github.com/zcofl/LuoShift/issues/11) Review the isolated Windows 11 test plan. 核验账号归属、恢复与安装周期。 |

## Now · 当前优先

| Outcome · 用户结果 | Evidence for completion · 验收依据 |
| --- | --- |
| Safe preview and recovery on Mac · Mac 预览和恢复 | Simulated cancellation, denial and interruption leave no untracked changes. Quit preserves the current VPN. 取消、授权拒绝、中断后均能核对改动。退出保留 VPN，独立恢复可处理残留。 |
| First office profile · 第一次配置工位 | With a fictional host and gateway, a new user can explain what will change and cancel without writes. 用虚构目标和网关完成预览，能说清将改什么，取消后无写入。 |
| Compatibility evidence · 兼容性证据 | Record observation, control, service check and recovery separately for a specific version. 识别、控制、服务检测和恢复分别记录，未知就写未测。 |

### Mac recovery evidence · Mac 恢复验收进度

[Tracking issue #9](https://github.com/zcofl/LuoShift/issues/9) stays open for hardware and UI checks. These tests use a temporary store and simulated replies. They do not change a live network.

| Scenario · 场景 | Verified offline · 已离线验证 | Still open · 待验证 |
| --- | --- | --- |
| Quit interrupted · 退出清理中断 | [#17](https://github.com/zcofl/LuoShift/pull/17) Retry removes the remaining route. 重试清理剩余路由。 | Interruption after a real change and recovery with the standalone app · 实际修改后中断与独立工具恢复 |
| Quit before an authorization reply · 退出清理时授权结果未知 | A [test process](tests/macos/test_session_recovery.py) exits before the simulated reply. Recovery keeps cleanup blocked if its process group is still active or cannot be checked. Once the group is gone, confirmation succeeds without an automatic retry. 测试进程在收到模拟授权结果前退出。同组任务还在运行或无法核实时，仍不能重复清理。确认整组任务已退出后，核验通过，后台不会自动重试。 | Installed app and system dialog · 安装版与系统授权弹窗 |
| Lost reply during Quit · 退出时未收到授权结果 | After confirmation, [retrying Quit](tests/macos/test_session_recovery.py) checks the current service order. It requests another change only if the order is still wrong. 核验后再次退出，先检查网络服务顺序。顺序已恢复就不再请求授权，未恢复才重试一次。 | Installed app and system dialog · 安装版与系统授权弹窗 |
| Recovery from the ZIP · 解压包中的恢复工具 | The [packaging test](tests/macos/BundleSmoke.py) checks that both recovery tools and the watchdog copy see the same pending request. A stale confirmation leaves it intact. Confirming the current request preserves saved edits. 两个恢复工具和后台副本能读到同一条待核验记录。旧确认不会清掉它，核验当前请求后，已保存的编辑仍在。 | Installed app, real dialog and Intel hardware · 安装版、系统弹窗与 Intel 真机 |
| Authorization declined · 取消或拒绝授权 | [#22](https://github.com/zcofl/LuoShift/pull/22) Saved edits and the recovery snapshot survive. 保留已保存的编辑与恢复快照。 | System dialog and unsaved edits · 真实弹窗与未保存的编辑 |
| Unverified change · 上次修改待核验 | In the [Mac UI test](tests/macos/WorkspaceSmoke.swift), blocked cleanup leaves the VPN draft and saved profile intact. Recovery still sees the pending request. After it clears, refreshing restores the instructions in all four languages. 退出清理受阻时，未保存的 VPN 编辑仍在，已保存的场景不变。恢复工具仍能读到待核验记录。处理后刷新，四种语言的提示都会更新。 | Real authorization prompt on an installed Mac build · 安装后实际授权弹窗 |
| Manual recovery requested · 用户发起恢复 | [#24](https://github.com/zcofl/LuoShift/pull/24) The watchdog yields to a manual request. [#27](https://github.com/zcofl/LuoShift/pull/27) A second Python process cannot take the request lock or repeat the recovery. 后台让出操作权，另一进程无法取得请求锁或重复恢复。 | Installed recovery tool and watchdog running together · 安装后独立工具与后台进程同时运行 |
| DNS cleanup failed · DNS 清理失败 | [#25](https://github.com/zcofl/LuoShift/pull/25) The recovery command reopens the journal. A failed retry blocks resume. A successful retry still waits for explicit resume. 恢复命令能重新读取记录。重试失败时无法恢复管理，成功后仍需手动恢复管理。 | Standalone app launch and prompts · 独立工具启动与系统弹窗 |
| DNS lease replaced before retry · 重试前 DNS 租约被替换 | If the helper cannot confirm removal, [retrying Quit](tests/macos/test_session_recovery.py) preserves a replacement file at the same path. Cleanup succeeds once the other writer removes it. 首次退出未能确认 DNS 已撤销时，重试会保留同一路径下的新文件。写入方移走它后，再次退出才能完成清理。 | Installed DNS helper and system resolver state · 安装版 DNS 辅助程序与系统解析状态 |

Run the [quit tests](tests/macos/test_session_recovery.py) from the repository root on macOS. 在项目根目录执行退出测试。

```sh
PYTHONPATH=platforms/macos:tests/macos python3 -B -m unittest -v -k test_quit_ test_session_recovery
```

For the draft and Recovery window checks, [build the Mac app](packaging/macos/BUILD.md) first, then run `zsh tests/macos/test-ui.sh` from the repository root. 验证未保存的编辑和恢复窗口时，先构建 Mac 应用，再从项目根目录运行界面测试。

#### What to report from a Mac · 真机反馈

If you already saw one of these cases, [reply on #9](https://github.com/zcofl/LuoShift/issues/9) with one observation per setup. Use the [Mac guide](apps/macos/README.md) to identify the action. Closing the window leaves the app running. Quit keeps the current VPN, while an explicit restore may prompt for sign-in. Mark anything you did not observe as untested.

如果遇到过上述情况，可在 #9 按环境分别留言。关窗后应用仍在运行，正常退出会保留当前 VPN，主动恢复则可能要求登录。只写亲眼看到的结果，其余填未测。

- macOS version, LuoShift build, Apple silicon or Intel. Note Rosetta if used. 系统版本、应用版本、芯片及是否使用 Rosetta。
- Action and expected result. What actually happened to the VPN, pending cleanup and any unsaved edits? 操作和预期，以及 VPN、待清理状态和未保存编辑的实际变化。
- Did the standalone tool open? Was a system prompt shown? Could you resume management? 独立工具能否打开、是否出现系统弹窗、能否恢复管理。

Do not interrupt a live connection to reproduce a failure. Leave out addresses, profiles, logs and screenshots. 请勿为复现而中断正在使用的网络。不要附地址、配置、日志或截图。

## Next · 下一步

- **Explain a destination · 解释访问路径。** Distinguish DNS answers, OS route selection and actual service reachability. Flag unknown proxy or tunnel paths. 分开展示解析、系统选路和服务可用性。代理或隧道后的实际路径无法确定时明确说明。
- **Windows 11 x64 preview · Windows 可安装预览。** Validate user identity when elevating, cancellation, upgrade and recovery on a test machine. Write nothing if the target account is uncertain. 在测试机核对账号归属、拒绝授权、升级、恢复及卸载。不能确认目标账号时停止写入。
- **Shared decisions · 共享逻辑。** Introduce synthetic fixtures before moving another decision into Rust. Keep OS permissions and execution native. 新增共享决策先写跨平台样例，系统权限与执行留给各平台。

## Later · 待验证

Profile suggestions, subnet routes and portable profiles need concrete use cases, conflict handling and a rollback design. Suggestions must be distinguishable from actions. 场景推荐、网段路由和配置迁移需要有真实场景、冲突处理与回退设计。推荐场景不会直接触发切换。

## Merged contributions · 已合并的贡献

- [#4](https://github.com/zcofl/LuoShift/pull/4) English guide to closing, quitting and restoring on Mac · Mac 退出与恢复英文说明。
- [#5](https://github.com/zcofl/LuoShift/pull/5) Coverage of all eight recovery input combinations · 恢复用例组合完整性检查。
- [#12](https://github.com/zcofl/LuoShift/pull/12) Bilingual example of reporting a preview without switching · 仅预览的中英文反馈示例。
- [#13](https://github.com/zcofl/LuoShift/pull/13) Linux checks for shared JSON examples · 共享样例自动校验。
- [#14](https://github.com/zcofl/LuoShift/pull/14) Extreme inputs for all three switch plan exports · 三个切换接口的整数边界测试。
- [#15](https://github.com/zcofl/LuoShift/pull/15) Simplified Chinese Mac quit and recovery guide · Mac 退出与恢复简体中文说明。
- [#16](https://github.com/zcofl/LuoShift/pull/16) Reject swapped probe and recovery examples · 识别误放的探测与恢复样例。
- [#17](https://github.com/zcofl/LuoShift/pull/17) Offline checks for interrupted quit cleanup and retries · 退出清理中断与重试的离线回归测试。
- [#21](https://github.com/zcofl/LuoShift/pull/21) Missing and conflicting recovery input tests · 恢复样例缺失与冲突测试。
- [#22](https://github.com/zcofl/LuoShift/pull/22) Quit after authorization is declined · 退出时取消或拒绝授权的回归测试。

## Decisions and releases · 决策与发布

[Issues](https://github.com/zcofl/LuoShift/issues) track accepted work. [Discussions](https://github.com/zcofl/LuoShift/discussions/6) collect alternatives. Maintainers explain decisions, review changes and verify releases independently on each platform. Items are priorities, not release dates. A merged PR may still be unreleased.

Issue 记录已接受的工作，Discussions 比较方案。维护者公开取舍依据，负责审查和分平台发布验收。这里列出优先级，不承诺日期。代码合并和正式发布分别记录。

Share fictional examples only. Never post credentials, real endpoints, raw logs or profiles. Do not interrupt a live network to reproduce a problem. 请勿公开凭据、内网地址、原始日志或配置，不要为反馈重现真实断网。[Report vulnerabilities privately · 私下报告漏洞](https://github.com/zcofl/LuoShift/security/advisories/new)
