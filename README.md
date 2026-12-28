# 拾光海獭 · Otterly Clean

原生 iOS（SwiftUI + SpriteKit，iOS 15+，竖屏 iPhone）海洋清理收纳休闲游戏。零第三方 SDK、零联网请求、中英双语。

## 目录结构

```
otterly-clean/
├── project.yml                     # XcodeGen 工程描述（工程文件由此生成，不手改 .xcodeproj）
├── OtterlyClean/
│   ├── App/                        # 入口、路由
│   ├── Core/                       # 纯逻辑：模型、关卡目录、游戏引擎、存档、StoreKit 2、会话
│   ├── Scenes/                     # SpriteKit：方块美术绘制、玩法场景（拖拽、回收船、垃圾桶）
│   ├── Views/                      # SwiftUI：主页、海域名录、游戏 HUD、结算卡、图鉴、小铺、设置
│   └── Resources/                  # Assets.xcassets、Info.plist（生成）、OtterlyClean.storekit
├── OtterlyCleanTests/              # 引擎单元测试（XCTest）
├── Docs/
│   ├── ART_STYLE_GUIDE.md          # 已锁定的美术风格指南（色板 / 切面 / 光源 / 脸部规则）
│   └── art/                        # 定稿参考图与 UI 示意图
└── .github/workflows/ios-ci.yml    # 云端验证：macOS 跑 xcodegen → 单测 → 模拟器截图
```

## 本地运行（需要一台 Mac，仅开发用；发布不要求你有真机）

```bash
brew install xcodegen
cd otterly-clean
xcodegen generate
open OtterlyClean.xcodeproj        # 选择 iPhone 模拟器运行（Scheme 已绑定 .storekit 配置）
```

命令行跑单测：

```bash
xcodebuild test -project OtterlyClean.xcodeproj -scheme OtterlyClean \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

## 云端验证（无需 Mac）

把本目录推到 GitHub 后，`.github/workflows/ios-ci.yml` 会在 `macos-26-intel` runner 上自动执行：
`brew install xcodegen` → `xcodegen generate` → `xcodebuild test`（单元测试）→ 启动模拟器安装并以简体中文启动截图（主页 `screenshots/home.png`；再用调试参数 `-otterlyAutostartLevel L-<章节>-1` 分别直进 4 个海域的关卡截 `screenshots/gameplay-L-1-1.png` ~ `gameplay-L-4-1.png`，并用 `-otterlyAutostartLevel L-ENDLESS` 直进无尽模式截 `screenshots/gameplay-L-ENDLESS.png`；用 `-otterlyAutostartRoute shop` 直进外观小铺截 `screenshots/shop.png`）→ 作为 `ios-ci-artifacts` 上传（`screenshots/`、`build.log`、`app.log`）。
> 调试启动参数仅在 DEBUG 构建生效（`App/RootView.swift`）。`simctl launch` 不会套用 StoreKit 配置，所以 CI 里的小铺截图只验证布局与造型卡，商品价格显示为“暂不可用”；在 Xcode 运行或 TestFlight 中价格由 StoreKit 正常读取。
>
> 同一次运行还会额外编译一份未签名 iPhone 设备包，作为 `otterlyclean-unsigned-ipa` 产物上传（见下一节）。

## 侧载到 iPhone 体验（无需开发者账号）

`otterlyclean-unsigned-ipa` 产物内含 `otterlyclean-trial-unsigned.ipa` 与 `device-build.log`。这是 **Debug 试玩构建**，可用免费 Apple ID 自签名安装到自己的 iPhone：

1. 打开仓库 Actions 页最近一次成功的运行，下载 `otterlyclean-unsigned-ipa` 并解压出 `otterlyclean-trial-unsigned.ipa`。
2. Windows 电脑安装 [Sideloadly](https://sideloadly.io/)，并按提示装好 Apple Devices（Microsoft Store）或 iTunes（Apple 官网版）提供 iPhone 驱动；用数据线连接 iPhone，解锁并点“信任此电脑”。
3. 把 `.ipa` 拖进 Sideloadly，填入自己的 Apple ID（免费账号即可），点 Start，按提示完成密码与双重认证。若提示 Bundle ID 不可用，可在 Sideloadly 高级选项里改成唯一 ID（如 `com.otterlyclean.trial`）。
4. 首次安装后若提示未受信任的开发者，到 iPhone「设置 → 通用 → VPN 与设备管理」信任对应证书即可打开。iOS 16 及以上系统还需在「设置 → 隐私与安全性 → 开发者模式」打开开发者模式并重启；iOS 15 老机型（如 iPhone 6s / 7）没有开发者模式，只需信任证书这一步。
5. 免费 Apple ID 限制：签名 7 天过期（过期后重新侧载即可）；最多同时安装 3 个自签名 App；不加载 App Store 商品（小铺按钮显示“暂不可用”，不会产生扣费）。

免内购体验全部内容：侧载包为 Debug 构建，在游戏内「设置 → 解锁全部内容（调试）」打开开关，即可体验完整版 4 章海域、无尽模式与全部 4 款阿拾造型；关闭开关即可回到免费用户的锁定状态。侧载包在商品不可用（免费账号或中国大陆商店）时，外观小铺的购买按钮会变为「模拟购买（调试）」，点击即可模拟购买完整版 / 皮肤包 / 打赏，并触发与真实购买一致的解锁与提示；「设置 → 重置虚拟购买」可清空模拟购买记录。以上调试能力均只存在于 DEBUG 构建，不会编入 App Store 的 Release 包。

## 内购（StoreKit 2）

| 商品 ID | 类型 | 说明 |
|---|---|---|
| `com.otterlyclean.full.unlock` | 非消耗型 | 完整版：解锁全部 4 章 + 无尽模式 + 全部阿拾造型（建议价 $2.99 / ¥18） |
| `com.otterlyclean.skins.bundle` | 非消耗型 | 外观皮肤包：解锁小红围巾、贝壳吊坠、雪团毛色三款造型（建议价 $1.99 / ¥12） |
| `com.otterlyclean.tip.small` / `.medium` / `.large` | 消耗型 | 打赏小费（$0.99 / $2.99 / $9.99） |

- 价格一律从 StoreKit `Product.displayPrice` 读取，不写死。
- 权益规则集中在纯逻辑 `StoreRules`（`Core/StoreManager.swift`）：只有非消耗型商品计入持久权益；完整版包含皮肤包；小费不解锁任何内容；`Transaction.currentEntitlements` 会过滤掉消耗型商品与已撤销交易。
- 中国大陆区商店（`Storefront.countryCode == "CHN"`）自动隐藏内购入口（版号要求），其余地区正常售卖。
- 上架前需在 App Store Connect 创建同名商品、签署付费 App 协议、填写银行与税务；CI 上传 TestFlight 时把 App Store Connect API Key 放进 GitHub Secrets（不要发在聊天里）。

## 当前里程碑（M1 + M2 + M3）包含

- 可编译运行的 MVP：主页 → 海域名录（4 海域 × 9 关，第 1 章免费）→ 玩法（拖拽垃圾分类、三桶容量、回收船、连击倍率、区域净化、生态误伤扣分、渔网技能、三星结算）→ 图鉴 / 小铺 / 设置。
- 游戏内容数据：36 关（4 章 × 8 关 + 1 个大扫除）、8 种垃圾、12 种图鉴生物、4 种玩法标签（限时清港 / 营救海龟 / 珊瑚复苏 / 生态无伤）。
- **M2 美术**：1024×1024 App 图标；4 张海域背景图（浅滩 / 珊瑚湾 / 海藻林 / 极地冰海）已接入 `GameScene`，未注册图片时自动回退到程序化背景。
- **M2 音效**：纯 Swift 程序化合成 10 种音效（`Core/SoundSynth.swift` + `Core/SoundEngine.swift`）+ 触感反馈（`Core/Haptics.swift`），已挂接到拾取、放对、放错、桶满、区域净化、回收船、生态误伤、渔网、胜利、失败事件；设置里的静音开关同时关闭音效与触感。
- **M3 皮肤包**（`Core/SkinCatalog.swift`）：4 款阿拾造型——原色阿拾（免费）、小红围巾、贝壳吊坠、雪团毛色；主页吉祥物（SwiftUI Canvas）与局内海獭（SpriteKit）共用同一调色板与配饰几何，外观小铺可预览并一键换上；所有权由 StoreKit 权益（皮肤包或完整版）决定，未解锁时锁定展示，权益失效时自动回退原色。
- **M3 无尽模式**（`LevelCatalog.endless`，`GameEngine` 无尽规则）：完整版解锁；30 秒起手潮汐时间（上限 60 秒），放对 +2.5 秒、清空区域 +5 秒、回收船每件 +0.5 秒且满桶再 +1 秒，放错 −3 秒；区域清空后立即涌入新一波（3 → 6 件逐步加密），每 2 波多来一只小生物（最多 3 只）；永不通关，时间耗尽结算本次得分与清理件数并记录最高分；HUD 切换为“已清理 / 潮汐时间 / 潮汐进度条”。
- **M3 内购闭环**：外观小铺展示 4 款造型与三档商品（完整版 / 皮肤包 / 打赏），购买成功、等待确认（Ask to Buy）、失败、取消均有反馈；支持恢复购买；首页无尽模式卡片按解锁状态切换（解锁直接开玩并显示最高分，未解锁显示“完整版”徽标并跳转小铺）；结算卡解锁横幅同样支持购买与恢复；CHN 商店隐藏内购。
- 场景内的阿拾/垃圾/垃圾桶/回收船当前仍用 SpriteKit 纯色形状按风格指南绘制（占位级），阿拾已支持造型调色板与配饰，后续替换为定稿贴图。

## 待办（M3+）

- [ ] 用定稿参考图产出干净 PNG 精灵（阿拾四表情 + 垃圾 + 桶）替换形状占位
- [x] 四章背景图（`AreaBackground1..4`）
- [x] 1024×1024 App 图标（`AppIcon.appiconset`）
- [x] 程序化音效与触感反馈
- [x] 皮肤包内容（围巾、贝壳吊坠、雪团毛色）与无尽模式
- [x] 内购闭环（完整版 / 皮肤包 / 打赏、恢复购买、权益门控）
- [ ] 隐私政策页面、App 备案（中国大陆）、App Store Connect 元数据与 TestFlight 上传流水线
