# PiliPlus VR 2.3.0

面向 Meta Quest 3 的哔哩哔哩客户端，支持在 PiliPlus 的 2D 窗口中浏览视频，进入 OpenXR 巨幕影院或全景模式播放。安装包适用于 Android `arm64-v8a`。

[下载最新 APK](https://github.com/Soulize/PiliPlus-VR/releases/latest) · [全部版本](https://github.com/Soulize/PiliPlus-VR/releases) · [构建记录](https://github.com/Soulize/PiliPlus-VR/actions/workflows/quest3-release.yml)

本分支基于 [ieloa/PiliPlus-VR](https://github.com/ieloa/PiliPlus-VR) 的 [40a696c](https://github.com/ieloa/PiliPlus-VR/commit/40a696cf0c43020b01aa65f05de9d5c1492dbb42)。上游在 [PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 上加入了 OpenXR 渲染、AI 立体合成、弹幕帧同步与手势追踪。本分支补齐源码构建和自动发布，修复沉浸播放卡顿，并扩展启动窗口、巨幕和控制栏设置。[查看与上游基线的完整差异](https://github.com/Soulize/PiliPlus-VR/compare/40a696cf0c43020b01aa65f05de9d5c1492dbb42...main)

## 安装与升级

在 Quest 上开启开发者模式和 USB 调试，下载 Release 中以 `arm64-v8a.apk` 结尾的文件，将文件重命名为 `PiliPlus_VR.apk`，连接头显后执行以下命令。

```sh
adb install -r --no-incremental PiliPlus_VR.apk
```

应用包名为 `com.example.piliplus`。本仓库发布的 APK 统一使用公开的 AOSP testkey，签名一致时可以覆盖升级。若出现 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`，请先备份已有应用数据，再处理同包名的签名冲突。公开测试密钥可由任何人使用，请从本仓库的 Releases 获取安装包。

首次安装后，点开视频会自动进入 VR。要在 2D 播放器内观看，可在 **设置 → VR 设置 → 沉浸播放** 关闭「自动进入 VR」。升级会保留已保存的偏好，选择「应用播放默认值」可切换到下表中的配置。

| 项目 | 2.3.0 默认值 |
| --- | --- |
| 自动进入 VR、透视背景 | 开启 |
| 开场拉幕动画 | 关闭 |
| 播放格式、巨幕立体模式 | 巨幕影院、AI 合成 3D |
| 立体强度、底部字幕保护区 | 强、关闭 |
| 深度估计、深度图帧率上限 | ZipDepth AI、30 张/秒 |
| 边缘增强 | 均衡 |

## 与上游的差异

| 功能 | 本分支的修改 |
| --- | --- |
| 源码构建 | 将 Java VR 层、JNI、CMake、OpenXR Loader 和模型资源纳入 Flutter Android 构建。补齐手柄输入、mpv 桥接和运行时绑定，将沉浸播放入口从旧版 Kotlin 播放器切换到 Java OpenXR 播放器。CI 直接从源码生成 APK。 |
| 沉浸播放 | Quest 在 2D 和 VR 之间复用同一 mpv 实例。进入 VR 后由 OpenXR 接管视频输出，防止 Flutter 生命周期回调暂停播放或 media_kit 抢回输出表面，退出时恢复 2D 播放。修复头显帧率正常时视频数秒才更新一次、音频断续的问题。 |
| 渲染与刷新率 | 普通 2D 巨幕优先直连 OpenXR Android Surface，运行时不支持时回退到纹理渲染。按片源帧率请求头显刷新率，减少重复设置 mpv 输出，按需启动深度推理。 |
| 播放操作 | 开场拉幕可关闭。点播视频播完后，点击控制栏的播放按钮从头重播。控制栏显示时点击幕布或周围空白处即可收起，再点击可唤出。 |
| 设置入口 | Android 设置中新增独立的「VR 设置」页，集中管理启动窗口、沉浸播放、巨幕、控制栏、弹幕、字幕和 AI 3D。沉浸播放中可通过齿轮实时调整常用参数。 |
| 启动窗口 | 增加平板横屏和手机竖屏各三档启动尺寸，可从应用库按选择的尺寸启动。 |
| 巨幕定位 | 新增水平和垂直平移。起播以水平线为俯仰基准，应用保存的角度。新增四档下俯角度，手动居中时仍按当前视线定位。 |
| 控制栏与设置面板 | 控制栏独立于巨幕，可单独调大小、距离和俯仰。设置面板位于电量和时间下方，与控制栏共面，大小可独立调整。手柄射线和手势点击使用相同的布局参数。 |
| 立体弹幕 | 移除 3D 模式强制 25% 的密度上限，可选 25%、50%、75%、100%。弹幕的「3D 环绕跑道」布局仅适用于 2D 视频。 |
| AI 3D | 深度图上限可选 20、30、60 张/秒，实际生成频率随推理负载调整。可开关 ZipDepth、调节立体强度、字幕保护区和边缘增强，并查看调试深度图。 |
| 发布 | 主分支相关源码变更自动触发构建、固定签名、APK 校验和 GitHub Release。支持手动触发和递增的 Android 构建号。 |

## 窗口与沉浸设置

在 **设置 → VR 设置 → 2D 启动窗口 → 启动布局** 选择尺寸，关闭当前窗口后从应用库重新启动。尺寸单位为 Android 逻辑像素 dp。

| 布局 | 大 | 中 | 小 |
| --- | --- | --- | --- |
| 平板横屏 | 1280 × 800 | 1024 × 640 | 800 × 500 |
| 手机竖屏 | 450 × 800 | 360 × 640 | 320 × 568 |

沉浸播放时点击齿轮，在「画面设置」中调整巨幕，在「控制栏」中调整操作界面。点击平移行中间的数值可归零，点击控制栏参数中间的数值可恢复该项默认值。

| 参数 | 可调范围 | 默认值 |
| --- | --- | --- |
| 巨幕水平、垂直平移 | 各 −200 至 +200 cm，支持 1 cm、10 cm 步进 | 0 cm |
| 画面俯仰 | −30°、−15°、−10°、−5°、0°、15°、30°、45°、65° | 0° |
| 控制栏大小 | 70% 至 140% | 100% |
| 控制栏距离 | 90 至 220 cm | 140 cm |
| 控制栏俯仰 | −30° 至 15° | −10° |
| 设置面板大小 | 70% 至 180% | 100% |

巨幕支持普通 2D、左右 3D（SBS）、上下 3D（OU）和 AI 合成 3D，可调画面大小、观看距离和曲率。全景播放支持单目及双目 VR180、VR360。渲染长边最高为 4096 像素，开启「限制渲染分辨率」后上限为 2560 像素。

### 上游保留的渲染功能

- **AI 立体合成** 使用 ZipDepth 深度估计、EMA 与死区时序稳定、深度重投影和 RGSS 抗锯齿。开启调试深度图后，红色表示近处，蓝色表示远处。
- **弹幕同步** 通过 OpenXR 帧首唤醒、带帧标记的双槽队列和局部纹理上传同步弹幕与画面。竖屏视频默认关闭弹幕上下出屏。
- **手部追踪** 通过 OpenXR 的 `XR_EXT_hand_tracking` 获取手部关节姿态，支持捏合、拖拽和握拳拇指轻点。

### 手柄与手势

| 操作 | 功能 |
| --- | --- |
| 扳机点击或手势轻捏 | 操作控制栏和设置面板，点击界面外区域切换控制栏显示 |
| 拖动幕布右下角 | 调整巨幕大小 |
| 菜单键 | 按当前视线重新居中 |
| B / X | 退出沉浸播放 / 切换透视 |
| 短按 / 长按 Y | 循环切换 AI 立体强度 / 切换深度图显示 |
| 按下左 / 右摇杆 | 切换立体格式 / 显示或隐藏控制栏 |
| 左手 / 右手握拳后拇指轻点 | 切换 AI 立体强度 / 播放或暂停 |

## 版本记录

| 版本 | 主要变更 |
| --- | --- |
| 2.3.0 | 汇总以下版本的功能与修复，更新应用版本、安装说明和上游差异。 |
| [5608](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5608) | 独立缩放设置面板，支持点击空白区域收起控制栏，修正起播俯仰并增加负角度。 |
| [5607](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5607) | 新增四档小窗口、沉浸面板平移按钮和独立控制栏。 |
| [5606](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5606) | 更新沉浸播放默认值，增加 60 张/秒深度图选项和播完重播。 |
| [5605](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5605) | 将悬浮设置面板移到电量和时间下方。 |
| [5604](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5604) | 支持平板与手机启动布局，增加巨幕水平和垂直平移。 |
| [5603](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5603) | 新增 VR 设置页、开场动画开关，放开 3D 弹幕密度。 |
| [5602](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5602) | 修复 media_kit 和 Android 界面切换干扰 mpv 输出造成的音画卡顿。 |
| [5601](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5601) | 普通 2D 巨幕直连 OpenXR 交换链，延后深度推理初始化。 |
| [5600](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5600) | 按片源帧率匹配刷新率，优化单目锐化并减少 mpv 重置。 |
| [5599](https://github.com/Soulize/PiliPlus-VR/releases/tag/v2.2.0-vr.5599) | 完成 OpenXR 源码集成，修复 Android SDK、Gradle 仓库、模型资源和权限依赖兼容问题，实现固定签名与自动发布。 |

## 从源码构建

在 GitHub Actions 中选择 [Build and release Quest 3 APK](https://github.com/Soulize/PiliPlus-VR/actions/workflows/quest3-release.yml)，点击 **Run workflow** 即可手动构建。推送到 `main` 时，修改 `flutter/`、`java/`、`native/` 或该工作流也会触发构建。

1. CI 安装 JDK 17、Flutter 3.47.9、Android SDK 36、Build Tools 36.0.0 和 CMake 3.22.1。NDK 版本跟随 Flutter。
2. [Flutter 补丁脚本](flutter/lib/scripts/patch.ps1) 获取依赖并应用框架及包补丁，[media_kit 补丁](flutter/tool/patch_media_kit_vr.py) 处理 OpenXR 播放期间的视频输出切换。
3. [Gradle](flutter/android/app/build.gradle.kts) 与 [CMake](native/CMakeLists.txt) 编译 Flutter、Java 和原生渲染器，集成 OpenXR Loader 1.1.65、TensorFlow Lite 2.16.1 及 GPU 依赖。构建时从 [moonlight-android-xr 固定提交](https://github.com/Gilleece/moonlight-android-xr/tree/c5f4d08ada037f067820322160ed6cac21f7974f/app/src/main/assets) 获取两份 ZipDepth 模型和许可证。
4. CI 用 `zipalign` 对齐 APK，以固定的 [AOSP testkey](https://android.googlesource.com/platform/build/+/android-15.0.0_r1/target/product/security/) 签名，校验签名、对齐、Flutter、OpenXR、mpv 动态库和模型文件。校验通过后上传 `quest3-apk` 并发布 Release。

版本名与构建号基数来自 [flutter/pubspec.yaml](flutter/pubspec.yaml)。工作流将基数加上运行序号得到 Android `versionCode`，标签格式为 `v2.3.0-vr.<构建号>`。完整命令见 [quest3-release.yml](.github/workflows/quest3-release.yml)。

<details>
<summary>上游 Windows 重打包脚本</summary>

根目录保留 [rebuild_from_source.ps1](rebuild_from_source.ps1) 和 [rebuild.bat](rebuild.bat)。前者重编译 Java、C++ 并通过 apktool 重建 APK，后者快速打包。使用这套流程需要另行准备解包后的 `apktool/`、`deps/`、`tools/apktool.jar`、Android 构建工具及 `cert/debug.keystore`。GitHub Actions 的源码构建可直接使用仓库内容。

</details>

## 开源协议与致谢

本项目沿用 [GNU GPL v3.0](LICENSE)。修改与分发时请遵循许可证要求，保留版权声明、标明修改并提供相应源码。软件按现状提供，具体担保条款见许可证。

感谢 [PiliPlus VR 原作者 Ao_Lei](https://b23.tv/buRNwq8)、[PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus)、[PiliPalaX](https://github.com/orz12/PiliPalaX) 和 [PiliPala](https://github.com/guozhigq/pilipala) 的贡献。本项目为独立的第三方客户端，与哔哩哔哩官方及原版 PiliPlus 作者无隶属关系，仅供学习与技术研究。请遵守相关平台服务条款和法律法规。
