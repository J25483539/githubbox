# 拾光海獭 · Otterly Clean

原生 iOS（SwiftUI + SpriteKit，iOS 16+，竖屏 iPhone）海洋清理收纳休闲游戏。零第三方 SDK、零联网请求、中英双语。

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

把本目录推到 GitHub 后，`.github/workflows/ios-ci.yml` 会在 `macos-15` runner 上自动执行：
`brew install xcodegen` → `xcodegen generate` → `xcodebuild test`（单元测试）→ 启动模拟器安装并截图 → 作为 `ios-ci-artifacts` 上传（`screenshots/home.png`、`build.log`）。

## 内购（StoreKit 2）

| 商品 ID | 类型 | 说明 |
|---|---|---|
| `com.otterlyclean.full.unlock` | 非消耗型 | 完整版：解锁全部 4 章 + 无尽模式（建议价 $2.99 / ¥18） |
| `com.otterlyclean.skins.bundle` | 非消耗型 | 外观皮肤包（建议价 $1.99 / ¥12） |
| `com.otterlyclean.tip.small` / `.medium` / `.large` | 消耗型 | 打赏小费（$0.99 / $2.99 / $9.99） |

- 价格一律从 StoreKit `Product.displayPrice` 读取，不写死。
- 中国大陆区商店（`Storefront.countryCode == "CHN"`）自动隐藏内购入口（版号要求），其余地区正常售卖。
- 上架前需在 App Store Connect 创建同名商品、签署付费 App 协议、填写银行与税务；CI 上传 TestFlight 时把 App Store Connect API Key 放进 GitHub Secrets（不要发在聊天里）。

## 当前里程碑（M1）包含

- 可编译运行的 MVP：主页 → 海域名录（4 海域 × 9 关，第 1 章免费）→ 玩法（拖拽垃圾分类、三桶容量、回收船、连击倍率、区域净化、生态误伤扣分、渔网技能、三星结算）→ 图鉴 / 小铺 / 设置。
- 游戏内容数据：36 关（4 章 × 8 关 + 1 个大扫除）、8 种垃圾、12 种图鉴生物、4 种玩法标签（限时清港 / 营救海龟 / 珊瑚复苏 / 生态无伤）。
- 场景内的阿拾/垃圾/垃圾桶/回收船当前用 SpriteKit 纯色形状按风格指南绘制（占位级），后续替换为定稿贴图。

## 待办（M2+）

- [ ] 用定稿参考图产出干净 PNG 精灵（阿拾四表情 + 垃圾 + 桶 + 四章背景）替换形状占位
- [ ] 1024×1024 App 图标（`AppIcon.appiconset` 目前为空占位）
- [ ] 程序化音效与触感反馈
- [ ] 皮肤包内容（围巾、贝壳吊坠等）与无尽模式
- [ ] 隐私政策页面、App 备案（中国大陆）、App Store Connect 元数据与 TestFlight 上传流水线
