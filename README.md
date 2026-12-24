# 馋停 · 嘴馋刹车

减肥期间想吃东西的时候，先问自己几个小问题，分清「真饿」还是「嘴馋」；
还是想吃，就把这一口的代价算清楚，再决定吃不吃。

一个完全离线的 Android 小工具：没有账号、没有网络权限、没有后台，数据只存在手机本地。

- **展示页**：https://xinglight7.github.io/crave-pause/
- **直接下载 APK**：https://xinglight7.github.io/crave-pause/downloads/crave-pause.apk
- **最新 Release**：https://github.com/xinglight7/crave-pause/releases/tag/latest-apk

当前版本：**v2.1**（versionCode 3），包名 `com.dsh.chanting`，Android 7.0（API 24）及以上。

## 功能

- **6 问必要性判断**：饿从哪来 / 上一顿多久 / 今天喝水了吗 / 想吃哪类 / 吃完会怎样 / 有多想吃 → 真饿 / 半饿 / 嘴馋 三态结论
- **真饿**：建议正经吃 + 低负担替换表（水煮蛋、酸奶、蔬菜汤…）
- **嘴馋**：先等 10 分钟倒计时；忍住了记一次「省下 X 大卡」
- **还是想吃**：53 条常见食物 + 搜索 + 分类 + 自定义食物（可删），份数 0.5 步进可调
- **代价页**：这一口多少大卡、抵掉今天减脂进度多少 %（进度条）、约多少克脂肪、白费几天努力、吃掉今天已省热量的多少 %，以及快走 / 慢跑 / 跳绳 / 爬楼梯 / 跳操 / 游泳 / 骑车各要多少分钟
- **记录**：今日统计与脚印、历史记录（清空需二次确认），「今天 / 记录 / 我的」三栏
- **我的**：体重、每日缺口（300 / 500 / 700 快捷）、深色·琥珀橙 / 浅色·青瓷绿主题切换
- **系统交互**：安卓硬件返回键逐级退回上一页；答题与加减份数有轻震动反馈

## 使用方式

1. 下载并安装 `crave-pause.apk`（Android 7.0+，允许安装未知来源应用）。
2. 打开后从首页点「我有点想吃东西」，答 6 道小问题。
3. 走到代价页时看看这一口要付多少代价，再选「我忍住了」「再等 10 分钟」或「还是吃了」。
4. 在「我的」里设置体重和每日缺口；首页的「直接看食物热量」可跳过问卷直接算代价。

## 数值口径

| 项目 | 公式 / 来源 |
|---|---|
| 运动消耗 | `分钟 = 热量 × 200 ÷ (MET × 3.5 × 体重kg)` |
| 脂肪 | `克 = 热量 ÷ 7700 × 1000` |
| 抵掉进度 | `热量 ÷ 每天缺口目标 × 100%`（进度条视觉上限 150%） |
| 白费的天数 | `热量 ÷ 每天缺口目标`（默认 500 大卡，可改 300 / 500 / 700） |
| 食物热量 | 常见份量估算值，界面可改份数（0.5–10 份）或自定义 |

MET 取值：快走 5.0、慢跑 8.0、跳绳 10.0、爬楼梯 9.0、跳操 7.0、游泳 6.0、骑车 4.5。体重默认 65 kg、缺口默认 500 大卡。

## 技术实现

- **原生壳**：`app/src/main/java/com/dsh/chanting/MainActivity.java`，一个原生 `Activity` + `WebView`。
  - 注册虚拟域名 `https://chanting.local/`，通过 `shouldInterceptRequest` 从 APK 的 `assets/` 读取页面，不发起任何网络请求；外部链接交给系统浏览器。
  - `JavascriptInterface` 桥（`AndroidBridge.setTheme`）把当前主题同步给系统状态栏 / 导航栏颜色。
  - 硬件返回键先交给页面的 `window.__goBack()`，页面处理不了才退出。
- **界面与逻辑**：`app/src/main/assets/index.html`，单文件 HTML + CSS + 原生 JS，无第三方依赖；数据存 `localStorage`。
- **权限**：只声明 `VIBRATE`（振动反馈），没有网络权限、没有后台服务。
- **构建**：`build-apk.sh`，免 Gradle，直接用 `aapt2` + `javac` + `d8` + `zipalign` + `apksigner`。
- **CI**：`.github/workflows/build.yml`，push `main` / 打 `v*` 标签 / 手动运行都会构建、校验签名与包信息、上传 artifact、更新 `latest-apk` Release，并把 APK 同步到 `docs/downloads/`（带 `[skip ci]`，不会循环触发）。

## 本地构建

```bash
export KS_PATH=/path/to/keystore.jks   # 切勿提交到仓库
export KS_PASS=*** KEY_ALIAS=*** KEY_PASS=***
bash ./build-apk.sh
```

GitHub Actions 使用仓库 Secrets：`CRAVE_KS_B64`（keystore 的 base64）、`CRAVE_KS_PASS`、`CRAVE_KEY_ALIAS`、`CRAVE_KEY_PASS`。
未配置 `CRAVE_KS_B64` 时工作流会直接失败，不会改用临时签名。

## 隐私边界

- 不申请网络权限、不联网、无账号、无统计 SDK。
- 体重、缺口设置、记录和自定义食物只保存在本机 WebView 的 `localStorage`。
- `AndroidManifest.xml` 里 `allowBackup="false"`、`fullBackupContent="false"`，不参与系统自动备份。
- 卸载 App 或清除数据会丢失本地记录。

## 已知限制

- 食物热量是常见份量的参考值，个体、做法、品牌差异会有出入。
- 运动消耗按 MET 公式估算，未考虑个人代谢差异。
- 没有通知 / 定时提醒。
- 没有做「真机实测」级的缺陷修复：设置页未保存输入可能被主题切换或缺口快捷操作冲掉；搜索时每输入一个字整页重渲染；从结论进选食物后按返回会回到首页。这些留待后续版本处理。

## 版本与更新说明

### v2.1（versionCode 3）— 当前版本

- 修复：问卷返回上一题改答会重复计分，改为按每题最后一次选择重算；返回时回显上次选项。
- 修复：`AndroidManifest.xml` 补上 `VIBRATE` 权限，轻震动反馈生效。
- 新增：「苏打饼干（🍘 / 1 包 100g / 430 大卡）」进零食类，食物库共 53 条。
- 自 v2.0 起保留：浅色主题按钮与次要文字的对比度修正、「吃了」结果页的找回换算提示。

### v2.0（versionCode 2）

- 把三版原型（馋停 / 缓一口 / 克制一下）整合为一个 App：深色琥珀橙默认主题、6 问三态判断、10 分钟倒计时、53 条食物库与自定义、代价页（大卡 / 进度 / 脂肪 / 白费天数 / 7 项运动）、浅色青瓷绿主题、不内耗文案、底部三栏。
- 增加硬件返回键逐级返回、自定义食物删除、浅色状态栏联动。

### v1.0

- 首个版本：深色琥珀橙视觉、6 问必要性判断、代价页、10 分钟倒计时。

## 目录

```
.
├── app/src/main/
│   ├── assets/index.html                  # 界面与逻辑（单文件）
│   ├── java/com/dsh/chanting/MainActivity.java
│   ├── res/                               # 主题与图标
│   └── AndroidManifest.xml
├── build-apk.sh                           # 免 Gradle 构建脚本
├── docs/                                  # GitHub Pages 展示页与下载产物
│   ├── index.html
│   ├── style.css
│   ├── assets/icon.png
│   └── downloads/crave-pause.apk
└── .github/workflows/build.yml
```
