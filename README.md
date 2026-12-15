<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/logo-dark.svg">
    <img src="docs/assets/logo-light.svg" alt="Illustrator Translator" width="100%">
  </picture>
</p>

<p align="center">
  <a href="https://github.com/nongrujiu99/illustrator-translator/releases/latest"><img src="https://img.shields.io/github/v/release/nongrujiu99/illustrator-translator?style=flat-square&color=EFA85A&label=release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/validation-74%20tests%20passed-6DAB8B?style=flat-square" alt="74 local tests passed for v0.2.0">
  <img src="https://img.shields.io/badge/platform-Windows-323C4A?style=flat-square" alt="Windows">
  <img src="https://img.shields.io/badge/Illustrator-CC%202019%20verified-323C4A?style=flat-square" alt="Illustrator CC 2019 verified">
</p>

<p align="center">
  <strong>让说明书走向更多语言，让设计留在 Illustrator。</strong><br>
  选中文字即可翻译，也能处理整份多画板文档。保留可编辑文字，把校对与排版交还给设计师。
</p>

<p align="center">
  <a href="#快速安装">快速安装</a> ·
  <a href="docs/guide.md">使用教程</a> ·
  <a href="docs/installation.md">安装与更新</a> ·
  <a href="docs/troubleshooting.md">常见问题</a> ·
  <a href="CHANGELOG.md">更新日志</a>
</p>

---

## 为设计工作流而来

| 选区翻译 | 文档批量翻译 | 排版与校对 |
| :--- | :--- | :--- |
| 选择一个或多个文字框，直接翻译到当前文档 | 扫描当前文档的全部画板，处理含中文的可编辑文字 | 默认保持原字号，也可设置受限缩小 |
| 适合标题、段落与局部修改 | 分批保存进度，中断后继续未完成条目 | 展开译文逐条修改，按复核提示检查版面 |
| 不自动保存，检查后自行保存 | 写入新的 AI 工作副本，再另存目标语言版 | 保护已有英文、型号与数字标记 |

支持 **英语、简体中文、繁体中文、日语、韩语、法语、德语、西班牙语、葡萄牙语和俄语**。手动模式可翻译不同源语言；批量模式只处理含中文的文字框。

## 快速安装

**Windows · 无需管理员权限 · 无需安装 Node.js**

先保存文档并关闭 Illustrator。在 **Windows PowerShell** 中粘贴以下命令（适用于 Illustrator CC 2019 / 2020，CEP 9）：

```powershell
& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/nongrujiu99/illustrator-translator/refs/heads/main/install.ps1').Content)) -CepMajor 9 -EnableUnsigned
```

安装器会下载最新正式版、校验 SHA-256，再安装到当前用户的 CEP 扩展目录。再次运行同一命令即可更新；旧版先备份。完成后重启 Illustrator，打开 **窗口 → 扩展功能 → 说明书翻译**。

> 这是下载并执行本项目安装脚本的命令，可先[查看脚本](install.ps1)。`-EnableUnsigned` 为指定 CEP 版本开启当前用户的无签名扩展加载，也会影响该版本的其他无签名扩展。新版 Illustrator 请先查阅[版本对应表](docs/installation.md#兼容版本)，替换 `-CepMajor`。

不使用在线脚本？前往 [Releases](https://github.com/nongrujiu99/illustrator-translator/releases/latest) 下载 Windows ZIP，按包内 `USAGE.md` 离线安装。请下载发布附件，**Source code** 不是可直接安装的发行包。

## 从第一次连接到第一份译稿

1. **配置接口** — 在“高级设置”选择百炼北京、新加坡或自定义 HTTPS Chat Completions 接口，填写模型名与 API Key，点击“测试连接”。
2. **保存渠道** — 填写预设名称并保存，下次打开面板可直接切换；保存的 Key 使用当前 Windows 账户加密。
3. **选择方式** — 局部修改用“翻译所选文字”；整份说明书用“读取当前文档 → 开始翻译”。
4. **完成交付** — 检查译文与排版。批量模式中先“应用到 AI 工作副本”，再“另存翻译版 .ai”。

详细步骤、术语表示例和断点恢复方法见[完整使用教程](docs/guide.md)。

## 可控的文字与数据

- **文档仍可编辑**：处理 `.ai` 或以可编辑方式打开的 PDF 中的文字框；不做 OCR，不翻译图片或转曲文字。
- **写入有边界**：批量模式在新工作副本上应用译文；手动模式直接修改当前文档，且不自动保存。多个文字框或字号变化不保证一次撤销全部恢复。
- **模型由你选择**：内置百炼预设，也可连接兼容 Chat Completions 的 HTTPS 接口。Comfly 根地址可自动补全请求路径。
- **只传所需文本**：正式翻译向所选服务发送待翻译文字与术语，不上传整份 AI/PDF。接口由服务商计费，数据处理遵循所选服务的政策。
- **异常留给人工判断**：锁定、隐藏、串接或画板外内容会进入复核范围；长译文、混合样式和紧密排版需要人工检查。

## 兼容性

**Windows 上的 Illustrator CC 2019 / 23.1.0 已完成宿主样例验证。** 其他版本尚未逐版实测；扩展清单的加载范围不代表功能认证。真实模型请求与最终排版请使用自己的接口和小样本文档验证。macOS 安装暂未提供。

完整兼容表见[安装文档](docs/installation.md#兼容版本)，历史测试边界见[验收记录](docs/acceptance-2026-10-26.md)。

## 开发与贡献

```powershell
git clone https://github.com/nongrujiu99/illustrator-translator.git
cd illustrator-translator
npm test
npm run package
npm run test:install
```

开发测试使用 Node.js 24，无需第三方 npm 依赖。CEP 运行逻辑保持适配旧宿主，不能直接按开发机 Node 版本添加运行时 API。[贡献说明](CONTRIBUTING.md)包含项目结构、开发安装与验证方式。

发现问题请[提交 Issue](https://github.com/nongrujiu99/illustrator-translator/issues/new/choose)，附上 Illustrator 版本、插件版本、操作步骤与脱敏错误信息。

---

<p align="center">
  <strong>Illustrator Translator</strong><br>
  独立社区扩展，与 Adobe Inc. 无隶属或背书关系。Adobe、Illustrator 为其各自所有者的商标。
</p>
