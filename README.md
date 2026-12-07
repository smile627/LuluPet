# 🐾 噜噜桌宠 · LuluPet

一个运行在 Windows 桌面上的互动小伙伴。

<p align="center">
  <img src="app/assets/idle/idle_01.png" width="220" alt="噜噜桌宠">
</p>

![Version](https://img.shields.io/badge/version-2.8.0-blue)
![Platform](https://img.shields.io/badge/platform-Windows-blue)

## 功能介绍

- 支持拖动、挥手、跳跃、敬礼、害羞、思考、吃东西等动作。
- 随机散步与自由活动，支持安静、普通、活跃三种活动频率。
- 支持鼠标跟随、自动睡觉和手动唤醒。
- 支持调节桌宠大小与动画播放速度。
- 系统托盘提供显示、隐藏、归位和退出功能。

## 如何运行

本项目使用 Windows PowerShell、WPF、Windows Forms 和 Windows Script Host。

1. 在 GitHub 仓库页面点击 **Code → Download ZIP**。
2. 将压缩包完整解压。
3. 双击 `启动噜噜.cmd`。
4. 左键拖动噜噜，右键打开功能菜单。

请保留 `app` 文件夹及其内部结构，不要单独移动启动脚本。
启动器使用 Windows PowerShell 的进程级 `-ExecutionPolicy Bypass` 参数。
请在信任并检查过项目脚本后运行。

## 项目结构

```text
LuluPet/
├── app/
│   ├── assets/                   # 动画素材与托盘图标
│   ├── assets_lowres_reference/  # 旧版动作参考素材
│   ├── props/                    # 道具素材
│   ├── tools/                    # 辅助工具
│   ├── LuluPet.ps1                # 桌宠主程序
│   ├── LuluHost.ps1               # 启动及异常处理
│   ├── LuluLauncher.js            # 启动器
│   └── version.json              # 版本信息
├── 启动噜噜.cmd
├── 使用说明.txt
├── .gitignore
└── README.md
```

## 版本记录

### V2.8.0

- 使用高清主素材重组七组动作，改善显示清晰度。
- 默认采用活跃模式，随机活动更加丰富。
- 新增自由活动频率设置。
- 自动睡觉等待时间延长至 120 秒。

详细说明见 [使用说明.txt](使用说明.txt)。

## 问题排查

如果启动失败，可检查运行后自动生成的 `app/logs/` 中的日志。
分享日志前请删除个人路径、用户名等敏感信息。
