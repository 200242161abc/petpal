# 电子宠物 PetPal

像素风电子宠物 iOS App（SwiftUI，零第三方依赖，无外部素材 —— 内置小猫/小狗全部用 `Canvas` 程序化绘制）。

- 最低系统：**iOS 17.0**（灵动岛交互、Live Activity 按钮需要 17+）
- 双 target：`PetPal`（App）+ `PetPalWidgetsExtension`（灵动岛 / 锁屏实时活动 / 桌面小组件）

## v2 改版（本轮）

**宠物重画**
- 40×40 点阵重构：先把所有形状摆进格子、最后统一描边，所以轮廓一定闭合。尖耳朵（内耳粉色）+ 两耳之间挖出的 M 形缺口、头顶棕色小帽、奶油色脸、前爪、身体外侧卷起的尾巴，不再是圆白团块
- 阶段外观差异：幼崽头大身小 → 成年标准 → 中年略胖 → 老年偏瘦且毛色发灰、眼上多两道皱纹
- 精力高会抬爪、尾巴翘起；睡觉整体趴下、闭眼

**成长进度**
- 主界面新增成长进度条：显示当前阶段进度 %、距离下一阶段还差几个成长天
- 三个成长来源分开展示：陪伴天数 / 步数加成（4000 步≈1 天，上限 20 天）/ 天气加成（晴天 +0.06、阴天 +0.04、雨雪 +0.02，每日一次）
- 阶段推进到老年后按寿命离世；饿到体质归零会「饿死」，死因写入纪念册

**喂食要花钱**
- 步数换积分：每 250 步 = 1 积分
- 商店五种食物（猫粮 8 / 羊奶 12 / 小鱼干 14 / 罐头 20 / 营养膏 32），价格与饱食、心情、体质效果各不相同
- 喂食必须消耗库存，没库存只能先去兑换；长期不吃饱，体质持续下降直至离开

**互动改造**
- 玩耍 → 直接用手在宠物身上拖动抚摸，跟手出爱心，并随机触发「呼噜呼噜」「蹭蹭你的手」等反馈
- 洗澡 → 进入浴室页拖动花洒在宠物身上来回移动，脏点随进度淡去，洗完心情 +12
- 猫砂 → 每天变脏，超过 72% 会加速掉心情与清洁，需进猫砂盆点「铲干净」
- 睡觉 → 记录 App 进入后台的时长，回来时按夜间睡眠结算精力（iOS 不开放「屏幕使用时间」，这里用后台时长近似）；精力高时更活跃

**通知**
- 08:30 喂早饭、19:30 喂晚饭、20:00 陪伴提醒、21:00 铲猫砂，另在猫砂 >75% 时当天推一条应急提醒
- 主界面底部显示实时活动与通知的开启状态，失败会写明原因

**灵动岛 / 桌面小组件**
- 实时活动启动加了诊断：系统没开「实时活动」、用户关了常驻、启动报错，都会在 App 内直接显示原因
- 新增桌面小组件 `PetPalHomeWidget`（小号 / 中号），显示宠物、阶段、四条数值、积分与食物数
- 注意：桌面小组件要读 App 数据，需要 App Group（`group.com.example.petpal`）。免费个人签名不提供 App Group，这时小组件会用默认造型显示，数值不跟随 App —— 想要真实同步需要付费开发者账号并在两个 target 里勾上 App Groups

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

