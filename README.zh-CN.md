<p align="center">
  <img src="Resources/AppIcon.png" width="160" alt="Virtual Printer 图标">
</p>

# Virtual Printer

[English](README.md)

Virtual Printer 是一款实验性的源码公开 macOS 虚拟 PDF 打印机。它会在系统打印面板中添加 **Virtual Printer**，并把打印任务保存为本地 PDF 文件。

项目保持轻量：原生 SwiftUI 应用、C 语言编写的 CUPS 后端，并且没有第三方运行时依赖。

> [!WARNING]
> Virtual Printer 目前使用传统 CUPS 后端和 PPD。macOS 已提示打印机驱动机制被弃用，未来版本的 CUPS 可能移除该能力。

## 功能

- 从支持 macOS 打印面板的应用打印为 PDF。
- 自定义本地保存文件夹。
- 可在打印完成后自动打开 PDF。
- 可将 PDF 的所有页面纵向拼接成一张长 PNG。
- 可在 PNG 成功保存后自动删除原始 PDF。
- 所有任务仅在本机处理；无需账户、分析服务或云端上传。
- 自动检测并修复停止或版本过旧的打印队列。
- 应用暂时关闭时，将任务保存在本机共享收件箱中。
- 支持英文和简体中文界面，并跟随 macOS 的首选语言。

## 系统要求

- macOS 13 或更高版本。
- 从源码构建时需要 Apple Command Line Tools 或 Xcode。
- 安装或卸载虚拟打印机时需要管理员授权。

当前开发版本已在 Apple 芯片 Mac 上验证。源码也可以为主机的 `x86_64` 架构构建，但尚未在 Intel Mac 上测试。

## 从源码构建

```sh
cd virtual-printer
./Scripts/build.sh
```

使用本机 ad-hoc 签名的应用会生成在 `outputs/Virtual Printer.app`。它没有 Developer ID 签名，也没有经过 Apple 公证。

运行后端协议测试：

```sh
./Tests/test_backend.sh
```

制作 ZIP 安装包：

```sh
./Scripts/package.sh
```

## 使用方法

1. 打开 `Virtual Printer.app`。
2. 点击“安装打印机”，并批准 macOS 管理员授权。
3. 在其他应用中选择“文件 > 打印”（`Command-P`）。
4. 选择 **Virtual Printer**，然后点击“打印”。

通过 **Virtual Printer > 设置**（`Command-,`）可以开启长 PNG 生成和可选的 PDF 删除。两个选项默认均关闭；只有 PNG 成功写入后才会删除 PDF。

默认输出文件夹为 `~/Documents/Virtual Printer`。如果 macOS 阻止打开未签名的本地版本，请前往“系统设置 > 隐私与安全性”，选择“仍要打开”。

## 工作原理

```text
macOS 打印面板
       │
       ▼
 CUPS + Virtual.ppd
       │
       ▼
 virtual-pdf 后端 ── 本机 TCP ──► Virtual Printer.app
       │                              │
       └── 本机备用收件箱              └── 用户选择的 PDF 文件夹
```

接收端仅绑定到 `127.0.0.1:19791`，打印数据不会离开这台 Mac。

## 已知限制

- PPD/CUPS 后端方案已经被弃用，并不是永久可用的 macOS 平台接口。
- 应用运行时可立即接收任务；应用关闭时，后端会尝试把任务放入共享收件箱，等待下次启动导入。
- 当前版本使用 ad-hoc 签名，但没有 Developer ID 签名，也没有经过 Apple 公证。
- 意外收到的非 PDF 数据会以 `.prn` 扩展名保存。
- 本机接收协议面向单用户 Mac，并非为不可信的多用户环境设计。

## 参与贡献

欢迎提交错误报告和范围明确的 Pull Request。提交前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。安全问题请按照 [SECURITY.md](SECURITY.md) 报告，不要创建公开 Issue。

## 许可证

源代码和项目图稿采用 [PolyForm Noncommercial License 1.0.0](LICENSE)。允许个人及非商业用途，**禁止商业使用**。
