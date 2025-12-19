
# YouTube 视频监控下载器 (Chrome Cookie + Node Runtime)

本项目实现一个 **基于 Python 的 YouTube 视频监控下载器**，支持：

* 使用 Chrome 登录的 Cookie 自动下载 YouTube 视频
* 支持播放列表和单视频
* Node.js JavaScript runtime 提升解析成功率
* 可在 fnOS/Linux 和 macOS 上运行
* 自动记录已下载视频，避免重复下载

---

## 📂 目录结构

```
your_base_dir/
├─ Download/           # 下载的视频存放目录
├─ config/             # 配置文件目录
│  ├─ dl.txt           # 视频/播放列表 URL 列表
│  ├─ downloaded.txt   # 已下载视频 ID 记录
│  └─ monitor.log      # 日志文件
├─ bin/
│  └─ yt-dlp           # yt-dlp 可执行文件
└─ monitor.py          # 主监控脚本
```

---

## ⚙️ 系统要求

* **Linux / fnOS**：

  * Python3 + pip
  * ffmpeg
  * curl
  * nodejs + npm
* **macOS**：

  * Python3
  * ffmpeg
  * curl
  * node (通过 Homebrew 安装)

> monitor.py 使用 `--js-runtimes node` 解析 YouTube 页面，确保 Node 已安装。

---

## 💻 安装

1. 克隆或下载本仓库到任意目录，例如 `~/youtube-monitor`
2. 执行安装脚本：

```bash
cd ~/youtube-monitor
chmod +x install.sh
./install.sh
```

安装脚本会：

* 自动创建目录：`Download/`、`config/`、`bin/`
* 安装 yt-dlp 到 `bin/`
* 安装必要依赖（Linux/macOS 自动识别）
* 写入稳定版本 `monitor.py`
* 初始化配置文件：`dl.txt`、`downloaded.txt`、`monitor.log`

---

## 📝 配置

### 添加下载任务

编辑 `config/dl.txt`，每行填入一个 YouTube 视频或播放列表 URL，例如：

```
https://www.youtube.com/watch?v=KXgaSaME-Ms
https://www.youtube.com/playlist?list=PLxxxxxxx
```

> 监控脚本会按顺序处理列表，下载完成的视频 ID 会写入 `downloaded.txt`，避免重复下载。

### Chrome Cookie

* 确保 Chrome 已登录 YouTube
* 不要使用无痕模式
* monitor.py 会自动从 Chrome 导出 Cookie，无需手动操作

---

## ▶️ 启动监控

```bash
cd ~/youtube-monitor
python3 monitor.py
```

* 脚本会循环读取 `dl.txt`，自动下载新的视频或播放列表
* 风控或 Cookie 过期时会暂停并提示刷新 Chrome 登录

---

## ⏱️ 日志

* `config/monitor.log`：实时记录下载日志
* 日志包括：

  * 下载开始/完成
  * 风控或 Cookie 错误提示
  * 已下载视频跳过提示

---

## 🔄 自动守护运行（可选）

* **Linux / fnOS**：可使用 systemd 创建服务
* **macOS**：可使用 launchd 创建守护进程

示例 systemd 文件：

```ini
[Unit]
Description=YouTube Monitor

[Service]
Type=simple
WorkingDirectory=/path/to/your_base_dir
ExecStart=/usr/bin/python3 monitor.py
Restart=always

[Install]
WantedBy=multi-user.target
```

保存为 `youtube-monitor.service`，然后启用：

```bash
sudo systemctl daemon-reload
sudo systemctl enable youtube-monitor
sudo systemctl start youtube-monitor
```

---

## ⚠️ 注意事项

1. 使用前确保 Chrome 已登录 YouTube，非无痕模式
2. Node.js 必须可用，用于 yt-dlp JavaScript 解析
3. 下载路径和日志路径均在当前目录下，可直接备份或迁移
4. yt-dlp 会自动处理播放列表和单视频，支持 `bv*+ba/b` 格式

---

## 📌 总结

* 脚本轻量、独立运行，无需全局安装 Python 库
* 支持 Chrome 自动 Cookie，适应 YouTube 风控
* 支持 fnOS / Linux / macOS
* 自动记录已下载视频，避免重复下载

