#!/usr/bin/env bash
# ============================================================
# 环境变量设置脚本 (Linux / macOS)
#
# 用法 (关键: 必须用 source 执行, 否则变量不会留在当前 shell):
#   source set_env.sh
#   . ./set_env.sh
#
# 也可以只检查当前环境是否齐全:
#   bash set_env.sh --check
#
# 说明:
#   - 本脚本只是把变量 export 到当前 shell, 不修改 ~/.bashrc
#   - 若你更想用 .env 文件, 直接 cp .env.example .env 填好即可,
#     gen_video.py 会自动读取, 无需本脚本
# ============================================================

# ---------- 必填: 在这里填写 ----------
ZZG_VIDEO_API_KEY="${ZZG_VIDEO_API_KEY:-sk-your-key-here}"
ZZG_VIDEO_BASE_URL="${ZZG_VIDEO_BASE_URL:-https://api.zhizengzeng.com/v1}"

# ---------- 可选 ----------
ZZG_VIDEO_MODEL="${ZZG_VIDEO_MODEL:-gpt-6.3-astra}"
ZZG_VIDEO_SECONDS="${ZZG_VIDEO_SECONDS:-15}"
ZZG_VIDEO_SIZE="${ZZG_VIDEO_SIZE:-1920x1080}"

# ---------- 代理 (按需取消注释) ----------
# export HTTPS_PROXY="http://proxysysx.beijing.itsec.honor.com:8080"
# export HTTP_PROXY="http://proxysysx.beijing.itsec.honor.com:8080"

export ZZG_VIDEO_API_KEY ZZG_VIDEO_BASE_URL ZZG_VIDEO_MODEL \
       ZZG_VIDEO_SECONDS ZZG_VIDEO_SIZE

# ---------- 校验 ----------
_check() {
    local ok=0
    if [ -z "$ZZG_VIDEO_API_KEY" ] || [ "$ZZG_VIDEO_API_KEY" = "sk-your-key-here" ]; then
        echo "[x] ZZG_VIDEO_API_KEY 未填写" >&2; ok=1
    fi
    if [ -z "$ZZG_VIDEO_BASE_URL" ]; then
        echo "[x] ZZG_VIDEO_BASE_URL 未填写" >&2; ok=1
    fi
    if [ "$ok" -ne 0 ]; then
        echo "" >&2
        echo "请编辑 $(basename "$0") 填入 key, 或导出后重试:" >&2
        echo "  export ZZG_VIDEO_API_KEY=sk-xxx" >&2
        return 1
    fi
    echo "[ok] 环境变量已就绪"
    echo "     BASE_URL = $ZZG_VIDEO_BASE_URL"
    echo "     MODEL    = $ZZG_VIDEO_MODEL"
    echo "     SIZE     = $ZZG_VIDEO_SIZE"
    echo "     SECONDS  = $ZZG_VIDEO_SECONDS"
    echo "     API_KEY  = ${ZZG_VIDEO_API_KEY:0:6}...${ZZG_VIDEO_API_KEY: -4} (已脱敏)"
    return 0
}

# 若被 bash 直接执行 (非 source), 提示正确用法
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    case "${1:-}" in
        --check) _check; exit $? ;;
        *)
            _check || true
            echo ""
            echo "注意: 你是用 bash 直接执行的, 变量不会留在当前 shell。"
            echo "      请改用:  source set_env.sh"
            exit 0
            ;;
    esac
else
    [ "${1:-}" = "--quiet" ] || _check
fi
