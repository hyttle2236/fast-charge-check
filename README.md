# 快充检测 FastChargeCheck

iPhone 充电快充判定：iOS 无充电功率 API，用电量涨幅估算入电池功率，插电 2–5 分钟（等电量跳档）给出快充/普通/慢充判定。详见《设计说明.md》。

## 云编译（不用 Mac）
1. 在 GitHub 新建仓库，把本目录全部文件推上去（分支 main）。
2. 打开仓库 Actions 页，等 "Build unsigned IPA" 跑完（push 自动触发，也可手动 Run workflow）。
3. 点开那次运行，在 Artifacts 下载 `FastChargeCheck-unsigned-ipa`，解压得到 `FastChargeCheck-unsigned.ipa`。

## 安装
- IPA 未签名，用 SideStore 导入安装（它会用你的免费 Apple ID 重签，7 天续签）。
- 装前数签名名额，不要动蓝色 LiveContainer 里的 S2Arm。
- 插电自动打开：快捷指令 → 自动化 → 充电器已连接 → 打开 App「快充检测」（锁屏需解锁，系统限制）。

## 说明
- 工程由 XcodeGen 从 project.yml 生成，CI 在 macos-14 runner 上编译。
- 本地未做 Xcode 编译验证（无 Swift 工具链）；Actions 报错把日志发回修。
- 仓库不含任何密钥、证书或账号信息。
- Live Activity 代码在原原型包 WidgetExtension/，未并入本工程（先保证主 App 编过）。
