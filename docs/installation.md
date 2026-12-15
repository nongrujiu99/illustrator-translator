# 安装与更新

[返回首页](../README.md) · [使用教程](guide.md) · [故障排查](troubleshooting.md)

## 安装前准备

使用 Windows，保存文档并关闭 Illustrator。安装到当前 Windows 用户，无需管理员权限；使用插件也无需 Node.js 或 Git。安装器不会安装 Illustrator，翻译服务的 API Key 需自行准备。

## 在线一键安装

在 **Windows PowerShell 5.1 或更高版本**粘贴执行。以下示例对应 CC 2019 / 2020：

```powershell
& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/nongrujiu99/illustrator-translator/refs/heads/main/install.ps1').Content)) -CepMajor 9 -EnableUnsigned
```

此命令下载并执行[仓库中的安装脚本](../install.ps1)。脚本从本仓库最新正式 Release 下载 Windows ZIP 和 `SHA256SUMS.txt`，校验 ZIP 后解压安装。校验可检测传输损坏和文件不一致，不替代对仓库及脚本来源的信任。

在线安装自带更新：目标已存在时先检查扩展身份，备份旧文件，再安装新版；不会主动清除渠道配置。备份目录是 `%APPDATA%\Adobe\CEP\extension-backups`。不要在 Illustrator 正在运行时更新。

### 固定版本

```powershell
& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/nongrujiu99/illustrator-translator/refs/heads/main/install.ps1').Content)) -Version v0.2.0 -CepMajor 9 -EnableUnsigned
```

替换 `-Version` 可固定安装其他正式版。安装器始终从 main 取得最新修复，下载的发行包固定到指定版本。新版本 Illustrator 根据下表替换 `-CepMajor`。

### 安装器改动了哪里

| 项目 | 位置或行为 |
| --- | --- |
| 插件文件 | `%APPDATA%\Adobe\CEP\extensions\com.codex.manualtranslator` |
| 更新备份 | `%APPDATA%\Adobe\CEP\extension-backups` |
| 临时下载 | 系统临时目录内独立文件夹，结束后清理 |
| 无签名加载 | 仅传入 `-EnableUnsigned` 时设置 `HKCU\Software\Adobe\CSXS.<版本>\PlayerDebugMode=1` |

本项目提供未签名 CEP 包，不是 Adobe 签名 ZXP。无签名加载设置适用于指定 CEP 版本的其他无签名扩展；已配置该设置的用户可省略 `-EnableUnsigned`。

## ZIP 离线安装

1. 在 [Releases](https://github.com/nongrujiu99/illustrator-translator/releases/latest) 下载 `illustrator-translator-0.2.0-windows.zip` 和 `SHA256SUMS.txt`。
2. 可在 PowerShell 执行 `Get-FileHash .\illustrator-translator-0.2.0-windows.zip -Algorithm SHA256`，与校验文件中同名记录核对。
3. **解压整个 ZIP**，进入其中 `illustrator-translator-0.2.0-windows` 文件夹；确保 `install.ps1` 与 `extension` 位于同一层。
4. 在该文件夹打开 PowerShell，运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -CepMajor 9 -EnableUnsigned
```

已有安装时，追加 `-Update`；旧版先备份：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -CepMajor 9 -EnableUnsigned -Update
```

`-ExecutionPolicy Bypass` 只作用于此 PowerShell 进程，不修改系统永久执行策略。仓库根目录的在线安装器与 ZIP 内的离线安装器职责不同，请按各自示例使用。

## 兼容版本

| Illustrator | CEP / `-CepMajor` | 本项目验证情况 |
| --- | --- | --- |
| CC 2019 / 23.x | 9 | **Windows 23.1.0 已完成宿主样例验证** |
| CC 2020 / 24.x | 9 | 未实测 |
| 25.0 | 10 | 未实测 |
| 25.3 | 11 | 未实测 |
| 29.5.1 | 12 | 未实测 |

CEP 对应关系来自 [Adobe CEP 12 Cookbook](https://github.com/Adobe-CEP/CEP-Resources/blob/master/CEP_12.x/Documentation/CEP%2012%20HTML%20Extension%20Cookbook.md#applications-integrated-with-cep)。其他具体版本请先对照 Adobe 文档确认，不要仅根据年份猜测 CEP 版本。

扩展清单允许 Illustrator `23.0–99.9`、最低 CEP 9 加载。这是声明范围，不代表全部版本通过测试。macOS 暂未提供安装流程；真实模型调用、译文质量和复杂排版需在自己的环境验证。

## 打开面板

重启 Illustrator，选择 **窗口 → 扩展功能 → 说明书翻译**。部分版本的菜单名称包含“旧版”。然后按[使用教程](guide.md)配置接口。

## 卸载与恢复

关闭 Illustrator，删除 `%APPDATA%\Adobe\CEP\extensions\com.codex.manualtranslator` 即可移除插件文件。此操作不主动清理 CEP 的本地渠道、任务数据或更新备份。不要删除整个 `Adobe\CEP` 文件夹。

要恢复旧版，关闭 Illustrator，将备份中的同名扩展文件夹复制回安装位置，或从对应旧版 Release 重新安装。更新过程不保证不同版本的数据格式都能向后兼容。

若需关闭无签名加载，使用注册表编辑器将对应 `HKCU\Software\Adobe\CSXS.<版本>\PlayerDebugMode` 改为 `0`；这也会影响使用该设置的其他扩展。
