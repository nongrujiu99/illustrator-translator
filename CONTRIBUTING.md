# 贡献与开发

## 本地验证

使用 Windows、Git 与 Node.js 24。工程无需第三方 npm 依赖。

```powershell
npm test
$env:RUN_DPAPI_TEST = '1'
npm test
npm run package
npm run test:install
```

`RUN_DPAPI_TEST=1` 启用当前 Windows 用户的真实 DPAPI 往返测试，只使用临时测试字符串，不使用个人 Key。安装测试把文件写入项目 `tmp/`，不改动实际 CEP 扩展或注册表。

## 项目结构

| 路径 | 用途 |
| --- | --- |
| `extension/index.html`、`css/`、`js/panel.js` | CEP 面板和交互 |
| `extension/js/core/` | 分段、模型传输、任务状态、渠道及密钥保护 |
| `extension/host/bootstrap.jsx` | Illustrator ExtendScript 读写 |
| `extension/CSXS/manifest.xml` | CEP 标识、版本和宿主声明 |
| `install.ps1` | 在线 Release 安装入口 |
| `packaging/` | ZIP 内的离线安装器和使用说明 |
| `tools/` | 开发安装、更新、打包脚本 |
| `tests/` | 逻辑、界面模拟、安装与 Illustrator 合成样例 |
| `docs/` | 用户文档及历史设计、验收记录 |

## 开发安装到 Illustrator

首次安装（会为 CEP 9 开启当前用户的无签名扩展加载）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\install-dev.ps1 -EnableDebug
```

已安装时同步开发源码：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\update-dev.ps1
```

关闭 Illustrator 后执行，再重启面板。开发脚本与发布安装器不同，不包含自动备份更新流程；需要备份的用户请使用发布 ZIP 安装器。

## 提交要求

保持 CEP 9 / 旧 Chromium 与 ExtendScript 的兼容性；开发机 Node.js 版本不代表宿主可用的语法与 API。不要把运行代码改成依赖 Node.js 24 的实现。

对翻译、文本保护、任务恢复或宿主写入改动运行相应测试；更改安装脚本后运行安装验证。真正的 Illustrator 操作仍需宿主内测试，模拟测试不能证明最终版面无溢出。

不要提交 API Key、渠道本地数据、`.env`、私人 AI/PDF、`tmp/` 或 `dist/`。提交 Issue / Pull Request 时描述触发场景、行为变化和验证结果。

## 版本发布

`docs/ci/validate.yml` 提供 Windows GitHub Actions 模板，当前未启用。要启用，可在具备工作流写入权限后将其复制到 `.github/workflows/validate.yml`。本次发布通过本地测试与隔离安装验证。

同步修改 `package.json` 和 CEP 清单的两个扩展版本号，更新 `CHANGELOG.md` 与固定版本安装示例。运行测试与打包检查，再把版本标签指向已验证的提交。Release 上传 Windows ZIP 和同次构建的 `SHA256SUMS.txt`；不要将源码归档当作安装包。
