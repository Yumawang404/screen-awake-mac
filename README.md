# 屏幕常亮 for Mac

「屏幕常亮」通过 macOS 的电源管理接口防止屏幕因空闲而熄灭，无需模拟鼠标或键盘操作。

## 使用

1. 查看 [Releases](https://github.com/Yumawang404/screen-awake-mac/releases)，或按下文从源码构建。
2. 双击 `屏幕常亮.app`。应用启动后会自动开启常亮。
3. 在控制窗口里可以暂停、恢复或退出。关闭窗口后常亮会继续，点击 Dock 中的应用图标可以重新打开窗口。

应用支持 Apple 芯片和 Intel 芯片，最低支持 macOS 11。

## 从源码构建

安装含 Swift 6 的 Xcode 或 Xcode Command Line Tools，然后在仓库目录运行 `sh build.sh`。应用和 ZIP 下载包会生成在 `build/` 中。
