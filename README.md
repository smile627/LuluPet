<div align="center">

# 🐾 噜噜桌宠 · LuluPet

**住在 Windows 桌面上的互动小伙伴**

<p>
  <img src="docs/media/lulu-showcase.gif" width="620" alt="使用 LuluPet 原始动作素材制作的噜噜待机、挥手、跳跃和睡觉展示">
</p>

![Version](https://img.shields.io/badge/version-2.8.0-5B8DEF?style=flat-square)
![Platform](https://img.shields.io/badge/platform-Windows-2F80ED?style=flat-square)
![Language](https://img.shields.io/badge/language-PowerShell-5391FE?style=flat-square)

</div>

---

## ✨ 关于噜噜

噜噜是一只运行在 Windows 桌面上的互动桌宠。它可以在桌面上自由活动，也会根据你的操作做出不同动作。

本页展示图直接使用项目内 `app/assets/` 的噜噜原始动画帧制作，没有使用外部角色图片。

## 🎮 功能一览

- **自由活动**：支持自动活动，可选择安静、普通、活跃三种频率。
- **桌面移动**：支持左右行走、随机变速和偶尔掉头。
- **鼠标互动**：可开启“跟随鼠标看”，也可以按住左键拖动噜噜。
- **动作菜单**：挥手、开心跳跃，以及敬礼、害羞、思考、开心、坐下、吃东西、犯困等动作。
- **作息控制**：支持手动睡觉 / 叫醒，也支持自动睡觉。
- **外观与速度**：可以调整桌宠大小和动作播放速度。
- **系统托盘**：支持显示 / 隐藏、回到屏幕右下角、睡觉 / 叫醒和退出。

## 🚀 如何运行

### 运行环境

- Windows
- Windows PowerShell
- WPF、Windows Forms、Windows Script Host（由程序调用）

### 启动步骤

1. 在仓库页面点击 **Code → Download ZIP**。
2. 将 ZIP 完整解压到一个文件夹。
3. 保持根目录中的 `启动噜噜.cmd` 与 `app` 文件夹的相对位置不变。
4. 双击 `启动噜噜.cmd` 启动。

> **安全提示：** 启动器会对当前启动进程使用 PowerShell 的 `-ExecutionPolicy Bypass` 参数。运行前请先检查并确认信任项目脚本；不要运行来源不明或未经检查的修改版。

## 🖱️ 常用操作

| 操作 | 效果 |
|---|---|
| 左键按住噜噜 | 拖动桌宠 |
| 右键点击噜噜 | 打开动作和设置菜单 |
| 右键菜单 → 挥挥手 | 播放挥手动作 |
| 右键菜单 → 开心跳一下 | 播放跳跃动作 |
| 右键菜单 → 跟随鼠标看 | 开启 / 关闭鼠标跟随 |
| 右键菜单 → 自动活动 | 开启 / 关闭自动活动 |
| 右键菜单 → 自由活动频率 | 选择安静、普通或活跃 |
| 右键菜单 → 大小 / 动作速度 | 调整桌宠大小和动画速度 |
| 托盘菜单 | 显示 / 隐藏、回到屏幕右下角、睡觉 / 叫醒或退出 |

## 🌟 V2.8.0 更新重点

- 七组动作改用工程内清晰的 512×512 主素材重新组合，优先改善显示清晰度。
- WPF 图像缩放模式改为 HighQuality。
- 自由活动默认采用活跃模式，活动间隔更短、动作占比更高。
- 随机散步加入速度、持续时间、途中变速和小概率掉头。
- 随机动作会参考最近两种动作，尽量避免连续重复。
- 新增自由活动频率：安静 / 普通 / 活跃。
- 自动睡觉调整为用户无操作 120 秒后触发。

详细版本信息见 [`app/version.json`](app/version.json) 和 [`使用说明.txt`](使用说明.txt)。

## 📁 项目结构

```text
LuluPet/
├── app/
│   ├── assets/                   # 噜噜动作帧、动画素材和托盘图标
│   ├── assets_lowres_reference/  # 旧版低分辨率动作参考素材
│   ├── props/                    # 道具素材
│   ├── tools/                    # 辅助工具
│   ├── LuluPet.ps1               # 桌宠主程序
│   ├── LuluHost.ps1              # 启动与异常处理
│   ├── LuluLauncher.js           # 启动器
│   └── version.json              # 版本信息
├── docs/media/                   # README 展示素材（使用项目原始动作帧）
├── 启动噜噜.cmd
├── 使用说明.txt
└── README.md
```

## 🧰 故障排查

- 确认 `app` 文件夹没有被单独移动，且与 `启动噜噜.cmd` 保持原有相对位置。
- 如果启动失败，可查看运行时生成的 `app/logs/` 日志。
- 分享日志前，请检查并删除其中可能出现的用户名、本地路径或其他个人信息。

---

<div align="center">

**谢谢你来看看噜噜！🐾**

</div>
