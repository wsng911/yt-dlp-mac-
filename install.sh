cat > install.sh <<'EOF'
#!/usr/bin/env bash
set -e

echo "======================================="
echo " YouTube yt-dlp Python Monitor Installer"
echo " (Chrome Cookie + Node Runtime Edition)"
echo "======================================="

# =====================================================
# 基础路径（当前目录）
# =====================================================
BASE_DIR="$(pwd)"
DOWNLOAD_DIR="$BASE_DIR/Download"
CONFIG_DIR="$BASE_DIR/config"
BIN_DIR="$BASE_DIR/bin"

echo "[*] 安装目录：$BASE_DIR"

# =====================================================
# 系统识别
# =====================================================
OS="$(uname -s)"

# =====================================================
# 安装系统依赖
# =====================================================
echo "[*] 安装系统依赖…"

if [[ "$OS" == "Linux" ]]; then
    sudo apt update
    sudo apt install -y python3 python3-pip ffmpeg curl nodejs npm
else
    command -v brew >/dev/null || {
        echo "❌ 未检测到 Homebrew，请先安装 Homebrew"
        exit 1
    }
    brew install python ffmpeg curl node
fi

# =====================================================
# 创建目录
# =====================================================
echo "[*] 创建目录结构…"
mkdir -p "$DOWNLOAD_DIR" "$CONFIG_DIR" "$BIN_DIR"

# =====================================================
# 安装 yt-dlp
# =====================================================
echo "[*] 安装 yt-dlp…"
curl -L https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp \
    -o "$BIN_DIR/yt-dlp"
chmod +x "$BIN_DIR/yt-dlp"

# =====================================================
# 写入 monitor.py（实战稳定版）
# =====================================================
echo "[*] 写入 monitor.py…"

cat > "$BASE_DIR/monitor.py" << 'PYEOF'
import os
import subprocess
import time
import json

BASE_DIR = os.path.dirname(os.path.abspath(__file__))

DOWNLOAD_DIR = os.path.join(BASE_DIR, "Download")
CONFIG_DIR   = os.path.join(BASE_DIR, "config")
BIN_DIR      = os.path.join(BASE_DIR, "bin")

YTDLP = os.path.join(BIN_DIR, "yt-dlp")

URL_FILE = os.path.join(CONFIG_DIR, "dl.txt")
LOG_FILE = os.path.join(CONFIG_DIR, "monitor.log")
DOWN_DB  = os.path.join(CONFIG_DIR, "downloaded.txt")

RETRY_INTERVAL = 30

for d in (DOWNLOAD_DIR, CONFIG_DIR, BIN_DIR):
    os.makedirs(d, exist_ok=True)
for f in (URL_FILE, LOG_FILE, DOWN_DB):
    open(f, "a").close()

def log(msg):
    line = f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] {msg}"
    print(line, flush=True)
    with open(LOG_FILE, "a", encoding="utf-8") as f:
        f.write(line + "\n")

def run(cmd):
    return subprocess.run(cmd, text=True, capture_output=True)

def is_downloaded(vid):
    with open(DOWN_DB) as f:
        return vid in f.read().splitlines()

def mark_downloaded(vid):
    with open(DOWN_DB, "a") as f:
        f.write(vid + "\n")

COMMON_ARGS = [
    "--js-runtimes", "node",
    "--cookies-from-browser", "chrome",
    "--force-ipv4",
    "-N", "1",
    "--user-agent",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) "
    "Chrome/120.0.0.0 Safari/537.36",
    "--referer", "https://www.youtube.com/"
]

def get_info(url):
    r = run([YTDLP, *COMMON_ARGS, "--dump-single-json", url])
    if r.returncode != 0 or not r.stdout.strip():
        return None
    try:
        return json.loads(r.stdout)
    except:
        return None

def wait_cookie():
    while True:
        log("⏸️ 风控中，请刷新 Chrome 的 YouTube 登录…")
        time.sleep(RETRY_INTERVAL)
        test = run([YTDLP, *COMMON_ARGS, "--simulate", "https://www.youtube.com"])
        if test.returncode == 0:
            log("🚀 Cookie 已恢复")
            return

def download_video(url, channel, playlist=None):
    info = get_info(url)
    if not info:
        log("❌ 获取视频信息失败")
        return "BLOCKED"

    vid = info.get("id")
    title = info.get("title", "Unknown")

    if is_downloaded(vid):
        log(f"⏭️ 已下载：{title}")
        return "OK"

    folder = playlist or "频道单独视频"
    out_dir = os.path.join(DOWNLOAD_DIR, channel, folder)
    os.makedirs(out_dir, exist_ok=True)

    log(f"⬇️ 下载：{title}")

    cmd = [
        YTDLP,
        *COMMON_ARGS,
        "--merge-output-format", "mp4",
        "-f", "bv*+ba/b",
        "-o", f"{out_dir}/%(upload_date)s_%(title)s.%(ext)s",
        url
    ]

    p = subprocess.run(cmd, text=True, capture_output=True)

    if p.returncode == 0:
        mark_downloaded(vid)
        log("✅ 下载完成")
        return "OK"

    log("⛔ 下载失败（风控）")
    return "BLOCKED"

log("🟢 Monitor 启动（Chrome Cookie + Node Runtime）")

while True:
    with open(URL_FILE) as f:
        urls = [u.strip() for u in f if u.strip()]

    if not urls:
        time.sleep(5)
        continue

    url = urls[0]
    log(f"📌 处理：{url}")

    info = get_info(url)

    if info and info.get("_type") == "playlist":
        ch = info.get("channel", "Unknown")
        pl = info.get("title", "播放列表")
        for e in info.get("entries", []):
            r = download_video(
                f"https://www.youtube.com/watch?v={e['id']}",
                ch,
                pl
            )
            if r != "OK":
                wait_cookie()
    else:
        ch = info.get("channel", "Unknown") if info else "Unknown"
        r = download_video(url, ch)
        if r != "OK":
            wait_cookie()

    with open(URL_FILE, "w") as f:
        f.write("\n".join(urls[1:]))

    log("🧹 当前任务完成")
PYEOF

chmod +x "$BASE_DIR/monitor.py"

# =====================================================
# 初始化配置文件
# =====================================================
touch "$CONFIG_DIR/dl.txt" \
      "$CONFIG_DIR/downloaded.txt" \
      "$CONFIG_DIR/monitor.log"

echo "======================================="
echo " ✅ 安装完成"
echo "======================================="
echo "📌 启动方式："
echo "cd $BASE_DIR && python3 monitor.py"
echo "📌 使用前请确保："
echo "  - Chrome 已登录 YouTube"
echo "  - Chrome 非无痕模式"
echo "======================================="
EOF

chmod +x install.sh
./install.sh
