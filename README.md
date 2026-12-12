# 电子宠物 PetPal

像素风电子宠物 iOS App（SwiftUI，零第三方依赖，无外部素材 —— 内置小猫/小狗全部用 `Canvas` 程序化绘制）。

- 最低系统：**iOS 17.0**（灵动岛交互、Live Activity 按钮需要 17+）
- 双 target：`PetPal`（App）+ `PetPalWidgetsExtension`（灵动岛 / 锁屏实时活动）

## 功能

**宠物与养成**
- 内置像素小猫 / 小狗（奶油白身体 + 棕头套 + 深棕描边 + 墨蓝眼睛，随心情切换眼嘴点阵）
- 16×16 手绘编辑器：画笔 / 油漆桶 / 橡皮 / 撤销 / 清空 + 10 色调色板，保存后可直接收养使用；自定义宠物同样拥有全部功能（数值、生病、繁育、灵动岛）
- 五项状态：饱食、心情、精力、清洁、体质；喂食 / 玩耍 / 睡觉 / 清洁 / 摸头 / 治疗
- 生命阶段按「陪伴天数」推进：幼崽 <1 天 → 少年 <3 → 成年 <15 → 中年 <24 → 老年 ≥24
- 领养时随机寿命 28~38 天；体质跌到 0 或超龄会离世，记录死因，进入纪念册
- 生病机制：体质 < 0.4 有概率生病，出现「治疗」按钮

**成长与步数**
- `CMPedometer` 读今日步数（不需要 HealthKit 资质）
- 成长天数 = 陪伴天数 + min(20, 累计步数 / 4000)，即多走动确实长得更快
- 每 1000 步给一次心情 / 精力 / 体质小奖励，每天最多 3 次

**繁育与家庭**
- 条件：成年 + 心情 ≥ 0.6 + 距上次 3 天 + 未生病
- 宝宝像素画由双亲逐格随机继承 + 6% 概率变异出新颜色
- 家庭页分三类：宝宝可收养、退休老宠物、纪念（已离世）；收养宝宝后原宠物转为退休

**灵动岛 / 锁屏**
- 实时活动四区：左侧像素宠物、右侧天气与温度、底部四条数值条
- 岛上直接点「喂食」「玩耍」，走 `LiveActivityIntent` 在 App 进程内处理，无需打开 App
- 宠物台词随天气与状态变化（下雨想窝着、大晴天想出门、步数达标夸你等）

**天气**
- Open-Meteo 免费接口（无需 Key），CoreLocation 定位，WMO 天气码转中文文案 + SF Symbol

**界面**
- 深咖渐变背景 + 双径向光晕，卡片统一 `.ultraThinMaterial` 毛玻璃 + 描边 + 阴影
- 每日 20:00 本地通知提醒回来看看宠物

## 构建

### 方式一：Mac + Xcode（推荐，可上真机调试）
1. 双击 `PetPal.xcodeproj`
2. Xcode → Settings → Accounts 登录 Apple ID
3. 选中 `PetPal` target → Signing & Capabilities → Team 选自己，Bundle Identifier 改成唯一的（如 `com.你的名字.petpal`）
4. 同样把 `PetPalWidgetsExtension` 的 Bundle Identifier 改成 App 的**子级**（如 `com.你的名字.petpal.widgets`），Team 选同一个
5. 连上 iPhone，选设备后 ⌘R

免费 Apple ID 也能跑，但证书 7 天过期，到期重新 ⌘R 即可。

### 方式二：GitHub Actions 出未签名 IPA
1. 在 GitHub 新建仓库，把本目录全部内容（含 `.github/`）推上去
2. Actions → `Build unsigned IPA` → Run workflow（macos-14 runner）
3. 跑完在 Artifacts 下载 `PetPal-unsigned-ipa`
4. 用 Sideloadly / AltStore / TrollStore 自签安装（Windows 也能用 Sideloadly，插线即可）
5. 注意：**未签名 IPA 不能直接安装**，必须自签；免费账号同样 7 天有效期

命令行等价构建（本地 Mac）：

```bash
xcodebuild -project PetPal.xcodeproj -scheme PetPal -configuration Release \
  -sdk iphoneos -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build

mkdir -p Payload && cp -R build/Build/Products/Release-iphoneos/PetPal.app Payload/
zip -qry PetPal-unsigned.ipa Payload
```

## 数值调整

| 想改什么 | 改哪里 |
| --- | --- |
| 寿命长短 | `Pet.swift` → `lifespanDays` 的随机区间（默认 28...38） |
| 各阶段天数 | `Pet.swift` → `PetStage.startDay` |
| 步数换成长速度 | `Pet.swift` → `stepBonusDays`（默认 4000 步 = 1 天，封顶 20 天） |
| 步数奖励档位 | `Pet.swift` → `applySteps` 里的 1000 步档位 |
| 饿得多快 / 掉心情多快 | `Pet.swift` → `advance` 内的每小时衰减数值 |
| 生病阈值 | `Pet.swift` → `updateVitality` 的 0.4 阈值 |
| 繁育冷却 | `Pet.swift` → `canBreed` 的 3 天与心情 0.6 |
| 每日提醒时间 | `PetNotifier.swift` 的 20 点 |

## 结构

```
PetPal/
├── PetPal.xcodeproj/           # 双 target 工程 + 共享 scheme
├── PetPal/
│   ├── PetPalApp.swift         # @main，注入灵动岛按钮回调
│   ├── ContentView.swift       # 主界面
│   ├── Pet.swift               # 数据模型 + 生命周期规则
│   ├── PetStore.swift          # 单例状态机 + 存档
│   ├── PetSprite.swift         # 调色板 + 16×16 像素数据
│   ├── PixelPetView.swift      # Canvas 像素渲染（内置猫狗 / 自定义）
│   ├── PetEditorView.swift     # 手绘编辑器
│   ├── AdoptionView.swift      # 领养
│   ├── FamilyView.swift        # 繁育 + 家庭
│   ├── MemorialView.swift      # 离世
│   ├── CustomPetLibrary.swift  # 自绘宠物库
│   ├── FamilyStore.swift       # 世代 / 遗传 / 纪念
│   ├── WeatherService.swift    # Open-Meteo + 定位
│   ├── StepService.swift       # CMPedometer
│   ├── LiveActivityManager.swift
│   ├── PetActivityAttributes.swift  # App 与扩展共享
│   ├── PetIntents.swift             # 灵动岛按钮 Intent
│   ├── PetInterop.swift             # App ↔ Intent 闭包桥
│   ├── PetNotifier.swift
│   ├── UIComponents.swift      # 毛玻璃卡片等
│   └── Assets.xcassets
├── PetPalWidgets/
│   ├── PetPalWidgetBundle.swift
│   └── PetPalLiveActivity.swift
└── .github/workflows/build-ipa.yml
```

## 已知限制

- 免费签名下**无法使用 App Group**，所以 App 与扩展之间不共享容器；灵动岛按钮靠 `LiveActivityIntent` 在 App 进程执行，App 未启动时兜底直接读写 UserDefaults。
- 灵动岛只在 iPhone 14 Pro 及以后的机型显示；其他机型只显示锁屏卡片。
- 天气依赖定位权限，拒绝定位时天气区显示占位文案，其余功能照常。
- 工程在 Windows 上手写，未在真实 Xcode 编译过；如遇零星编译报错（通常是某个 SwiftUI 修饰符签名差异），按报错行微调即可，不影响整体结构。
