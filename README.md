# 构图引导相机

> **公开说明**：本仓库只公开代码和文档。开发中使用的示例照片（`例子/`）、实验样张（`样张/`）以及训练权重（`*.pt`）和训练数据未公开，因此文档和离线训练脚本里指向这些目录的链接或路径在本仓库中不可用；App 本身的运行不依赖它们。App 运行所需的 Core ML 模型 `Camera/GuideNetV3.mlpackage` 已包含在仓库中。
>
> **本地签名**：工程中未设置开发团队。用真机运行前，请在 Xcode 中打开工程的 Signing & Capabilities，选择你自己的 Team。

## 功能

从相册选择一张静态参考图，在设备端生成姿势和构图线稿，叠加在后置相机取景器上，用于对照参考构图拍照。另支持两台手机通过近距离直连共享取景画面（模特端观看、摄影师端取景）。分析与线稿生成全部在本地完成。

## 环境要求

- Xcode（iOS 17 SDK 及以上）
- iOS 17 及以上的 iPhone

## 构建与运行

1. 用 Xcode 打开 `Camera.xcodeproj`，选择 `Camera` scheme。
2. 在 Signing & Capabilities 中选择自己的 Team，连接 iPhone 后运行。

命令行无签名编译：

```sh
xcodebuild -project Camera.xcodeproj -scheme Camera -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Tools/SharedPreview/SharedPreview.xcodeproj -scheme SharedPreview -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

工程配置维护在 `project.yml`，修改后运行 `xcodegen generate` 并一起提交生成的工程。

## 目录

- `Camera/`：主 App 源码、App 图标和 GuideNet V3 Core ML 模型
- `Camera.xcodeproj`、`project.yml`：主工程
- `Tools/SharedPreview/`：双机共享取景的独立对照工程、共享代码、离线自测脚本和真机测试清单
- `Tools/LocalTraining/`、`Tools/GuideStudy/`：离线训练与评估脚本（依赖未公开的照片、样张和权重）
- `AGENT.md`、`CHANGELOG.md`、`TODO.md`：协作约定、提交日志和功能清单
- `构图引导相机-产品与技术计划.pdf`：产品与技术计划

## 共享取景离线自测

在仓库根目录运行 `sh Tools/SharedPreview/run_checks.sh`。
