# 小米 10 青春版（vangogh）主线 Linux 固件 — 设计

- 日期：2026-12-11
- 设备：Xiaomi Mi 10 Lite Zoom / Mi 10 Youth Edition / 小米 10 青春版
- 代号：vangogh（型号 M2002J9E，骁龙 765G / SM7250-AB）
- 状态：设计草案，待批准

## 1. 意图与为什么

备用机，可随意折腾。目标是在这台机器上运行**主线内核**的 Linux（不是 4.19 下游移植），最终做成体积小、内存占用低、运行流畅、可以日常把玩的设备。

用户明确的优先级：日常使用 > 体积小 > 流畅 > 内核版本高 > 内存占用小。接受"短期内不能当主力机"；通话/VoLTE 是加分项而非第一阶段目标。

为什么选主线而不是下游：

- 唯一现成的 Linux 移植是 Nura（原 postmarketOS）的 **monet**（Mi 10 Lite 5G）下游包，基于 Android 4.19 内核；已知无 3D 加速、无音频，且无预编译镜像，功能远不如主线时间窗口中的 SM7250 支持。
- 2026 年下半年 SM7250 主线支持集中落地：SoC 基础系列到 v11；DPU/DSI 显示支持已进入 drm-msm-next（v7.5 开发周期）；同芯片的 **nairo（Moto G 5G Plus）** 已在 linux-next 上跑起 Plasma Mobile，显示、Adreno 620、触摸、音频、Wi-Fi、调制解调器均可用；**avicii（OnePlus Nord）** 也有主线补丁推进。
- vangogh 本身还没有任何主线移植，这正是本项目的工作量所在。

## 2. 目标 / 非目标 / 反目标

### 目标

- **G1 启动**：主线内核在 vangogh 上启动，USB 网络 + SSH（或等价串口）可用。
- **G2 显示与触摸**：本地屏幕显示、触摸事件可用，GPU 走 freedreno（Adreno 620）保证 UI 流畅。
- **G3 Wi-Fi**：联网。
- **G4 音频**：扬声器播放与麦克风录音。
- **G5 调制解调器**：QMI 识别 SIM、移动数据（尽力）；通话/VoLTE 为 stretch goal。
- **G6 可安装系统**：Nura（Alpine）根文件系统 + Phosh（轻量 UI）可安装、可回滚，suspend/s2idle 可用，充电与电量显示可用（至少插电可运行、电量可读）。

### 非目标（v1 不做）

- 相机、指纹、NFC、加速度计以外的传感器。
- 蓝牙（stretch，不纳入 v1 验收）。
- 通话/VoLTE 的保证、日常主力机等价体验。
- Android 应用兼容（Waydroid）。
- 上游合并（upstream）本身；我们 vendored 补丁栈，必要且有机会时再提交。

### 反目标（做了就算失败）

- 在 Linux 刷写流程中擦写 `xbl`/`abl`/`modemst*`/`persist`/`super` 等关键分区（官方 ROM 回滚的受控例外见 §5）。
- 为了"完成度"牺牲可回滚性。
- 把未验证的内核当作日常固件推广给他人。

## 3. 现状与依据

### 设备事实（已从下游 DTS 核实）

- SoC：Qualcomm SM7250-AB（Snapdragon 765G）。
- 面板：6.57" Samsung AMOLED，1080×2400，60 Hz；下游 DTS 中为 `xiaomi 38 0a 0a video mode fhd dsi panel`，**4-lane DSI video mode**，物理尺寸 68×152 mm，DCS 背光，动态时钟约 1.107 GHz；完整初始化序列见 `dsi-panel-j9-38-0a-0a-fhd-video.dtsi`。主线没有该面板的现成驱动，需要新写（或从相似 Samsung AMOLED 面板驱动改）。
- 触摸：**FocalTech**，I2C 地址 0x38（`qupv3_se7_i2c`），IRQ GPIO 39，reset GPIO 4，IRQ GPIO 5，VDD GPIO 8，坐标 1080×2400；具体芯片型号需读 ID 确认。若为 **FT8719**，主线 `edt-ft5x06` 已支持（`focaltech,ft8719`）；FT8006 级别需要移植/适配。
- 存储：UFS；内存 6/8 GB；存储 64/128/256 GB。
- 无线：WCN3990（SM7250 平台）。
- 音频：WCD938x codec + Bolero macros（SM8250 同款路径），外放由 **Cirrus CS35L41**（I2C 0x40）驱动；WSA 未使用。主线已有 wcd938x、cs35l41 驱动，需要做 machine driver/UCM 适配。
- 马达：AWINIC AW8624（I2C 0x5A）。
- 电源/充电：PM7250B + PM8150/PM8150L + PM8008；充电另有 SMB1396/SMB1398。充电控制的主线支持可能不完整，是"可运行"之后的风险点。
- USB：**仅 USB 2.0 high-speed**（DP PHY 在 DTS 中禁用），dwc3 gadget 是 M1 调试通道的基础。
- 指纹：Goodix（非目标）。
- 官方线刷包：MIUI V13.0.9.0.SJVCNXM（Android 12），可用于完整回滚。

### 参考工作

- **avicii-mainline**（OnePlus Nord，SM7250，GPL-2.0）：Linux v7.3-rc7 的按子系统拆分补丁栈、config fragments、initramfs、打包/刷写脚本；显示、GPU、触摸、Wi-Fi、ADSP、充电均已在真机验证。作为本项目的**内核基底**。
- **nord-linux**（OnePlus Nord，SM7250）：Linux 7.4 + Ubuntu 26.04 Phosh，已验证 boot.img + erase dtbo + userdata 的刷写布局；作为 M6 用户空间/刷写参考。
- **picasso-linux**（小米 Redmi K30 5G，SM7250）：Xiaomi 板级移植，39 个补丁、UEFI RAM-only 启动；硬件（PM7250B QG、WCN3990、WCD938x）与本机接近。**该仓库无 LICENSE，仅作硬件对照参考，不复制其代码。**
- SM7250 SoC 基础支持：Sreeshankar K，`[PATCH v11 0/5] Add initial support for Qualcomm SM7250 SoC`（linux-arm-msm，2026-10）。
- 显示：`drm/msm/dpu: Add SM7250 display support`（Ishu Brar，2026-10-31），已合入 drm-msm-next（v7.5 周期）。
- nairo（Moto G 5G Plus）主线实践：Filippo Falezza，linux-next 上运行 Plasma Mobile；显示/GPU/触摸/音频/Wi-Fi/调制解调器可用。
- 下游硬件事实来源：小米开源内核 `MiCode/Xiaomi_Kernel_OpenSource` 的 `vangogh-q-oss` 分支与 `MiCode/kernel_devicetree` 的 `vangogh-q-oss` 分支（`arch/arm64/boot/dts/vendor/qcom/`）。

## 4. 方案选择

| 方案 | 内容 | 取舍 |
|---|---|---|
| A 轻量 Android 固件 | AOSP GSI / 精简第三方 ROM | 日常、小、流畅、省内存；但不是 Linux，内核锁死 4.19。用户要 Linux + 高内核，否决 |
| **B 主线 Linux 移植** | 主线内核 + vangogh 设备树 + 轻量根文件系统 | 满足 Linux/高内核/小/省内存；短期不能日常用，工作量大。**选用** |
| C 换一台受支持设备 | 例如 Poco F1、OnePlus 6/6T | 五条基本满足，但要花钱；保留为退路 |

选择 B 的理由：备用机可折腾；SM7250 主线支持刚落地，参考代码新且同 SoC；只有这条路能同时满足"Linux + 高内核"。

## 5. 技术路线（我的决定）

- **内核基线**：Linux **v7.3-rc7** + **avicii-mainline 的 GPL-2.0 按子系统补丁栈**（同为 SM7250，显示/GPU/触摸/Wi-Fi/ADSP/充电已在真机验证）。仓库内 vendored 补丁并记录来源/commit；后续可选 rebase 到 7.4。picasso-linux 仅作硬件对照（无 LICENSE，不复制代码）。
- **构建**：本机实测为 i3-3120M（2C/4T，当前锁 1.2 GHz）、12.7 GB RAM、C: 22 GB / D: 242 GB 可用、未安装 WSL2（HypervisorPresent=False），**不适合本地全量编译**。采用云端构建（GitHub Actions 公共仓库，或用户提供的云主机），本机只负责 fastboot 刷写与设备测试；若后续启用 VT-x/安装 WSL2，可作为小改动的本地增量编译备份。构建脚本进仓库，产物通过 artifact 下载，保证可重复。
- **源码/资料获取**：GitHub、git.kernel.org、Tsinghua 镜像可直连；lore.kernel.org 需带浏览器 UA（否则 403）；xiaomirom.com / xiaomifirmwareupdater.com 直连失败，ROM 改用 mi.fiime.cn 或其他可用镜像。
- **启动与刷写**：
  - `boot.img` = kernel + initramfs + vangogh dtb，刷入 `boot` 分区。
  - 先备份并演练回滚；必要时 `fastboot erase dtbo`（与 Nura 的 monet 移植一致），恢复时刷回官方 `boot`/`dtbo`。
  - 最终根文件系统写入 `userdata`，**不改动 `super`/系统分区**，保证 MIUI 随时可恢复。
- **调试通道**：默认按"无 UART"规划——M1 起 initramfs 内置 USB RNDIS/NCM gadget + dropbear + 启动日志；pstore/ramoops 兜底；显示与触摸可用后增加 fbcon。USB gadget 是关键路径，同时准备"显示 console"作为备选。若用户愿意拆机找 UART 测试点，则把 UART 前置为首选调试通道（见 §9 待确认项）。
- **根文件系统**：M1–M2 用 busybox initramfs（最小闭环）；M6 打包 Alpine + Phosh（体积/内存优先；Sxmo 作为更轻备选）。该设备包为本地/非官方，不提交 Nura（其 AI 政策禁止 AI 生成的贡献）。
- **固件**：从官方线刷包提取 WCN3990、ADSP、modem 固件，做成 rootfs 的 firmware 包；不依赖手机 root。
- **设备树**：以下游 `sm7250-vangogh.dts` 为硬件事实来源，改写成主线 binding；板级结构参考 nairo/avicii DTS。
- **回滚与分区策略**（评审后明确）：
  - 正常回滚只恢复我们改过的分区：从官方 ROM 取 `boot`/`dtbo`/`vbmeta` 刷回，再清 `userdata`；`super` 里的 MIUI 不动，开机即恢复。
  - 官方 `flash_all` 全量刷写只作为最后手段，且必须先检查脚本、排除 `persist`/`modemst*`。这些是设备唯一的校准/IMEI 数据，fastboot 读不回来，本项目任何步骤都不碰。
  - EDL/9008 不作为兜底假设（小米需要授权账号）；fastboot 可用就是安全网。
  - 不跨 ARB 边界降级：固定在 V13.x（Android 12）版本线内回滚。
  - 每一步刷写命令记录在案；M0 用"只刷回 stock boot/dtbo 再开机"演练一次。

## 6. 里程碑与验收

| 里程碑 | 内容 | 验收标准 |
|---|---|---|
| M0 准备 | BL 解锁；WSL2 + 工具链；拉取内核/下游源码；下载官方 ROM；`fastboot getvar all` 摸清分区；演练一次完整回滚 | 能刷回官方 boot 并正常开机 |
| M1 启动 | 主线 kernel + dtb + initramfs 刷入，USB 网络起来 | dmesg 正常，能通过 SSH/shell 执行命令 |
| M2 显示触摸 | DPU/DSI + vangogh 面板驱动 + 触摸驱动 | 本地屏幕有输出，触摸事件可读 |
| M3 Wi-Fi | WCN3990 固件与驱动 | 能联网 ping |
| M4 音频 | ADSP + codec + UCM | 扬声器播放、麦克风录音 |
| M5 modem | mss remoteproc + QMI | SIM 识别/数据；通话为 stretch |
| M6 打包 | Nura 根文件系统 + Phosh + freedreno GPU + s2idle + 充电/电量 | 可安装、可回滚、插电可日常把玩，电量可读 |

## 7. 风险与缓解

| 风险 | 可能性/影响 | 缓解 |
|---|---|---|
| vangogh 面板/触摸需要驱动适配（硬件已确认） | 中高/阻塞 M2 | 面板型号、初始化序列、时序已从下游 DTS 拿到；按 mainline panel 框架新写驱动（参考 AMS644VK04 等 Samsung AMOLED 驱动）；触摸若为 FT8719 可直接用 `edt-ft5x06`，FT8006 则移植 vendor 驱动 |
| 充电控制（SMB1396/1398）主线支持不完整 | 中/影响长期使用 | 先保证 USB 供电可运行；充电作为 M6 之后的独立任务，参考 nairo/其他 SMB 芯片方案 |
| 主线补丁栈不全（TLMM/SMMU/USB/IPA 等） | 高/阻塞 M1 | vendored 补丁栈 + 关注 nairo/avicii 发布；必要时直接基于 Filippo 的树 |
| USB gadget 不工作，无调试通道 | 中/阻塞 M1 | 并行准备显示 console 与 pstore；先验证 dwc3/extcon |
| 构建机性能不足（已确认：2C/4T @1.2 GHz） | 高/拖慢迭代 | 云端全量构建（GitHub Actions/云主机）；本机只做刷写与测试 |
| 没有可用的云端构建入口 | 中/阻塞 M1 | 用户创建 GitHub 仓库或用现有云主机；否则退回本机夜间全量编译（慢但可行） |
| 刷机后无法回滚 | 低/严重 | 只动 boot/dtbo/userdata；M0 先演练；官方 ROM 在手；flash_all 必须排除 persist/modemst*；不依赖 EDL |
| 通话/VoLTE 不可用 | 高/影响"日常" | 明确为非 v1 目标；先做数据，通话作为 stretch |

## 8. 工作量与节奏

项目级工程。M0–M1 预计数个周末；M2–M5 以月计，取决于面板/触摸的未知程度与可投入时间。用户负责解锁、刷机与硬件测试；我负责补丁、DTS、构建脚本、日志分析和文档。

## 9. 前提确认

已确认（2026-12-11）：

- **BL 已解锁**，项目可以从 M0 开始。
- **不拆机**：按无 UART 规划，M1 调试依赖 USB gadget。
- **时间充裕**：按项目节奏推进，硬件测试可随时进行。
- **范围接受**：相机/指纹/通话可能最终没有；GPU 加速与充电/电量纳入 v1；蓝牙 stretch。

仍需用户提供：

1. **云端构建入口**：本机没有 git 远程仓库、未安装 gh CLI。需要一个 GitHub 仓库（公共仓库可直接用免费 Actions）或一台可用的云主机；如果选 GitHub，用户需创建仓库并授权推送。
2. 设备版本（内存/存储容量），仅影响根文件系统空间规划。

## 10. 留给实现者

- 具体补丁选择与版本钉定、DTS 细节、面板驱动实现、Nura 设备包结构。
- M1 的 USB gadget 配置与 initramfs 组成。
- 固件提取脚本的细节（官方 ROM payload 解析）。

## 参考资料

- Nura 的 monet 设备页：<https://wiki.postmarketos.org/wiki/Xiaomi_Mi_10_Lite_5G_(xiaomi-monet)>
- SM7250 SoC 系列 v11：<https://lkml.org/lkml/2026/10/29/608>
- SM7250 DPU 显示补丁：<https://lore.kernel.org/all/20261031-dpu-sm7250-v1-0-159f403ec405@brar.si/>
- nairo 主线实践：<https://effeffe.github.io/blog/2026/mainline-linux-moto-g-5g-plus/>
- avicii-mainline（SM7250 内核基底，GPL-2.0）：<https://github.com/lazybrar/avicii-mainline>
- nord-linux（SM7250 + Phosh/刷写布局参考）：<https://github.com/dikeckaan/nord-linux>
- picasso-linux（小米 SM7250 硬件对照，无 LICENSE，仅参考）：<https://github.com/minhtritt1996/picasso-linux>
- Nura AI 政策（不提交 AI 生成贡献）：<https://docs.nura.eco/policies-and-processes/development/ai-policy.html>
- 小米内核源码（vangogh-q-oss）：<https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/vangogh-q-oss>
- 小米设备树源码（vangogh-q-oss，含 `vangogh-sm7250.dtsi`、`dsi-panel-j9-38-0a-0a-fhd-video.dtsi`）：<https://github.com/MiCode/kernel_devicetree/tree/vangogh-q-oss/qcom>
- 主线 FocalTech 触摸绑定（FT8719）：<https://lore.kernel.org/linux-arm-msm/68b05c43-5808-5792-9b57-aeafffe84149@gmail.com/t.atom>
- 官方 ROM 列表：<https://xiaomirom.com/series/vangogh/>
