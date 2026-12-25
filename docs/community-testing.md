# Compatibility and scenarios · 兼容性与场景共建

## Report a result · 报告观察

[Use the compatibility form](https://github.com/zcofl/LuoShift/issues/new?template=compatibility.yml) for a specific result, including partial success. [Discuss a workflow](https://github.com/zcofl/LuoShift/discussions/6) if you only want to describe a need. No new network changes are required. Use generic names and fictional examples. Do not include credentials, raw logs, screenshots, exported profiles, company details or real addresses.

只观察过一个步骤也可以填表。不必为了补齐表格而重复操作。故障涉及安全漏洞时请[私下报告](../SECURITY.md)。

### One environment per record · 一条记录对应一种环境

| Field · 字段 | Record · 填写方式 |
| --- | --- |
| Environment · 环境 | Date, OS version, CPU, LuoShift build, client name and version. 日期、系统、处理器、应用及客户端版本。 |
| Intent · 目标 | Connection type, initial state and desired action. 线路类型、初始状态和期望动作。 |
| Steps · 分项结果 | Detection, preview, control, service check, quit and recovery. 识别、预览、连接控制、业务检测、退出、恢复分别记录。 |
| Outcome · 结果 | Pass, fail, untested or not applicable for each step. 通过、失败、未测、不适用。说明预期与实际差异。 |
| Evidence · 证据 | Public issue link, reported or reproduced, reviewer and date. 维护者汇总时附公开来源、用户自报或已复核标记、复核人与日期。 |

[Browse reviewed and incoming reports](https://github.com/zcofl/LuoShift/issues?q=is%3Aissue+label%3Acompatibility). A label only groups reports. Maintainers check privacy and versions, preserve conflicting observations separately and link corrections to the original report. Recheck after client or OS changes. An unchanged VPN in preview does not prove connection control. A responding service does not prove a specific app used the intended interface.

标签只用于分类。维护者先核对脱敏和版本，对冲突的结果保留不同环境记录。版本变化后重新验证。不要把单个成功案例推广为某个协议或厂商全面兼容。

## Try the Mac office draft · 试填双网办公草稿

On a Mac built from `main`, open **+ → Wi-Fi + Ethernet**. The RC 2 download predates this form. Enter the fictional target `192.0.2.10`, choose **Finish Later**, then reopen it from **+** before quitting. Does the target stay in place? Try the same address in both fields and check that the form explains the error. Stop there. No save, switch or service check is needed.

从 `main` 构建的 Mac 版可在「＋ → 双网办公」试填，RC 2 下载版还没有这个表单。填入虚构目标 `192.0.2.10`，点「稍后继续」，在退出应用前从「＋」重新打开。目标还在吗？把同一地址填进网关，看看能否读懂提示。到此即可，无需保存、切换网络或检测服务。

Share the step that was confusing in [the office profile discussion](https://github.com/zcofl/LuoShift/discussions/6). 反馈时只需说明卡在哪一步，请勿附上真实地址或截图。

## Propose a scenario · 提交场景模板

Open a discussion with a short description before creating a new scenario. After agreeing on scope, add one Markdown walkthrough under `docs/scenarios/<slug>.md`. Use fictional names. The [shared policy example](../shared/README.md) is for contract tests only. Never ask readers to import it into a working profile.

先通过讨论确认场景和现有示例的差异。模板只写说明，不附真实配置。可用任意一种项目语言开始。

| Section · 章节 | Example · 双网办公示例 |
| --- | --- |
| Goal · 目标 | Wi-Fi for internet, Ethernet for a single office host. Wi-Fi 上网，有线访问一台办公主机。 |
| Preconditions · 前提 | Both links work independently. The VPN is already connected. 两条线路可分别使用，VPN 已连接。 |
| Proposed changes · 拟修改 | Prefer Wi-Fi and plan a host route for an authorized target. 优先 Wi-Fi，只为获准目标规划主机路由。 |
| Keep · 保持 | Leave the VPN and proxy unchanged. 不改变原有 VPN 和代理。 |
| Check · 核对 | Inspect the plan. If the preview shows a VPN action, stop and review. 预览若出现 VPN 改动，停止并检查。 |
| Exit · 退出 | Cancel the preview. If changes were already applied, use the recovery guide on the relevant platform. 仅预览时取消即可，已执行时按平台恢复说明处理。 |
| Evidence · 证据 | Identify the OS, build and untested steps. This example is illustrative only. 标注系统、版本与未测项。本示例没有实测结论。 |

[Mac recovery](../apps/macos/README.md) · [Windows source preview](../apps/windows/README.md) · [Roadmap](../ROADMAP.md)
