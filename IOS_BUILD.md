# 木子素材库 · iOS 版（Git 自动构建）

功能与安卓版同一份 Flutter 代码；iOS 工程已配好：应用名「木子素材库」、Bundle ID `com.xyq.app`、最低 iOS 15.0、相册权限文案、版本 4.2.0。
iOS 构建由 **GitHub Actions 在 macOS 上完成**（Windows 无法编译 iOS）。本工程使用 Flutter 3.50.3 的 SwiftPM 方式集成插件，不需要 CocoaPods。

## 一、用 Git 推送后自动出 IPA

1. GitHub 新建仓库（私有即可）。
2. 把本目录（`pubspec.yaml`、`lib/`、`ios/`、`.github/` 等）推上去：

```bash
cd 木子素材库_iOS工程
git init
git add .
git commit -m "ios build"
git branch -M main
git remote add origin https://github.com/你的用户名/仓库名.git
git push -u origin main
```

3. 推送后自动触发「Build iOS IPA (unsigned)」；也可在仓库 **Actions** 页手动 **Run workflow**。
4. 等待 5–10 分钟 → 打开本次运行 → 页面底部 **Artifacts** → 下载 `ios-ipa`（解压出 `木子素材库_unsigned.ipa`）。

> workflow 会自动在仓库里找 `pubspec.yaml`，工程放在子目录也能构建。
> API 地址已固定为 `https://xyq.jiuzhichat.cn/api/v1`。

## 二、装到 iPhone

- **Sideloadly**（sideloadly.io）：连数据线 → 把 ipa 拖进去 → 填自己的 Apple ID → Start。
- 或 **AltStore** / 爱思助手 等自签工具。
- 首次安装后到 iPhone：设置 → 通用 → VPN与设备管理 → 信任你的 Apple ID。
- 免费 Apple ID：7 天有效（到期重签）；付费开发者账号 $99/年 可用 TestFlight（90 天、可多设备）。

## 三、本机构建（有 Mac 时，可选）

```bash
flutter pub get
open ios/Runner.xcworkspace
# Xcode → Runner → Signing & Capabilities → 选你的 Team
flutter build ipa --release --dart-define=API_BASE=https://xyq.jiuzhichat.cn/api/v1
# 产物：build/ios/ipa/*.ipa
```

## 功能一致性

| 功能 | iOS |
|---|---|
| 素材库 / 资源 / 找灵感 / 朋友圈 / 我的 五个 Tab | 同代码 ✅ |
| 会员门禁、签到、下载记录、搜索、资源搜索 | ✅ |
| 邮箱注册/登录/找回密码 | ✅ |
| 图片、视频加载（COS 私有桶签名 URL） | ✅ |
| Live 原地播放（点 LIVE 胶囊 / 长按） | ✅（AVPlayer） |
| 下载到相册 | ✅（已配 NSPhotoLibraryAddUsageDescription） |
| Live 下载 | **系统 Live Photo**：原生 Swift 把 jpg（写入 MakerApple 17 配对 ID）+ mov（写入 com.apple.quicktime.content.identifier）用 PHAssetCreationRequest(.photo + .pairedVideo) 写入相册，iPhone 相册显示为可长按播放的实况照片 ✅ |
