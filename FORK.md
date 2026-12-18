# dsh-Go · AbelDuan fork

上游：<https://github.com/ccch1mneyyy/dsh-Go>

本仓库只做一件事：**在上游之上叠一组本机（Xiaomi 折叠屏 2608BPX34C / Android 17 / HyperOS 4）的修复**，
并且让上游更新时可以合并，而不是重新打补丁。

| 分支 | 内容 | 当前（2026-12-18 核对） |
| --- | --- | --- |
| `main` | 上游镜像，只同步，不放任何本地修改 | `9238e7d82`（= 上游 `main`）|
| `custom` | 默认分支 = `main` + 本 fork 的修复 | `b28c1ea7c`（§1.1–§1.23；已合并 v2.1.0）|

**上游状态（2026-12-18 核对）**：已合并上游 **v2.1.0**（`main` `9238e7d82`，合并提交 `b28c1ea7c`），`compare/main...custom` = ahead 110 / behind 0。版本号按上游 `2.1.0+12171406` 固定。

> **硬规则（用户 2026-11-26）**：**动任何代码之前先查上游**。先
> `GET /repos/AbelDuan/dsh-Go/compare/<upstream-main>...<custom>` 看 `behind_by`，
> 大于 0 就先跑 sync（§2.1 第 1 步），合并干净之后再叠本地修复。
> 不要在落后的基线上继续改——那样每次合并都要把同一处冲突解第二遍。

> **只在有正式发布版时才同步（用户 2026-12-08）**：判断口径是上游 **Release**——`GET /repos/ccch1mneyyy/dsh-Go/releases/latest`
> 的 tag 与 `app/pubspec.yaml` 的 `version:` 的**主次版本**（`1.7.0`）。上游是滚动开发，`v1.9.2-run.1/2/3` 这类
> **预发布不算发布**，两个 release 之间的普通提交**不追**。做法：先比 `dsh_app` 装着的 `versionName` 与上游 latest
> release，**相同就什么都不做**（连 sync 都不用跑）；出现新版本号才按 §2.1 合并出包。
> 理由：一次几百个提交的合并要花 40 分钟以上，且上游随时还会再推，追 `main` 没有终点。

**本机装机**：`versionCode 12140330` / `versionName 1.9.2`（2026-12-15，含 1.1–1.22 全部修复合并到 1.9.2），
归档 `/sdcard/Download/DSH-Go/builds/dsh-Go/12140330-192/`。
`/sdcard/Download/DSH-Go/builds/dsh-Go/12130122/`。


**2.1.0 构建**：run `50204721247`（2026-12-18 10:10 +08），产物 `/sdcard/Download/DSH-Go/builds/dsh-Go/12171406-210/app-arm64-release.apk`（274 MiB，`d1b9fc88…21a4bb`）；签名 `CN=dsh-go` / `acd9272d…d49908`，`versionCode=12171406` / `versionName=2.1.0`，包名 `io.github.ccch1mneyyy.dsh_app`。
---

## 0. 速查：23 条修复一张表

| # | 症状 | 一句话修法 | 关键文件 · 判定串 |
|---|---|---|---|
| 1.1 | 输入框上方状态条灰闪 | 去掉外层 `AnimatedSwitcher` 交叉淡入淡出 | `composer_strip.dart` · `AnimatedSwitcher(` ×1 |
| 1.2 | 光晕四角在折痕屏上多一块 | 宽度/方角/暗边 8.4 / 14 / 0.63 | `EdgeBeamModel.kt` |
| 1.3 | 折叠换屏后宠物跑到关掉的屏 | immersive 按当前窗口重算 | `PhoneA11yService.kt` · `computeImmersive` ×3 |
| 1.4 | 宠物吸附不到物理边缘、甩不动 | `marginX = 0` + `FLING_PX_PER_S` | `PetOverlay.kt` / `EdgeSnap.kt` |
| 1.5 | 文档与 CI | FORK.md 单点维护，构建只走 dsh-go-ci | `FORK.md` |
| 1.6 | 高 RTT 下连模型一直重试 | DNS 自动选族超时压到 1500 | `proot-dns.mjs` / `rtbuild.py` |
| 1.7 | 直角屏光晕两个角缺 45° | 圆角判定 `r < 0.5` + `uniform float4 radii` | `EdgeBeam.kt` |
| 1.8 | 输入法弹出后宠物被挡 | `liftAsk` 按 `usableArea()` 让位 | `PetOverlay.kt` |
| 1.9 | 锁屏界面还显示宠物 | 气泡/托举判定 + locked 短语 | `OverlayPolicy.kt` |
| 1.10 | 手机壳层：中断阻断、shell 逐条确认 | `RootRelay` + `alwaysAllowEnabled` | `DshService.kt` / `PhoneCore.kt` |
| 1.11 | root 要靠开机模块 | 中继内置进 App | 同上 |
| 1.12 | 每次出包签名不同装不上 | 固定 keystore | `tooling/keys/dsh-go-release.keystore` |
| 1.13 | 宠物挡全屏内容 | 全屏时让位、有结果才回来 | `PetOverlay.kt` · `gap, usableArea()` |
| 1.14 | 光晕太粗太亮 | `WIDTH_DP = 8.4f` 那一组 | `EdgeBeamModel.kt` |
| 1.15 | 看不到别的对话在跑/等你 | 输入框上方任务条 | `tasks_bar.dart` · `DockTaskKind` |
| 1.16 | 任务条把停掉的对话也算进去、顺序乱 | `hasWork` + 顺序跟抽屉走 | `tasks_bar.dart` · `hasWork` |
| 1.17 | 跑任务时偶发整屏白 | `RenderMode=texture` + 刷新率认 TextureView | `AndroidManifest.xml` / `MainActivity.kt` |
| 1.18 | 锁屏后连唤醒都做不到 | `wakesWhileLocked` 白名单 | `PhoneAndroidShell.kt` |
| 1.19 | 熄屏把整轮结束掉 | 两处熄屏 receiver 不再 `stopAll` | `PhoneControl.kt` / `PhoneA11yService.kt` |
| 1.20 | 「另一个对话使用」等 30 秒也放不出来 | 空闲持有者回收 `reclaimIdleMain` | `PhoneTaskSessions.kt` |
| 1.21 | 锁屏仍拒唤醒、多个后台与空白卡片 | `prepareCall` 也放行；`singleTask` 单任务 | `PhoneCore.kt` / `AndroidManifest.xml` |
| 1.22 | 分屏 9:1 时不停重排 | 沿用进窄条前的尺寸并裁切 | `narrow_pane_guard.dart` / `app.dart` |
| 1.23 | 经常说拿不到 root（rsh 中继不可达） | App 内嵌 relay + 30s 重试 | `RootRelay.kt` |

## 1. 改动清单

### 1.1 输入框上方状态条灰闪

- **症状**：输入框上方的状态条在多行轮换（上下文 / API 额度来回切）时，上半部发灰闪一下。
- **根因**：`ComposerStrip` 外层套了 `AnimatedSwitcher`，旧行淡出、新行淡入时两行同时在树里，
  各自带一层 `GlassSurface` 半透明玻璃，两层叠在同一位置就发灰。
- **改动**：`app/lib/ui/plugins/native/composer_strip.dart` —— 去掉外层 `AnimatedSwitcher`，
  直接换行；同一插件自己文字变化的 160ms 淡入（内层 `AnimatedSwitcher`）保留。
- **合并注意**：不变量是「文件里 `AnimatedSwitcher(` 恰好 1 处」。上游若又加一层切换/骨架屏，按同样原则别让两层玻璃重叠。
- **验证**：`grep -c 'AnimatedSwitcher(' composer_strip.dart` 为 1；真机在两个插件行之间来回切，看状态条不再灰闪。

### 1.2 屏幕边缘光效（EdgeBeam）四角与折痕

- **症状 ①**：折叠外屏（1168×1712，系统报 TL 28 / TR 154 / BR 154 / BL 28）左边两个近乎直角的角被画成大圆角，光带浮在玻璃里侧。
- **症状 ②**：光带在四个角上出现指向屏幕中间的「折痕」。
- **根因 ①**：`getRoundedCorner` 四角只取了**最大值**，用一个半径画整圈。
- **根因 ②**：周长坐标按「边」投影（`perimeterAt`），四个角上相邻两条边的投影位置会分岔。
- **改动**：
  - `phone/a11y/EdgeBeamModel.kt`：`EdgeBeamSpec.cornersPx` 返回 `FloatArray(4)`（TL,TR,BR,BL），
    四角各用自己的半径；周长公式 `2(w+h) − 2Σr + πΣr/2`。
  - `phone/a11y/EdgeBeam.kt`：路径用 `Path.addRoundRect(RectF, float[8])`；AGSL 用 `uniform float4 radii`
    按象限取半径算 SDF；位置改成绕屏幕中心的角度场 `perimeter * atan(p.x, -p.y)/(2π)`（顶边中点起顺时针，一圈连续）。
- **合并注意**（易冲突）：判边归类的条件必须是 `h.x - ax < h.y - ay`，**不能**写成 `ax > ay`——
  竖长屏会把右边误判成横边。内屏四角 142 不变。
- **验证**：`EdgeBeamModelTest`（一角为 0、混合半径下周长映射，1801 点误差 0）；真机折起来看外屏左侧两个角、内屏四角。

### 1.3 折叠换屏后桌宠跑到关掉的屏上

- **症状**：展开 / 折叠之后，桌宠出现在已经关掉的那块屏上（看不见），或干脆不出现。
- **根因**：给 overlay 建窗口用的 `WindowManager`/context 被缓存了，换屏后仍指向旧的默认显示。
- **改动**：
  - `pet/PetOverlay.kt`：`onConfigurationChanged` 里把 `appWindowContext` 清空（下次 attach 取新的）；
  - `phone/a11y/PhoneA11yService.kt`：`onConfigurationChanged` 里 `invalidateOverlayWindowContext()`。
- **合并注意**（易冲突）：上游在 `PetOverlay` 里加了 companion float（`dockedRest()` / `EdgeSnap.hug` /
  `tucking`），改这块时**必须基于 `custom` 当前文件**，别拿旧快照整文件覆盖（见 §4）。
- **验证**：展开—折叠来回切换，桌宠与悬浮鲸鱼都在当前屏的正确位置。

### 1.4 桌宠 / 鲸鱼吸附：贴物理边缘、按画面中线分左右、轻甩换边

- **症状 ①**：在摄像头那一侧的边，宠物往里避让，不贴边。
- **症状 ②**：拖到屏幕左半边不贴左、右半边不贴右，分界偏。
- **症状 ③**：要很使劲甩才换到另一边。
- **根因 ①**：`safeArea()` 把 `WindowInsets.Type.displayCutout()` 算进内边距；停靠又额外留了 8dp 横向边距。
- **根因 ②**：左右按**窗口**中心分，宠物包命中框常比画面宽很多，分界偏移。
- **根因 ③**：甩动阈值 1200 px/s。
- **改动**：
  - `pet/PetOverlay.kt`：`safeArea()` 只取 `systemBars()`（不计凹口）；所有停靠调用传 `marginX = 0`；
    companion float 的 `EdgeSnap.hug(..., inset = 0, ...)`（原来是 2dp 内缩）；`onDragEnd` 用
    `centerX = drop.x + (v.body.left + v.body.right) / 2f` 传画面中心。
  - `pet/EdgeSnap.kt`：新增 `sideFor(centerX: Float, area, velocityX)`；`dockFor(...)`、`position(...)`
    增加 `centerX` / `marginX` 参数；`FLING_PX_PER_S` 1200 → **700**。
  - `pet/PetView.kt`：新增 `val body: FramePx`（画面本体，相对 rest 原点）。
- **合并注意**：吸附入口已收拢到 `PetOverlay.dockedRest()`；上游若再改停靠，改那一个函数即可，
  别在调用点各改一遍。
- **验证**：`EdgeSnapTest`（贴边 `marginX=0`、按画面中线分左右、700 算甩动 / 400 不算）；真机拖到摄像头那条边松手。

### 1.5 文档与 CI

- `docs/design/phone-overlay.md`：同步 1.2 / 1.4 的描述（四角各按自己半径、鲸鱼贴边）。
- `.github/workflows/build-fixed-apk.yml`：本仓库自己的构建（见 §3）。
- `.github/workflows/sync-upstream.yml`：把上游 `main` 合进 `custom`（手动 / 每天 03:23）。

### 1.6 高 RTT 网络下"连模型一直重试 / 拉不到模型"

**症状**：只在某条宽带下（同一个路由器 2.4G / 5G 都一样）OpencodeGO 拉模型列表失败、选模型后一直重试；
换蜂窝或别的网络正常；同一把 key 在别处可用，额度也充足。

**根因**：Node 默认 `net.getDefaultAutoSelectFamily() === true`、
`net.getDefaultAutoSelectFamilyAttemptTimeout() === 250`（ms）。`fetch()`（undici）→ `net.connect`
走 happy-eyeballs，**每个候选地址只给 250 ms**，超时即换下一个，全部放弃后连接以 `ETIMEDOUT` 失败
（约 2×250 ms ≈ 520 ms 后返回）。该宽带出口到 opencode.ai（Cloudflare `104.18.10.66` / `104.18.11.66`）
实测 RTT 212–628 ms（5G 318–394 ms），而到国内 `223.5.5.5` 只有 13–17 ms —— RTT 一旦跨过 250 ms，
连接就必然被 Node 自己放弃。拉模型和对话走同一条连接路径，所以两者一起异常；引擎的 `TIMEOUT` 重试
5 次（退避 0.5→8 s）把每次失败放大成"一直重试"。

同网络同 key 15 次 `POST/GET /zen/go/v1/models` 的对照：

| 配置 | 成功 |
| --- | --- |
| 默认（250 ms 窗口） | 6/15、13/15 波动，失败都是 ~520 ms `ETIMEDOUT` |
| `--network-family-autoselection-attempt-timeout=1200/1500/2000` | 15/15 |
| `--no-network-family-autoselection` | 15/15 |
| 挂全局 VPN（TCP 在本地 tun 上握手） | 15/15 |

对照实验排除了网络层：python 直连 TCP 15/15（中位 306 ms）、TLS 握手 8/8、连上后 `/models`
返回完整 49407 字节。

**改了什么**

- `runtime/direct/proot-dns.mjs`：preload 里加
  `net.setDefaultAutoSelectFamilyAttemptTimeout(1500)`。这个文件被 `runtime/lib/rtbuild.py`
  原样铺到 rootfs 的 `/opt/dsh-go/direct/`，而引擎启动行固定带 `--import=/opt/dsh-go/direct/proot-dns.mjs`
  （Direct 引擎走 `DirectLaunch` 的 node wrapper，PRoot 兜底走 `DirectLaunch.prootNodeOptions`），
  所以两种启动方式都会加载它。
- `runtime/lib/rtbuild.py`：non-Direct 的 PRoot 启动模板里，`NODE_OPTIONS` 同时带上
  `--network-family-autoselection-attempt-timeout=1500`，终端里 `dsh` 子进程也跟着受益。
  该值必须和 preload 里的一致（1500）。

**合并时注意**：`runtime/direct/*` 会被放进 rootfs 的 `/opt/dsh-go/direct/`，属于运行时资产，
只有重新构建运行时（`runtime/build-runtime.sh`）才会带上；`build-fixed-apk.yml` 会自己构建运行时，
所以出 APK 不受影响。已经在旧运行时上装过的手机，可以用 `~/.dsh/patches/dsh-go-autoselect/apply.sh`
现打一次。

**怎么验证**：装新 APK 后，在同一条宽带下连续拉几次模型列表，`dsh` 日志里不应再出现
`fetch failed / ETIMEDOUT`（~520 ms 快速失败）；或直接跑
`node -p "require('node:net').getDefaultAutoSelectFamilyAttemptTimeout()"` 在 preload 里应为 1500。

### 1.7 边缘光效：直角屏两个角的 45° 缺一块 / 多一条折痕

**症状**：外屏边缘光效（`EdgeBeam`）绕屏一圈时，两个"直角"角（屏幕上报 28 px 的那两个角）出问题：
先是沿 45° 有一小块三角没被光晕覆盖、露出底下界面色；把角改成方角以后，又变成从角上 45° 延长出来
一条折痕，两侧过渡很不均匀。

**根因**（两件事，都在 8-bit 实测里对上了）：
1. **缺口**：外屏上报 `TL 28 / TR 154 / BR 154 / BL 28`，28 px 是厂商给"直角"的占位值，玻璃其实是方的。
   光带跟着这个圆弧走，圆弧沿 45° 比顶点内缩 `r(√2−1) ≈ 0.414r ≈ 12 px`，这段三角形既不画光、也不在
   玻璃之外 → 露底。实测（竖屏 1168×1712，根 `screencap`）：28 px 的角沿对角线第一颗亮像素在第 9 px，
   154 px 的角在第 45 px —— 正好 0.414r。
2. **折痕**：把半径直接改成 0 能补缺口，但着色用的是"到边界的距离"（`inset`），直角拐角的等值线是 L 形：
   贴两条边最亮，45° 对角线上离边界最远、最暗。半径取 0 后这条 L 一直延伸到顶点，肉眼就是从角上
   斜着伸出的一条暗线（实测 45° 垂直截面上亮度 212 → 163 → 202，一条 2–3 px 的凹线，只在角附近 150 px 内）。

**改了什么**：角仍然画方（补缺口），但**着色**用"光带自身宽度"把方角的距离圆滑掉：

- `EdgeBeamModel.kt`：`EdgeBeamSpec.cornersPx` 把小于一个光带宽（`WIDTH_DP`）的半径按 0 返回 ——
  路径与着色器都吃这个数组，所以两个直角角画到顶点、圆角那两个角一点不动。
- `EdgeBeam.kt` 的 AGSL：`r < 0.5` 时不再用矩形距离，改用两个方向边距的**平滑最小值**
  `inset = min(dx, dy) − w·ln(1 + e^{−|dx−dy|/w})`，`w = 0.7 × 光带宽`（`SOFT_CORNER`）。
  0.7 是"角上灌满的最亮区"和"过渡柔度"的折中：`w` 取 1.0 时光带宽 38.5 px、角上要对角走 26.7 px 才
  开始衰减；取 0.7（26.9 px）后降到 18.7 px，截面二阶差仍只有 0.002（肉眼无折痕）。贴边处与原来完全一致
  （`dx ≪ dy` 时第二项趋于 0），角上则被抬高成圆滑过渡：1 px 级的 L 形折痕没了，顶点仍然是最亮的点，
  而不是最远的点。数值验证（`WIDTH_DP=14`、density 2.75、`w=0.7`）：离角 40 px 的 45° 截面上原本 0.84→0.42→0.84
  的谷，改后是 0.90→0.80→0.90；离角 170 px 以上的剖面与原来差 ≤0.02，直边不受影响。
  实测 45° 截面（离角 85 px）二阶差 52.3 → 4.0，再收到 0.7w 后仍 ≤4。
- `EdgeBeamModelTest.theDisplaysCornerRadiiWinOverTheFallback`：28 的期望改成 0，另加 40（刚好超过一个
  光带宽）仍按圆角，钉住边界。

**合并时注意**：`cornersPx` 的归零阈值和 AGSL 里 `r < 0.5` 的分支是一对 —— 阈值改了，分支条件跟着改。
`EdgeRim.perimeter` 直接吃半径数组，两个直角角归零后周长会略变（5603 → 5628 px），光束速度按周长算，
不需要另外调。

**怎么验证**：控制手机期间用根 `screencap` 截外屏 —— ①沿两个直角角的对角线，第一颗亮像素应 ≤2 px
（原来第 9 px）；②沿 45° 垂直截面扫亮度，不应再有 2–3 px 的凹线。`EdgeBeamModelTest` 全绿。

### 1.8 输入法弹出后宠物被键盘挡住

- **症状**：键盘弹起来盖住宠物下半身；拖到底部时宠物还能停在键盘下面。
- **根因**：`SafeArea` 只减状态栏 / 导航栏，宠物不知道自己下面是键盘 —— 无障碍 overlay 不会被系统重排。
- **改动**：
  - `pet/EdgeSnap.kt`：新增纯函数 `SafeArea.aboveKeyboard(imeTop)`（把可用区底边抬到键盘上沿）与
    `EdgeSnap.aboveIme(at, h, imeTop, margin, floor)`（**只在键盘顶到时**上移，不按比例缩放位置）。
  - `pet/PetOverlay.kt`：`imeTop` 缓存（`IME_REFRESH_MS = 250`）由 `refreshIme()` 读两处来源 ——
    无障碍服务运行中读 `PhoneA11yService.instance.windows` 里 `TYPE_INPUT_METHOD` 的 `bounds.top`
    （悬浮 / 分体键盘取最上沿，和胶囊同一来源），否则 App 自己是焦点窗口时读
    `currentWindowMetrics.windowInsets` 的 `ime` inset；`dockedRest()` 结尾过 `clearOfIme()`；
    拖动、`向一句`、气泡改用 `usableArea()`；键盘高度变化时 `seat()` 把宠物平滑滑到新位置。
  - `phone/a11y/PhoneA11yService.kt`：`TYPE_WINDOWS_CHANGED` 事件里追加 `PetOverlay.onObstaclesChanged()`。
- **语义**：键盘收起后宠物回到原来的 dock（`yFraction` 不变），不记忆「被顶上去」的位置。
- **合并注意**：`refreshIme()` 是唯一读取点，别在别处再读 `windows` 或 inset；`usableArea()` 只用于
  「不许盖键盘」的场景，`safeArea()` 仍是 dock 的基准（这样键盘才只顶、不缩放）。
- **验证**：`EdgeSnapTest.aKeyboardLiftsThePetOnlyWhenItReaches` / `theAreaAboveTheKeyboardIsTheUsableOne`；
  真机在 DSH 或别的 App 里点输入框，宠物上移到键盘上方，收起键盘后回落原位。

### 1.9 锁屏界面还显示宠物

- **症状**：锁屏 / 亮屏未解锁时，宠物仍画在锁屏上（能看见、能点）。
- **根因**：`PetOverlay.interactive()` 把「屏幕亮」与「未锁屏」合成一个布尔，`OverlayMachine.rule()` 在
  `!interactive` 时返回 `PAUSED` —— 只停动画，窗口还在。
- **改动**：
  - `pet/OverlayPolicy.kt`：`OverlayMachine` 新增 `locked` 字段，`rule()` 在 `!interactive` **之前**
    判 `locked` 并返回 `HIDDEN("locked")`（走 `removeWindows()`，窗口真的移除，不是暂停）。
  - `pet/PetOverlay.kt`：`interactive()` 只判 `PowerManager.isInteractive`；新增 `locked()` 读
    `KeyguardManager.isKeyguardLocked`，在 `evaluate()` 里写进 `machine.locked`。
  - 触发链路已有的都复用：`ACTION_SCREEN_OFF / SCREEN_ON / USER_PRESENT` 广播（`screen` receiver）、
    无障碍 `TYPE_WINDOWS_CHANGED`（钥匙锁窗口出现/消失会来）。
- **语义**：熄屏 → `PAUSED`（保持进程、回来快）；锁屏 → `HIDDEN`（不留窗口）。解锁后由广播 + 每 2 s 的
  poll 恢复。
- **合并注意**：不要把 `locked` 合回 `interactive`；`hidden("locked")` 不带 `keepAlive`，锁屏时没必要为宠物留前台服务。
- **验证**：`OverlayMachineTest.theLockScreenTakesThePetAway`；真机按电源锁屏，`dumpsys window windows | grep "DSH 宠物"`
  应为空，解锁后重新出现。

### 1.10 手机壳层：中断不再阻断、内置 root 通道、shell 免确认

- **症状**：①上一次手机任务被中断后，之后每次调用手机工具都返回「上次手机任务中断…请先在手机操控页核对」，必须先点确认才能继续；②想给助手一条真正的 root 命令通道，只能装外部 KSU 模块 `dsh-root-relay`，模块或 `/data/local/tmp` 一被清就断；③`android_shell` 每条命令都要确认。
- **根因**：①`PhoneTaskJournal` 只写不读，遗留记录会让 `refusal()` 一直拦；②root 能力走的是外部中继二进制 + 模块开机脚本，与 App 自己的 `su` 授权无关；③`PhoneAndroidShell` 的免确认只看本任务授权，没看设置里的「始终允许」。
- **改动**：
  - `phone/shell/PhoneTaskJournal.kt`（`dsh_app` 的 phone 包）：发现遗留记录即 `acknowledgeInterrupted()` 自动清除，`status()` 多一个 `autoAcked` 计数；只有存储读写失败才继续报 `STORAGE_MESSAGE`。设置页的确认按钮保留（通常已无事可做）。
  - `phone/shell/ShellRootBackend.kt`：`su -c "CLASSPATH=<apk 路径> exec /system/bin/app_process /system/bin AndroidShellMain"`，把已有 job 协议原样包成 `ShellLink("root")`；`ShellProtocol.validUid` 增 `"root" -> uid == 0`。
  - `AndroidShellController` 的 `BACKENDS` 与 `PhonePlugin.configureAndroidShell` 白名单加 `root`；设置页多一行 **Root (su)**，无需配对，直接 Connect。
  - `PhoneAndroidShell.run` 新增 `autoApprove`，由 `PhoneCore.androidShell` 传设置里的「始终允许」；打开后 `android_shell` 不再逐条确认。
- **验证**：`/proc/<engine pid>/environ` 看 `--import`；真机设置里选 Root (su) → Connect → `android_shell id` 应输出 `uid=0(root)`；上次任务中断后直接调工具应成功。

### 1.11 root 中继内置：装 App + 给 Su 就够了

- **症状**：给 dsh-go 授了 Su，但在 Linux 环境里跑 root 命令仍然失败（`root-relay 不可达`），用户会以为授权没生效。
- **根因**：两件事被混在一起——App 自己的 `su` 通道（`ShellRootBackend`）是通的；助手 bash 用的中继（`~/.dsh/root-relay/rsh` → `127.0.0.1:37121`）却是仓库外的 KSU 模块 + `/data/local/tmp` 二进制，模块被删或 `/data/local/tmp` 被清就没了。
- **改动**：
  - `assets/rootrelay/dsr`：静态编译的 aarch64 中继（713 KB，源码 `AbelDuan/dsh-root-relay`）随 APK 走。
  - `phone/shell/RootRelay.kt`：每个进程跑一次，`su -c` 把 `dsr` 铺到 `/data/local/tmp/dsh-root/`、写 token/端口、`setsid nohup` 起监听，并把 token/port 写回 guest 的 `files/runtime/rootfs/root/.dsh/root-relay/`（`rsh` 读这里）。已在监听且 guest token 在 → 直接跳过；`/data/local/tmp` 被清或 runtime 重装后自动重建。
  - `DshService.onStartCommand` 开头调 `RootRelay.ensure(this)`（引擎起来时中继一起起来）；全程 `runCatching`，失败只记日志，不影响引擎。
- **语义**：不再需要 `/data/adb/modules/dsh-root-relay`；唯一前提是 App 持有 Su 授权。
- **验证**：`rm -rf /data/local/tmp/dsh-root` → 重启 App → `~/.dsh/root-relay/rsh 'id'` 应输出 `uid=0(root)`。

### 1.12 固定签名：每次出包都用同一把 key

- **症状**：CI 出的包 `pm install -r` 报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`（签名不一致），每次都得卸载重装，数据全丢。
- **根因**：`dsh-go-ci` 的 runner 每次生成新的 debug keystore，签名随机。
- **改动**：`tooling/keys/` 存入 `dsh-go-release.keystore`（PKCS12，alias `dshgo`，RSA 4096，`CN=dsh-go`，证书 SHA-256 `acd9272d…d49908`）、`password.txt`、`README.md`；`dsh-go-ci` 的 `build.yml` 优先用仓库内这把 key 写 `app/android/key.properties` 并 `keytool -list` 自检，secrets 只作兜底。
- **注意**：workflow 是 job 级 `working-directory: dsh-Go`，路径必须写成 `$(pwd)/tooling/keys/...`，用 `$GITHUB_WORKSPACE` 会拼错一层。
- **验证**：`java -jar apksigner.jar verify --print-certs app.apk` 的 DN 应为 `CN=dsh-go`。

### 1.13 全屏时让位，有结果或提问才回来

- **症状**：全屏看视频、玩游戏时宠物挡在画面上；第一版判据改完又在桌面、微信里到处消失，只闪一下就没了。
- **根因**：Android 15 起 **edge-to-edge 是默认**，任何应用窗口都从 `0,0` 铺到屏幕边缘，所以「窗口铺满整屏」根本不是全屏信号；另外无障碍窗口列表在界面切换的瞬间会短暂缺少系统栏，单次采样会误判。
- **判据**（三条同时成立才算沉浸）：
  1. 活动 `TYPE_APPLICATION` 窗口等于**某个显示器**的整屏 —— 用 `DisplayManager.displays` 各自 `getRealMetrics`，容差 1 px（折叠屏内外屏尺寸不同，两个都要比）。分屏、小窗、画中画因此被排除。
  2. 没有覆盖顶部的 `TYPE_SYSTEM` 窗口（`top ≤ 1`、宽 = 屏宽、高 ≤ 屏高/8，即状态栏）。桌面 / 微信 / 小红书这类边到边但留着状态栏的界面因此被排除。
  3. 没有 `TYPE_INPUT_METHOD` 窗口 —— 键盘在场说明在聊天，不是沉浸。
- **去抖**：进沉浸要 350 ms 后二次确认才生效（打 `DshA11y: immersive confirmed`），退出立即生效（回来晚了比回来早了更烦）；`onDestroy` 取消待定 Runnable。
- **通道**：`pet/ImmersiveWatch.kt`（进程内 `@Volatile`）→ `PetOverlay.evaluate()` 写 `machine.immersive` → `OverlayPolicy.kt` 的 `rule()`：
  ```kotlin
  val asking = bubble != null || holding          // 不包含 push.calling
  if (immersive && !asking) return hidden("immersive", wakeAt = wakeAt)   // 放在 phoneTask 之前
  ```
  `push.calling` 不能算 `asking`：Dart 会一直保持 `attention/notification` 状态，那样宠物永远回不到后台。
- **验证**：`logcat -d -b all | grep -E "DshPet|immersive"`。桌面应为 `immersive=false whole=true statusBar=true` 且只有 `overlay hidden: app on screen`；全屏播放器应出现 `immersive confirmed` 与 `overlay hidden: immersive`；退出全屏后 `overlay shown` 立刻回来。
  `settings put global policy_control immersive.full=*` 在 Android 17 已失效，别用它造沉浸场景。

### 1.14 边缘光效整体变细、变淡

- **症状**：光晕像镶了一条实线，太粗太实；折叠屏合起来时尤其明显。
- **改动**（`phone/a11y/EdgeBeamModel.kt`）：所有宽度取原值 60%，峰值不透明度取原值 70%。
  下表的“现”列就是代码里的字面量，合并时直接用它们 grep 核对：

  | 代码里的写法 | 现 | 原 | 含义 |
  | --- | --- | --- | --- |
  | `const val WIDTH_DP` | **8.4f** | 14f | 光带整体宽度 |
  | `const val LINE_DP` | **1.8f** | 3f | 常亮细线 |
  | `const val CORE_DP` | **1.5f** | 2.5f | 核心描边 |
  | `const val BLOOM_DP` | **15.6f** | 26f | 外发光扩散 |
  | `Preset.DARK.rim` | **0.63f** | 0.9f | 暗色核心峰值不透明度 |
  | `Preset.DARK.bloom` | **0.42f** | 0.6f | 暗色外发光峰值 |
  | `Preset.LIGHT.rim` | **0.52f** | — | 亮色核心峰值 |
  | `Preset.LIGHT.bloom` | **0.35f** | — | 亮色外发光峰值 |

  注意峰值只存在于 `Preset` 里（`Preset(rim = …, line = …, core = …, bloom = …)`），
  **没有** `CORE_REST` / `BLOOM_REST` 这类单独的常量名，按名字 grep 会空手而归，按数值 grep。

  `SQUARE_BELOW_DP` 故意留在 **14f**：它是 §1.7 的归零阈值，是对着**旧宽度**调出来的，
  跟着 `WIDTH_DP` 一起缩会让外屏两个直角角重新归零失效（28 px 的角不再被当作方角）。
- **同步**：`EdgeBeamModelTest` 的 `assertEquals(14f, EdgeBeamSpec.WIDTH_DP, 0f)` 改成 `8.4f`。
  `theColourFadesInwardToNothingWithinTheReach` 仍成立 —— `reach` 由 `BLOOM / WIDTH` 的**比值**算出，
  两者同比例缩小，比值不变；`DARK.rim` 变小反而更容易满足。
- **验证**：外屏和内屏各看一眼边缘，应是"贴着边框的一点余光"而不是一条线；直角角（外屏左侧两个）
  仍不缺块、不起折痕。装机 versionCode 11261748。

### 1.15 输入框上方的「任务条」：别的对话在跑 / 等你 / 跑完了

- **症状**：抽屉里给会话行打的三种标记（呼吸点 = 正在跑、`待确认`/`待回答` 文字、静点 = 跑完了没看）
  只有拉开抽屉才看得见。别的对话跑完、跑挂或卡在确认上时，屏幕上没有任何提示，只能靠翻抽屉发现。
- **改动**（本 fork 新增，上游没有这块）：
  - `app/lib/ui/chat/dock/tasks_bar.dart`（新）：
    - `DockTaskKind { waiting, running, finished }` + `DockTask`（sessionId、title、kind、updatedAt、pending）；
    - `DockTasks.of(...)` **纯函数**：吃 `sessionsProvider` 的可见行、`pendingInteractionsProvider`、
      `unreadSessionIdsProvider` 和当前会话 id，排除当前会话，按 kind 再按 `updatedAt` 降序排；
      `DockTasks.summary(...)` 出「1 个等你 · 2 个在跑 · 3 个跑完了」（为 0 的段不写）；
    - `TasksBar`：`GlassSurface(tier: chrome)` + `DockRow`，一行高；**只有 1 个任务时点条直接切过去**
      （`openSessionInChat`），多于 1 个时在原地 `ExpandReveal` 展开列表（最多屏高 34% / 224）；
    - `DockTaskRow`：`StatusDot`（warn / busy / idle）+ 标题 + 状态字（`PendingKind.label`、
      `shellCurrentlyRunning`、`shellUnread`）。
  - `app/lib/ui/chat/dock/chat_dock.dart`：新增 `TasksDockSlot`（0 高时不出），`ChatDock` 列里排在
    Todo、Goal 之后（最贴输入框）。
  - `app/lib/ui/chat/chat_screen.dart`：聊天页 `DockStack` 的 cards 里也加 `TasksDockSlot`，位置同上。
  - l10n：`parts/tasks_bar_{zh,en}.arb` 新增 `dockTasksWaiting/Running/Finished`（`{count}` int）与
    `dockTasksUntitled`；`app_zh.arb`（template，带 `@meta`）、`app_en.arb` 与 `lib/l10n/gen/` 三个文件同步手改。
- **合并注意**：块是新的，冲突面只有 `chat_dock.dart` 的 import 与 `ChatDock` 的 children、`chat_screen.dart`
  `DockStack(cards: [...])` 那一段、以及 l10n 三件套。上游若重写 dock（`dock_stack.dart` / `dock_pill.dart`），
  保持三件事：①`TasksDockSlot` 在「有内容才出、空时 0 高」的 `DockSlot` 里；②点条 = 单条跳转 / 多条展开；
  ③行点击走 `openSessionInChat`（不要自己 push 路由，否则返回栈会叠页）。
- **验证**：开两个对话让一个在跑（或等一次审批），回到另一个对话 —— 输入框上方出现「1 个在跑」；点条展开、
  点行切到那个对话；全部空闲时条消失。多个任务时右侧三段细条按 kind 分配宽度。

### 1.16 任务条：引擎中断算未完成，列表只列"有活"的对话，顺序跟抽屉走

- **症状 ①**：某对话在跑时引擎停了（重启 / 崩溃），那一轮被 `turn/end` 以 `interrupted` 关闭。
  会话随后是空闲的：运行点熄了、也没产生新的未读，屏幕上什么都不说，于是一个没跑完的任务看起来像跑完了。
- **症状 ②**：任务条展开后要么只列"需要你"的几项、看不到别的活，要么（第一版）把全部对话都倒出来，长得没法用。
- **症状 ③**：按类型排序时，点一行会让它"跳"到最前面（因为它变成当前），位置在手指底下变，看着像列表自己乱动。
- **现在的口径**：
  - **有活的**：正在跑、被引擎中断（未完成）、**跑完但还没打开过**（未读，2026-12-12 加）。
  - 未读那类的进出：点开它 → 变成灰底「当前」行（仍在条里）；**切到别的对话后才消失**（打开时已标已看，
    是「当前」这一行替它留在列表里）。待确认仍留在抽屉里。
  - **顺序 = 抽屉的顺序**（`sessionsProvider` 本身按 `updatedAt` 降序），不再自己按类型排；点行只换"哪一行被标成当前"，不换位置。
  - **当前对话**：本身有活就在它自然的位置上打灰底；**没有活**（普通空闲对话）时作为**唯一的可增删行**追加在**最下面** ——
    切走之后它自动消失，其它行位置不变。
- **改动**：
  - `state/interrupted_turns_state.dart`（新）：`InterruptedTurns` 读**最近活跃的空闲对话**（≤8 个、7 天内）最近一轮的结局 ——
    `projections` 取切点 → `history(throughSeq, maxMessages: 1)` → `outcomeFromEvents` → `reason.kind == 'interrupted'`。
    读过且 `updatedAt` 未变的行不再读；同一候选清单最多每 45 s 复核一次；读取失败按"没有发言权"处理（不误判为中断）。
  - `ui/chat/dock/tasks_bar.dart`：`DockTasks.of(...)` 单趟遍历 `sessions`（已是抽屉顺序）产出"有活的"行，
    当前对话若没活则记为 `here`、循环结束后追加到末尾；`DockTasks.hasWork(...)` 决定这条要不要出现
    （只有当前对话、没有活时不占高度）；`summary` 与计数细条只统计在跑与已中断；行 `onTap` 对当前行置空。
  - `ui/chat/dock/chat_dock.dart`：`TasksDockSlot` 传 `interruptedTurnsProvider`、按 `hasWork` 决定出现。
  - l10n：`dockTasksInterrupted`（`{count}`）、`dockTasksStopped`、`dockTasksCurrent`。
- **合并注意**：`DockTaskKind` 仍是穷尽 switch 的枚举（`waiting` / `finished` 保留但不产出）；排序保持"不排序"是关键 ——
  一旦恢复按 kind 排，症状 ③ 就回来了。`interrupted_turns_state.dart` 依赖 `notify/chat_alerts.dart` 的 `outcomeFromEvents`
  与 `connection_state.dart` 的 `activeConnectionProvider`。
- **验证**：抽屉里显示过「引擎重启过，本轮已中断」的对话出现在条里「N 个已中断」并带警告色；展开后行序与抽屉一致；
  点一行切过去，只有灰底那行变了，其它行位置不动；当前对话若是普通空闲会话，它停在最下面，切走后消失。

---

### 1.17 运行任务时偶发整屏白（#EBF1FE），关掉窗口才恢复

- **现象**：跑任务期间偶尔整屏淡蓝白，状态栏还在；把 dsh 的窗口移走/切走后恢复。
- **根因（2026-12-12 logcat 实证）**：Flutter 默认用 `FlutterSurfaceView`。`onPause` 时它把 buffer 交回合成器
  （`wm_on_paused_called` → `visibilityChanged false` → `surfaceDestroyed`），返回时再 `surfaceCreated`（这次隔了 10 秒）。
  这期间「最近任务」里的 dsh 卡片只剩窗口自己的底色 —— `NormalTheme` 的 `launch_background_top` = **#EBF1FE**，
  与截图完全一致 —— 看起来就是白屏。
- **修法**：`AndroidManifest.xml` 给 `.MainActivity` 加
  `<meta-data android:name="io.flutter.embedding.android.RenderMode" android:value="texture" />`。
  Flutter 的 `FlutterActivityAndFragmentDelegate.onCreateView` 按 `host.getRenderMode()` 选视图，`texture` 就走
  `FlutterTextureView`；它把内容留在本窗口图层里，快照就有最后那一帧。
- **踩过的坑**：这个 Flutter 版本 `FlutterActivity` **没有**可覆写的 `createFlutterView()` / `shouldCreateFlutterSurfaceView()`
  （编译期 `overrides nothing`，两次构建都挂在这），只有上面这个 meta-data 开关。
- **连带改动**：`MainActivity.applyRefreshRate()` 原来找 `SurfaceView` 投票，改成找 `TextureView`，用
  `Surface(textureView.surfaceTexture).setFrameRate(...)`（用完即 release，不影响纹理）。
- **验证（2026-12-13 01:59 装机 `12130122`）**：home → 最近任务，DSH Go 卡片显示完整对话界面（修前是整片 #EBF1FE）。
- **顺带摸清 `android_shell` 的两条硬限制**：`MAX_COMMAND_BYTES = 2048`、`MAX_TIMEOUT_MS = 60000` —— 传超过 60 秒的
  `timeout_ms` 会直接回 `invalidArguments`（看起来像命令被拦，其实是参数超限）。装 APK 要拆两步：`cat src > /data/local/tmp/x.apk`
  再 `pm install -r -d /data/local/tmp/x.apk`，每步都在 60 秒内。`cp`/`dd` 大文件同样受这条限制，别误判成白名单。

### 1.18 锁屏后连唤醒都做不到（root 有余，闸门不让）

- **现象**：屏幕一熄/一锁，`android_shell` 一律回 `errorCode: locked`，连 `input keyevent 224`（唤醒）都发不出去；
  记忆里写的「自己亮屏解锁」从来没真正生效过。
- **根因（不是权限）**：root 是好的（`uid=0 … u:r:ksu:s0`）。拦在 `PhoneAndroidShell.run` 的第一行——
  `if (locked()) return failure("locked")`，而 `isLocked() = km.isKeyguardLocked || !power.isInteractive`。
  **闸门把开闸的手也挡住了**，形成死锁：要唤醒得先解锁，要解锁得先能发命令。
- **修法（2026-12-13，`9a15983c8`）**：加 `wakesWhileLocked(command)`，只放行完整匹配的这几类：
  `input keyevent 224|82|26`、`wm dismiss-keyguard`、`input swipe x1 y1 x2 y2 [ms]`、`input tap x y`、
  `input text <1–64 位 [0-9A-Za-z#*]>`。整条匹配，带 `;`、管道、重定向或多一个词都不通过；其余命令照旧等解锁。
  `live()` 用同一个判断，否则命令会在启动后被立刻 stop。
- **注意**：`mcp__phone__screen` / `tap` 这类 UI 工具另有自己的锁屏闸门，解锁后自然恢复；`android_shell` 是解锁的入口。

### 1.19 熄屏后本轮直接结束，同一轮里发不出唤醒

- **现象**：连续两次「熄屏 → 想唤醒」都失败，报「你停止了本轮手机操作…下一轮会恢复」（或 ENV 版
  「手机操控被系统中断（熄屏或无障碍断开）」）。§1.18 的白名单因此从来没被真正用上。
- **根因**：`PhoneControl` 收到 `ACTION_SCREEN_OFF` 就 `sessions.stopAll("熄屏", SCREEN_OFF)`，
  把**所有 task 的本轮**结束掉；`PhoneAndroidShell.run` 的 `!tasks.isCurrent(owner)` 于是对同一轮后续命令返回 stopped。
  一轮 = 一次 assistant 回合里的全部工具调用，所以熄屏之后这一轮再也不可能发出唤醒（§1.18 的门已经让开，这道门又关上）。
- **修法（2026-12-13）**：熄屏不再 `stopAll`，只保留 `requestInterrupt`/`finishInterrupt` 这一对（打断后台工作）
  与 `stopSelfChecks()`。安全性由 `locked()` 保证：熄屏后除 §1.18 白名单（唤醒/解锁）外一切照旧判 locked；
  已经在跑的工具由 `live()` 的 `!locked()` 立刻停。
- **收益**：熄屏 → `input keyevent 224` → 上滑 → 输码，**同一轮**能完成，不必等用户回一句话。

### 1.20 「另一个对话使用」是残留租约，不是识别到别人在操作

- **现象**：`android_shell` 反复回「屏幕或应用资源正被另一个对话使用，已等待 30 秒」，连 `id` 都发不出去；
  屏幕上那个会话其实早就「已停止」（2026-12-13，卡了半个多小时）。
- **机制**：主屏是全局租约（`mainHolder`），`acquire()` 等待 30 秒后放弃。持有者按 `settle()` 释放，
  而 `settle` 在 `cleanupFailed` 为真时**永远 return**（要等清理重试成功）→ 一个清理失败的会话就把主屏永久占住。
  这不是「检测到有人操作」，App 没有那种机制；停手只有 USER / SCREEN_OFF / ENVIRONMENT 三种来源。
- **修法（`8adf0d4be`）**：`reclaimIdleMain(task)` —— 持有者快照已不 active、且没有 pending/running/closing/cancelling
  时，直接放掉 `mainHolder`（它自己的清理继续重试，只让出租约）。两处 blocker 判定前都调用。
- **排查要点**：遇到这条提示先看任务条/抽屉里还有哪个会话「正在运行」；那是持有者。真在跑就别抢，是排队；已停止就是这条 bug。

### 1.21 锁屏唤醒的最后一道门，以及多后台 / 空白卡片（2026-12-13）

- **第四道门（真正挡住唤醒的那道）**：`PhoneCore.prepareCall` 里
  `PhoneToolCatalog.ANDROID_SHELL -> { if (env.isLocked()) return failure("locked") }`。
  它在 `PhoneAndroidShell.run` **之前**执行，所以 §1.18 的白名单从来没轮到过 —— 改完 §1.18 / §1.19 / 无障碍那份
  receiver 之后 `input keyevent 224` 依旧回 `locked`，原因就在这。修法：同一套判断
  `if (env.isLocked() && !PhoneAndroidShell.wakesWhileLocked(shell.command))`。
- **多后台 + 空白卡片**：`MainActivity` 原为 `launchMode="singleTop"` + `taskAffinity=""`（空 affinity → 每个桌面
  alias 各自一个任务）。全进程共用一个 `FlutterEngine`（`provideFlutterEngine` + cache），而只有当前 attach 的
  FlutterView 会画，其余任务在最近任务里就是一张纯白卡片。修法：`singleTask` + 默认 affinity（= 应用 id）。
- **实测（装机 `12110132-g4`，15:57）**：`input keyevent 26` → `input keyevent 224`（此前恒 `locked`）→
  `input swipe` → `input text 080808` → `input keyevent 66` → `isKeyguardShowing=false`；
  最近任务里只剩一张 DSH Go 卡，内容完整（不再是白卡）。
- **附带事实**：`am task remove` 在 API 37 已不存在，清残留任务只能靠系统或手动划掉。

### 1.22 分屏 9:1 时 dsh 在「1」里不停重排（2026-12-15）

- **现象**：小米分屏把 dsh 放到占 1 的那一侧，整页重排（侧栏→抽屉、详情变整页）；在 1 与 9 之间拖
  分隔条时不停重排。
- **根因**：HyperOS 的「1」是"应用按完整大小推出屏幕"，但 Flutter 拿到的 `MediaQuery.size` 只有几十 dp
  （竖屏上下分屏是 764×108，横屏左右分屏是 76×1080）。`WindowClass.of` 按 600 / 840 断点判成 compact，
  全仓 171 处 `MediaQuery.sizeOf` / `LayoutBuilder` 跟着重算；拖动时宽度连续变化，每跨一次断点再排一次。
- **修法（两版才走对）**：`app/lib/ui/shell/narrow_pane_guard.dart` 的 `NarrowPaneGuard`，在 `app.dart` 的
  `MaterialApp.builder` 里包住页面。
  - 第一版把窄轴固定成 320×520 —— **错**：320 宽仍是 compact（<600），照样重排；而且只处理了"宽度变窄"，
    竖屏上下分屏是"高度变矮"，条件直接跳过（装机 12150950 实测无效）。
  - 现在：记住**进入窄条前的正常尺寸**（`baseline`，静态字段），窄条里按它排版，`ClipRect` + `OverflowBox`
    裁掉超出部分，并把被压扁那一侧的 `padding / viewPadding / viewInsets` 清零。判定条件是
    `width < 320 || height < 240`（手机横放约 412 dp 高，不触发）。
- **验证（`wm size 300x1672` 模拟窄条，装机 12104400）**：dsh 保留横屏 expanded 布局，只显示顶部一条
  （菜单键 / 标题 / 模型 / 语音 / 新对话 / 详情按钮均在原位），没有切到 compact。恢复 `wm size reset` 后正常。

### 1.23 root 中继经常不可达（「拿不到 root 权限」）（2026-12-17）

- **现象**：`~/.dsh/root-relay/rsh` 经常报「root-relay 不可达（Connection refused）：中继未启动」，
  会话里因此说「拿不到 root 权限」。`/root/.dsh/root-relay/port` = 37121，token 文件在，位置没变。
- **根因（两条都在 `phone/shell/RootRelay.kt`）**：
  1. `ensure()` 用 `attempted.compareAndSet(false, true)` —— 每个 App 进程**只试一次**开始/重启中继；
     一旦这次 `su -c` 起 `dsr` 失败（授权未弹完/超时/被回收），整个进程生命周期都不会再试。
  2. 中继本体是 `su -c 'setsid nohup …/dsr &'` 起的子进程。不少管理器在 `su` 命令退出时会带走
     它的进程组 —— dsr 活不下来（之前也实测过「dsr 不能在被后台化后存活」）。
- **修法**：`RootRelay` 变成**App 进程内自带的 TCP 服务端**（bind 127.0.0.1:37121，协议与 dsr 相同：
  token 行 → `READY` → 每命令一行输出、结束 `__END__ <rc>`），命令用 `su -c` 执行；端口被占时退回原
  `dsr` 启动。bring-up 线程**每 30 秒重试**并把 token/port 写回 guest 的 `~/.dsh/root-relay/`。
- **实测（`12140330-relay`，2026-12-17 08:17 装机）**：`~/.dsh/root-relay/rsh 'id'` → `uid=0(root) … u:r:ksu:s0`；
  `rsh 'echo hello; id -u; getprop ro.build.version.release'` → `hello / 0 / 17`，连续两次调用都通；`android_shell id` 同样 uid=0。
- **保障**：`RootRelay.kt` 是我们新增的文件（上游没有），合并不产生冲突；`FORK-CHECK.sh` 加了三项
  （`startServer`、`RETRY_MS`×2、`DshService.kt` 里的 `RootRelay.ensure` 调用），上游改 `DshService` 时会被抓出来。

## 2. 上游更新后怎么合

1. **不需要再点 Sync fork**：`AbelDuan/dsh-go-ci` 里的 **Sync upstream into custom** 会自己跑
   （每天 03:23，也能手动 Run workflow）。它做三件事：把 fork 的 `main` 快进到上游 `main` → 把上游
   `main` 合进 `custom` → 合并成功就顺手 dispatch 出包任务（`build` 输入传 false 则只合并不出包）。
2. **有冲突时任务失败**，`custom` 一个字节都不动，job summary 里列出冲突文件（`main` 镜像照样更新）；
   下次照下面本地解决。fork 自己的 `sync-upstream.yml` 是历史遗留，**fork 的 Actions 已被禁用，靠不住**。

> `dsh-go-ci` 需要仓库 secret `DSH_GO_PAT`（对 `AbelDuan/dsh-Go` 有 contents:write 的 token）才能推
> `custom`；secret 于 2026-11-25 写入，token 只存在 GitHub 的加密 secret 里。
3. 有冲突时本地解决（`custom` 上原有的修复要留下，冲突几乎总在下面这几个文件）：

```sh
git clone -b custom git@github.com:AbelDuan/dsh-Go.git
cd dsh-Go
git remote add upstream https://github.com/ccch1mneyyy/dsh-Go.git
git fetch upstream && git merge upstream/main
# 解决冲突后
git push origin custom
```

**冲突热点（历史都在这几个文件里）**

| 文件 | 冲突原因 |
| --- | --- |
| `pet/PetOverlay.kt` | 上游活动频繁（companion float、停靠、气泡都在这），本地改的是 `safeArea()`、`dockedRest()`、`onDragEnd` |
| `pet/EdgeSnap.kt` / `EdgeSnapTest.kt` | 本地加了 `centerX` / `marginX` 参数、`sideFor` 重载、阈值 700 |
| `phone/a11y/EdgeBeam*.kt` | 四角半径与角度场周长 |
| `pet/OverlayPolicy.kt` | 本地加了 `locked`、`immersive` 字段与 `rule()` 里的锁屏 / 全屏分支 |
| `phone/a11y/PhoneA11yService.kt` | 本地加了 `refreshImmersive()` / `computeImmersive()`（含 350 ms 去抖）与键盘避让那一行调用 |

**合并时的检查清单**

1. `pet/PetOverlay.kt` 里保留：`safeArea()` 只用 `systemBars()`；`dockedRest()` 的 `marginX = 0` 与 `hug(..., 0, ...)`；
   `onDragEnd` 的 `centerX`；`onConfigurationChanged` 里清空 `appWindowContext`。
2. `EdgeSnap.kt` 里保留：`sideFor(centerX: Float, …)` 重载、`dockFor`/`position` 的 `centerX`/`marginX`、
   `FLING_PX_PER_S = 700f`、`hug` 的 `inset` 语义。
3. `EdgeBeam*` 里保留：`cornersPx` 的 `FloatArray(4)`、角度场周长、`h.x - ax < h.y - ay` 的判边条件、
   `cornersPx` 里"小于一个光带宽的半径归 0"（§1.7），以及 `EdgeBeam.kt` 里 `r < 0.5` 用平滑最小值
   `min(dx,dy) − 0.7w·ln(1+e^{−|dx−dy|/0.7w})` 的那条分支。缺一个：归零但不平滑 → 折痕；平滑但不归零 → 缺口。
   另外观感常量按 §1.14 取值（`WIDTH_DP 8.4f` / `LINE_DP 1.8f` / `CORE_DP 1.5f` / `BLOOM_DP 15.6f` /
   `Preset.DARK.rim 0.63f` / `Preset.DARK.bloom 0.42f`），`SQUARE_BELOW_DP` 保持 `14f` 不跟缩。
   峰值没有独立常量名，只能按数值核对。
4. `pet/OverlayPolicy.kt` 里保留 `locked` 字段、`rule()` 中 `locked → hidden("locked")` 在 `!interactive`
   之前；`PetOverlay` 里保留 `interactive()`（只判屏幕）与 `locked()`（判钥匙锁）分开。
5. `PetOverlay` 的键盘避让：`refreshIme()` 单一来源、`clearOfIme()`/`usableArea()`、
   `onObstaclesChanged()`，以及 `PhoneA11yService` 的 `TYPE_WINDOWS_CHANGED` 里那一行调用。
6. `PhoneA11yService.onConfigurationChanged` 里保留 `invalidateOverlayWindowContext()`。
7. `OverlayPolicy.kt` 的 `locked` → `PetOverlay.locked()`（`KeyguardManager.isKeyguardLocked`）、
   `PetOverlay` 的 `refreshIme()` / `clearOfIme()` / `usableArea()` / `onObstaclesChanged()`、
   `EdgeSnap.aboveKeyboard()`+`aboveIme()`。注意键盘高度取自
   `android.view.accessibility.AccessibilityWindowInfo`（**不是** `android.accessibilityservice`，写错就编译不过）。
8. `composer_strip.dart` 里 `AnimatedSwitcher(` 仍然只有 1 处。
9. `runtime/direct/proot-dns.mjs` 里保留 `net.setDefaultAutoSelectFamilyAttemptTimeout(1500)`（§1.6），
   `runtime/lib/rtbuild.py` 的 `NODE_OPTIONS` 里保留 `--network-family-autoselection-attempt-timeout=1500`。
   上游若重写了这两个文件，按 §1.6 重新加一遍（一行 + 一处环境变量）。
10. `PhoneA11yService` 里保留 `refreshImmersive()` / `computeImmersive()`（三条判据 + 350 ms 去抖 +
    `onDestroy` 取消待定 Runnable），`pet/ImmersiveWatch.kt` 保留，`PetOverlay.evaluate()` 里保留
    `machine.immersive = ImmersiveWatch.immersive`；`OverlayPolicy.kt` 里 `immersive` 字段与
    `rule()` 中 `asking = bubble != null || holding` + `hidden("immersive")`（顺序在 `phoneTask` 之前，
    `calling` 不算 `asking`）。详见 §1.13。
11. 合并后必然要能的编译验证已经内置：`dsh-go-ci` 的 sync 任务合并完成后会 dispatch `build.yml`，
    编译在 Actions 里跑（Kotlin 单测不一定全跑，至少保证能编过）；只改文档不会触发，需要时手动
    Run workflow。

12. **`app/lib/l10n/`（6 语言）永远取上游、再重放我们的 `dockTasks*`**（7 个 key，其中 4 个带 `{count}`）。
    2026-12-17 上游加了 es/ja/ko/ru，现在共 6 个 locale：`parts/tasks_bar_{zh,en,ja,ru,es,ko}.arb`、
    `app_{zh,en,ja,ru,es,ko}.arb`、`gen/app_localizations_{en,zh,es,ja,ko,ru}.dart` 与 `gen/app_localizations.dart`。
    上游从 `lib/l10n/parts/` 用 `tool/l10n_merge.py` 重新生成，key 顺序整体变动，**三方文本合并会把上游的新 key 全丢掉**
    （2026-12-08 实测：合并结果缺 `phoneSkillRole*` / `whaleIsland*`，构建报一堆 `isn't defined for the type 'L10n'`）。
    做法：上游原文 → 在 JSON 末尾 `}` 前插我们的 key（最后一条**不加逗号**）→ 6 个 locale 的 gen 里各补 7 个 getter/method
    （中文/英文用原文，其余语言用本 fork 补的译文），抽象类 `app_localizations.dart` 里 7 个声明必须单独成行
    （2026-12-15 那份把 `String dockTasksWaiting(int count);` 粘在了 `/// **…**` 注释行尾，声明被注释吞掉，
    靠 `generate: true` 构建时重新生成才没报错，这次已修）。新语言若缺 `tasks_bar_<lang>.arb`，`l10n_merge.py` 直接报错。
13. **`app/lib/ui/chat/chat_screen.dart` 也取上游、只补一行** `TasksDockSlot(sessionId: sessionId),`
    （在 `GoalDockSlot(...)` 之后）。
    `chat_dock.dart` 同理：取上游后补回 `TasksDockSlot` 及其 state 导入（`interrupted_turns_state` / `session_attention_state` / `sessions_state`），
    并保留上游新加的 `ui_config` show `UiHideItem, uiHiddenProvider`。上游频繁给 `ChatScreen` 加参数（如 `back`），文本合并会留旧构造函数，
    报 `No named parameter with the name 'back'`。

14. **`AndroidManifest.xml` / `MainActivity.kt`（§1.17）**：`io.flutter.embedding.android.RenderMode=texture`
    那条 meta-data 是白屏修复的全部；上游若重写 activity 段会把它冲掉。`applyRefreshRate()` 整段上游改过两次
    （先加 `WeakReference` 缓存、再加 `cachedMaxMode`），冲突时取上游那份、只把「找 SurfaceView」换成「找 TextureView」。
15. **`phone/PhoneAndroidShell.kt`（§1.18）**：和 `PhoneCore.kt` 一样是每轮热文件。冲突时取上游，重放两处：
    `WAKING` 白名单 + `wakesWhileLocked()`，以及 `run()` 里的 `val waking = …` / `if (locked() && !waking)` / `live()` 共用判断。
16. **`phone/PhoneA11yService.kt` 的熄屏 receiver（§1.19 §1.21）**：上游那份是
    `if (intent.action == ACTION_SCREEN_OFF) stopAll("屏幕关闭了", SCREEN_OFF)`，必须改成只
    `invalidateOverlayWindowContext()`；同一文件还要保住 `computeImmersive` / `invalidateOverlayWindowContext`
    的既有调用（§1.3 / §1.7）。`PhoneControl.kt` 的熄屏那段同理（§1.19）。
17. **`phone/PhoneCore.kt`（§1.21）**：上游每轮都重写这个文件。`ANDROID_SHELL` 分支里那两行
    （`parse` 失败 + `env.isLocked()`）要改成「先 `parse` 拿到 shell，再 `isLocked() && !wakesWhileLocked(shell.command)`」，
    否则锁屏唤醒又被最外层拒掉。冲突时取上游再重放这一处。
18. **`phone/PhoneTaskSessions.kt`（§1.20）**：保住 `reclaimIdleMain()` 与两处 `acquire` 判定前的调用。
20. **`phone/shell/RootRelay.kt`（§1.23）**：App 内嵌 relay 服务端（`startServer`）+ `RETRY_MS` 重试；上游不会改这个文件，
    但 `DshService.kt` 的 `RootRelay.ensure(this)` 调用点要保住（上游重写 `DshService` 易丢）。
19. **`app/lib/app.dart` + `app/lib/ui/shell/narrow_pane_guard.dart`（§1.22）**：`MaterialApp.builder` 里
    `MirroredSideInsets(child: NarrowPaneGuard(child: child!))` 两处（ohos 分支与非 ohos 分支）；新文件
    上游没有，建 tree 时要带。
21. **合并后一律跑 `bash FORK-CHECK.sh`**（39 项，§1.1–§1.23 全覆盖）。全 PASS 再出包；FAIL 的那条按 §1 对应小节修，
    并且**把新增的判定串补进 `FORK-CHECK.sh`**——它和这份文档是同一套事实的两个面。

### 2.0 版本号与包名：与上游发布版逐位一致

- **包名**：`io.github.ccch1mneyyy.dsh_app`，与上游 `namespace`/`applicationId` 相同（上游 `build.gradle.kts`），
  `variantSuffix` 只用在不带后缀的 release 上，所以装机包名就是上游那个。
- **versionName**：取 `pubspec.yaml` 的 `1.8.2`，合并上游时自然同步。
- **versionCode**：上游规则是「构建分钟」= `(year-2026)*1e8 + MMDDhhmm`（`tooling/build_number.py`，
  `build.gradle.kts` 里 `flutter.versionCode.takeIf { it > 1 } ?: buildMinuteVersionCode()`）。
  我们每次构建都比上游晚 → 号必然更大 → **App 内「检查更新」永远认为已是最新**，看不出上游发版。
- **对策**：`tooling/upstream-version.txt` 只放一行数字 = 当前基线 release 的 versionCode（现在 `12110132`，
  来自上游 `update.json` 的 `"version": "1.8.2+12110132"`）。CI 构建时用它作 `--build-number`，
  于是装机版本逐位等于上游发布版。**每次合并上游后要更新这个数字**，否则版本停在上一个基线。
- 上游发新版后：它的 versionCode 更大 → App 会提示更新 → 那就是「该合并了」的信号。

### 2.1 让 AI 合并与出包（本机固定流程）

本机（aarch64 proot）出不了 APK，也没有 github.com 直连；走 API + Actions，口令是「合并上游并出包」。
固定顺序（2026-11-25 按现状重写）：

1. 触发 `AbelDuan/dsh-go-ci` 的 sync：`POST /repos/AbelDuan/dsh-go-ci/actions/workflows/429799995/dispatches`
   （body `{"ref":"main","inputs":{"build":true}}`）。它负责快进 `main` 镜像、合并 `custom`、dispatch 构建。
   想先看差异再动：`GET /repos/AbelDuan/dsh-Go/compare/<upstream-main-sha>...<custom-sha>`，`behind_by > 0`
   就是落后的提交数。
2. 合并冲突时（sync 任务失败）：用 API 读两侧文件、按 §2 清单解决，`POST /git/trees` + `/git/commits`
   推回 `custom`（tree entry 的 `type` 必须写 `blob`，写 `file` 会 500）；推完再手动 dispatch `build.yml`。
3. 构建在 `AbelDuan/dsh-go-ci` 的 `build.yml`（id 429765289）跑，约 25–30 分钟；产物是 artifact
   `dsh-go-arm64`（约 227 MB，zip 里就一个 `app-arm64-release.apk`）。
4. 取产物（本机实测 ~1 MB/s）：先带 PAT 请求
   `GET /repos/AbelDuan/dsh-go-ci/actions/artifacts/<ID>/zip` 并**禁止跟随重定向**拿到 `Location`，
   再用**不带** Authorization 的请求 GET 那个 Azure 地址（带 token 会 401）。
5. 装机：`cp` 到 `/data/local/tmp/dshgo.apk` → `pm install -r -d /data/local/tmp/dshgo.apk` →
   删临时文件（system_server 读不了 `/sdcard` 的 fuse）。App 进程会被杀一次，重开生效。
6. 装机后自查：`dumpsys package io.github.ccch1mneyyy.dsh_app | grep versionCode`；
   `files/runtime/rootfs/opt/dsh-go/direct/proot-dns.mjs` 里应有 `1500`。

---

## 3. 逐文件改动索引（合并时按这张表重放）

`FORK-CHECK.sh` 就是按这张表逐条比对的：`bash FORK-CHECK.sh` 读 `custom` 分支（加 `--local` 查工作树），
全 PASS 才出包。`期望` 是该串在文件里应出现的次数；写 `0` 的，意思是上游那行必须已经被我们删掉。

| 分组 | 文件 | 判定串 | 期望 | 说明 |
|---|---|---|---|---|
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `app/lib/ui/plugins/native/composer_strip.dart` | `AnimatedSwitcher(` | 1 | composer_strip 只有一个 AnimatedSwitcher |
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `$A/phone/a11y/EdgeBeamModel.kt` | `WIDTH_DP = 8.4f` | 1 | beam 宽度 8.4 |
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `$A/phone/a11y/EdgeBeamModel.kt` | `SQUARE_BELOW_DP = 14f` | 1 | beam 方角 14 |
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `$A/phone/a11y/EdgeBeamModel.kt` | `rim = 0.63f` | 1 | beam 暗色 rim 0.63 |
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `$A/phone/a11y/EdgeBeam.kt` | `uniform float4 radii` | 1 | beam 四角半径 |
| 状态条 / 光晕（§1.6 §1.12 §1.13） | `$A/phone/a11y/EdgeBeam.kt` | `r < 0.5` | 1 | beam 圆角判定 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/phone/a11y/PhoneA11yService.kt` | `computeImmersive` | 3 | immersive 计算 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/phone/a11y/PhoneA11yService.kt` | `invalidateOverlayWindowContext` | 5 | 窗口上下文失效 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/OverlayPolicy.kt` | `val asking = bubble != null || holding` | 1 | 气泡/托举判定 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/OverlayPolicy.kt` | `"locked"` | 1 | 锁屏短语 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/PetOverlay.kt` | `marginX = 0` | 5 | 吸附 marginX=0 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/PetOverlay.kt` | `gap, usableArea()` | 1 | liftAsk 用 usableArea |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/EdgeSnap.kt` | `FLING_PX_PER_S` | - | 甩动阈值 |
| 宠物（§1.2 §1.4 §1.8 §1.9 §1.14） | `$A/pet/EdgeSnap.kt` | `aboveIme` | - | 键盘上方 |
| 高 RTT（§1.15） | `runtime/direct/proot-dns.mjs` | `setDefaultAutoSelectFamilyAttemptTimeout(1500)` | 1 | proot-dns 1500 |
| 高 RTT（§1.15） | `runtime/lib/rtbuild.py` | `network-family-autoselection-attempt-timeout=1500` | 1 | rtbuild 1500 |
| 任务条（§1.16） | `app/lib/ui/chat/dock/tasks_bar.dart` | `DockTaskKind` | - | DockTaskKind |
| 任务条（§1.16） | `app/lib/ui/chat/dock/tasks_bar.dart` | `hasWork` | - | hasWork |
| 任务条（§1.16） | `app/lib/ui/chat/dock/chat_dock.dart` | `TasksDockSlot` | - | TasksDockSlot 在位 |
| 任务条（§1.16） | `app/lib/ui/chat/chat_screen.dart` | `TasksDockSlot(sessionId: sessionId)` | 1 | chat_screen 插槽 |
| 任务条（§1.16） | `app/lib/l10n/gen/app_localizations.dart` | `dockTasksCurrent` | - | l10n dockTasks key |
| 任务条（§1.16） | `app/lib/state/interrupted_turns_state.dart` | `outcomeFromEvents` | - | 中断读取 |
| 白屏（§1.17） | `app/android/app/src/main/AndroidManifest.xml` | `io.flutter.embedding.android.RenderMode` | 1 | RenderMode=texture |
| 白屏（§1.17） | `app/android/app/src/main/AndroidManifest.xml` | `android:value="texture"` | 1 | texture 值 |
| 白屏（§1.17） | `$A/MainActivity.kt` | `flutterTextureView` | - | refreshRate 认 TextureView |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneAndroidShell.kt` | `wakesWhileLocked` | 2 | wakesWhileLocked |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneAndroidShell.kt` | `if (locked() && !waking)` | 1 | run 放行白名单 |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneCore.kt` | `wakesWhileLocked` | 1 | prepareCall 放行唤醒 |
| 锁屏唤醒（§1.18 §1.21） | `app/android/app/src/main/AndroidManifest.xml` | `android:launchMode="singleTask"` | 1 | 单任务 |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/a11y/PhoneA11yService.kt` | `SCREEN_OFF) stopAll` | 0 | 无障碍服务不再 stopAll |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneControl.kt` | `stopAll("熄屏"` | 0 | PhoneControl 不再 stopAll |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneAndroidShell.kt` | `wakesWhileLocked` | 2 | wakesWhileLocked |
| 锁屏唤醒（§1.18 §1.21） | `$A/phone/PhoneAndroidShell.kt` | `if (locked() && !waking)` | 1 | gate 放行白名单 |
| 空闲持有者回收（§1.20） | `$A/phone/PhoneTaskSessions.kt` | `reclaimIdleMain` | 3 | reclaimIdleMain（定义+两处调用） |
| root 通道 / 始终允许（§1.10 §1.11） | `$A/runtime/DshService.kt` | `RootRelay` | - | RootRelay 引用 |
| root 通道 / 始终允许（§1.10 §1.11） | `$A/phone/PhoneCore.kt` | `{ env.policies().alwaysAllowEnabled }` | 1 | shell 传 alwaysAllow |
| root 通道 / 始终允许（§1.10 §1.11） | `$A/phone/PhoneTaskJournal.kt` | `autoAcked` | - | autoAcked 计数 |

**grep 覆盖不到、合并时同样要核对的**：

- `tooling/keys/dsh-go-release.keystore`（alias `dshgo`，`CN=dsh-go`）—— 上游不会带，别让 CI 换新 key 出包；
- `tooling/upstream-version.txt`（一行数字 = 基线 release 的 versionCode）—— 每次合并上游后更新；
- `app/lib/ui/shell/narrow_pane_guard.dart` —— 上游没有这个文件，建 tree 时要带上；
- `dsh-go-ci` 仓库 `build.yml` 的 `--build-number` 段 —— 它不在 fork 里，改的是 CI 仓库。


## 4. 出 APK

> **2026-11-25 起：本仓库（fork）的 Actions 被 GitHub 禁用**，`workflow_dispatch` 返回
> `422 Actions has been disabled for this repository`，push 也不再产生任何 run。
> 起因是某次 push 里带了 `.github/workflows/` 的改动（哪怕只加一行注释）——fork 的 workflow
> 一变，GitHub 就要仓库所有者到网页上重新批准。`/actions/permissions` 仍显示 `enabled: true`、
> workflow `state: active`，`PUT .../workflows/{id}/enable` 返回 204 也不解除，只能网页点一次。
> **日常构建改走独立仓库 [`AbelDuan/dsh-go-ci`](https://github.com/AbelDuan/dsh-go-ci)**
> （普通仓库、非 fork、Actions 正常）：它 clone `AbelDuan/dsh-Go@custom` 后跑和下面完全相同的
> 步骤，产物是 artifact `dsh-go-arm64`。教训：**不要为了触发构建去改 fork 里的 workflow 文件。**

本仓库自己的 workflow（网页批准后仍可用）：

Actions → **Build fixed APK** → Run workflow（推 `custom` 也会自动跑；workflow 名在 Actions 列表里可能显示为 **CI**）。

- 产物：release [`strip-fix`](https://github.com/AbelDuan/dsh-Go/releases/tag/strip-fix) 的 `app-arm64-release.apk`，
  以及 run 页的 `dsh-go-arm64-strip-fix` artifact。
- 构建参数：`tooling/build-apk.sh -f arm64 --no-companion --no-star`。
  **`--no-companion`**：仓库里没有授权的桌宠素材包，装出来没有桌宠，其余功能不变。
> **2026-11-25 起签名固定**：`tooling/keys/dsh-go-release.keystore`（alias `dshgo`，`CN=dsh-go`）
> 已入库，`dsh-go-ci` 的 `build.yml` 优先用它写 `app/android/key.properties` 并 `keytool -list` 自检。
> 出包证书恒为 `SHA-256 acd9272d…d49908`，`pm install -r` 直接覆盖，**不需要卸载**。
> secrets（`KEYSTORE_B64` / `KEYSTORE_PASSWORD` / `KEY_ALIAS` / `KEY_PASSWORD`）只作兜底。
> 换 key 会让已装机器装不上（除非系统能跨签名覆盖），所以这把 key 不要丢、不要换。
- CI 环境注意（Linux runner）：SDK 装到 `$HOME/android-sdk`（runner 镜像里的 SDK 不可写）；
  `tawcroot` 要求 NDK **28.2.13676358**，直接用 google 的 `android-ndk-r28c-linux.zip`（`sdkmanager` 装出来的缺 `source.properties`）。

**装机（本机）**

```sh
cp app-arm64-release.apk /data/local/tmp/dshgo.apk   # system_server 读不了 /sdcard（fuse avc）
pm install -r -d /data/local/tmp/dshgo.apk
rm -f /data/local/tmp/dshgo.apk
```

---

## 5. 别用旧快照改文件

本机 `/root/workspace/dsh-Go` 是 2026-11-23 的快照，**比上游旧**。
2026-11-24 用这个快照整文件推送，静默回退了上游对 `PhoneA11yService.companionScreenSample` 的改动，
CI 报 `CompanionScreenBridge.kt:118 Too many arguments`。

改文件的正确做法：用 GitHub contents API 取 `custom` 上的**当前**文件 → 在上面改 → 整文件提交，
提交后核对 commit 的 additions / deletions 是不是只包含自己的改动。

## 6. 合并历史

| 时间 | 上游 | 结果 |
| --- | --- | --- |
| 2026-12-18 | `9238e7d82`（v2.1.0） | 合并提交 `b28c1ea7c`。双方都改过的 blob 10 个：8 个 clean 三方合并（PetOverlay / app.dart / rtbuild.py / l10n en+zh 五件）；冲突 2 个：`chat_screen.dart` 取上游 + `TasksDockSlot`，`chat_dock.dart` 取上游 import + 本 fork 的 state import 与任务条。l10n 按 §2.12 取上游并把 `dockTasks*` 重放到 6 个 locale（新增 `tasks_bar_{es,ja,ko,ru}.arb` 与对应译文），并修好 gen 抽象类里被注释吞掉的 7 个声明。`FORK-CHECK.sh` 的 `startServer` 预期从 1 改为 2（定义+调用）。`upstream-version.txt` → `12171406`。构建 run `50204721247` 成功（APK 286,609,966 B，sha256 `d1b9fc88…21a4bb`，已验签 CN=dsh-go）。 |
| 2026-12-11 | `4fe7b2d28`（54 提交，`v1.8.2`） | 合并提交 `580894ce8`。冲突 1 处：`PhoneCore.kt`（上游每轮重写；**该文件是 CRLF**，字面量替换会 miss，得用正则补 `{ env.policies().alwaysAllowEnabled }`）；`chat_screen.dart` 与 l10n 五件按 §2.12/13 从上游重建；上游删了 `docs/design/phone-overlay.md`，接受删除。同一次提交里给任务条加了「跑完没看」（`finished`）。12-12 00:18 装机 `12112358` / 1.8.2 |
| 2026-12-10 | `ffc7dfa8c`（13 提交，`v1.8.1`） | 合并提交 `0b232cb8d`，**无冲突**（上游这轮只动伙伴小屋/鲸屿/媒体，没碰 phone 层）；合并后复核 16 条不变量全在。首次构建撞 Maven Central **429**，重跑通过；17:49 装机 `12101720` / 1.8.1 |
| 2026-12-08 | `c45a8456e`（**493 提交**，1.6.x → 1.7.0） | 合并提交 `77dad43c3`，冲突 6 处全在 phone 层：`PhoneCore.kt`（上游重写，取 theirs + 补回 `{ env.policies().alwaysAllowEnabled }` 实参）、`PhoneTaskJournal.kt`（theirs 的 `corrupt` state + 我们的 `autoAcked`）、`PhoneA11yService.kt`（theirs 结构 + 我们的 `onObstaclesChanged()` / `refreshImmersive()`）、`PhoneGuest.kt`（用上游 `task`/`run` 说法，保留 root 与「始终允许」）、`DshService.kt`（两个 import 都留）、`PhoneTaskSessionsTest.kt`（我们的中断测试 + 上游 corrupt 测试）。另外 l10n 五件与 `chat_screen.dart` 需要**取上游再重放**（两次构建失败的原因，见 §2 第 12–13 条）；2026-12-08 11:54 装机 `12081134`；随后上游又推 2 个提交（`10f09d474` / `97eb1c744`，伙伴小屋 + 鲸屿），再合一次（`586117c03`，无冲突），15:10 装机 `12081446`（首次构建撞 Maven Central 429，重跑通过）|
| 2026-12-01 | `6d28ce32c`（97 提交，`release: 1.6.1`） | 合并提交 `de25d3586`，冲突 1 处：`pet/PetOverlay.kt` 的 `liftAsk`（上游用 `gap` + `safeArea()`，我们用 `ctx.dp(8f)` + `usableArea()`）→ 取上游 `gap` + 我们 `usableArea()`（否则 §1.8 键盘避让失效）；`OverlayPolicy` / l10n 三件 / `chat_screen` / `android_shell_page` 自动合并。合并后复核 16 条不变量全在；2026-12-01 17:40 装机 `12011707` / 1.6.1 |
| 2026-11-27 | `3b9fbbbb5`（`release: 1.4.1`） | 合并提交 `c2f0f9f82`，**无冲突**；合并后复核 15 条不变量全部在（含 §1.15 任务条：`tasks_bar.dart`、`chat_dock.dart` 的 `TasksDockSlot`、`chat_screen.dart` 的 cards 行、l10n 四个 key 与 gen 三文件）；2026-11-28 10:51 装机 `11272054` / 1.4.1 |
| 2026-11-26 | `dc2874fbb`（7 提交 / 47 文件） | 合并提交 `89023f5ba`，**无冲突**；合并后按 §2 清单逐条 grep 复核：`composer_strip.dart` 仍是 1 个 `AnimatedSwitcher(`、`EdgeBeamModel.kt` 的 8.4/14/1.8 + `DARK.rim 0.63` 在、`EdgeBeam.kt` 的 `float4 radii` 与 `r < 0.5` 在、`computeImmersive`/`refreshImmersive`/`invalidateOverlayWindowContext` 在、`OverlayPolicy` 的 `immersive`/`"locked"`/`asking` 在、`proot-dns.mjs` 与 `rtbuild.py` 的 1500 在 |
| 2026-11-26 | 无（本 fork 自身） | `1.14` 边缘光效整体变细变淡（宽度 60%、峰值 70%，归零阈值不动）；装机 `11261748` |
| 2026-11-26 | 无（本 fork 自身） | `1.13` 宠物全屏让位（edge-to-edge 下用「整屏 + 状态栏消失 + 无键盘」判沉浸，350 ms 去抖）；装机 `11261701` |
| 2026-11-25 | 无（本 fork 自身） | `1.10` 手机壳层三项（中断自动解除 / 内置 root shell / shell 尊重「始终允许」）、`1.11` root 中继内置进 APK、`1.12` 固定签名入库；装机 `11260045`（1.4.0） |
| 2026-11-25 | `d73c679c3`（175 提交 / 165 文件） | 合并：`OverlayPolicy.kt`、`PetOverlay.kt`、`PhoneA11yService.kt` 三方合并**无冲突**（本 fork 对这三个文件的改动与上游不在同一处）；`EdgeSnap.kt`、`PetView.kt`、`EdgeBeam*`、`composer_strip.dart` 上游未动，直接用 `custom` 版本。合并后新增 §1.8 键盘避让与 §1.9 锁屏不显示 |
| 2026-11-24 | `db9452d9` | fork 建立，`custom` = 上游 + 修复提交（`ba37627` 起） |
| 2026-11-24 | `5ac52c368`（75+1 提交，146 个文件） | 合并提交 `a7a3593b8`；冲突 3 处，全在 `pet/PetOverlay.kt`（`onDragEnd` / `onDragCancel` / `askFresh`）：按上游新增的 `dockedRest()` 与 companion float 分支保留双方改动；`EdgeSnap.kt`、`EdgeSnapTest.kt` 三方合并无冲突 |
| 2026-12-15 | 1.9.2（45 提交 / 300 文件） | 合并 `51ce08b5e`（23 个双方都改过的文件逐个三方合并：PhoneControl 熄屏段重放、PetOverlay 把 marginX=0 / clearOfIme / centerX 重放到上游 edgeRest+tucked 结构、tests 与 PhoneTaskJournal 取上游（上游自己实现了旧进程记录不再阻断）、chat_dock 同时保留 TimelineDockSlot 与 TasksDockSlot）。后续修 `ff57a98a5`（FORK-CHECK 预期：marginX 4、删 autoAcked；upstream-version 12140330）、`fb11af7c9`（rtbuild.py / proot-dns.mjs 取上游再重放 1500）、`4a478b351`（PhoneControl 多一个 `}`）。构建 `49462385028` 成功（APK 281 MB）；2026-12-15 12:51:57 装机 `12140330` / `1.9.2`，启动正常 |

## 7. 本机补丁备份

`~/.dsh/patches/dsh-go/` 下留了补丁版和说明（`strip-no-crossfade.patch` 等），
上游结构变化导致 merge 特别麻烦时可以直接 `git apply -3`。

`~/.dsh/patches/dsh-go/README.md` 是本文档的同步副本，改完 FORK.md 记得覆盖它。
签名材料在 `~/.dsh/keys/`（`dsh-go-release.keystore` + `dsh-go-release.txt`），
另有一份带 `apksigner.jar` 的副本在 `/sdcard/Download/DSH-Go/backups/dsh-go-signing/`。

出包与装机（本机 aarch64 proot 出不了 APK，必须走 `AbelDuan/dsh-go-ci`）：

```sh
# 1) 触发：Actions → build → Run workflow（或 push 到 custom 的 app/**、runtime/**、tooling/** 自动触发）
# 2) 取 artifact（api.github.com 直连可用，curl 不存在则用 python urllib 流式下载）
# 3) 校验签名，必须还是那把 key
java -jar apksigner.jar verify --print-certs app-arm64-release.apk   # DN: CN=dsh-go
# 4) 装机：system_server 读不了 /sdcard（fuse avc），先落到 /data/local/tmp
cp app-arm64-release.apk /data/local/tmp/dshgo.apk && pm install -r -d /data/local/tmp/dshgo.apk
```

注意：`android_shell` 工具对带 APK 路径的 `pm install` 一律返回 `invalidArguments`，装机要走
`~/.dsh/root-relay/rsh`。

