# ============================================================
# 环境变量设置脚本 (Windows PowerShell)
#
# 用法 (在当前 PowerShell 窗口生效):
#   . .\set_env.ps1
#
# 注意:
#   - 前面的点 (.) 不能省略, 否则变量不会留在当前会话
#   - 若提示"禁止运行脚本", 先执行:
#       Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#   - 用 $env:X 设置只影响当前会话; 想永久生效用 [Environment]::SetEnvironmentVariable(..., 'User')
#   - 若你更想用 .env 文件, 直接 cp .env.example .env 填好即可,
#     gen_video.py 会自动读取, 无需本脚本
# ============================================================

# ---------- 必填: 在这里填写 ----------
if (-not $env:ZZG_VIDEO_API_KEY)  { $env:ZZG_VIDEO_API_KEY  = "sk-your-key-here" }
if (-not $env:ZZG_VIDEO_BASE_URL) { $env:ZZG_VIDEO_BASE_URL = "https://api.zhizengzeng.com/v1" }

# ---------- 可选 ----------
if (-not $env:ZZG_VIDEO_MODEL)   { $env:ZZG_VIDEO_MODEL   = "gpt-6.3-astra" }
if (-not $env:ZZG_VIDEO_SECONDS) { $env:ZZG_VIDEO_SECONDS = "15" }
if (-not $env:ZZG_VIDEO_SIZE)    { $env:ZZG_VIDEO_SIZE    = "1920x1080" }

# ---------- 代理 (按需取消注释) ----------
# $env:HTTPS_PROXY = "http://proxysysx.beijing.itsec.honor.com:8080"
# $env:HTTP_PROXY  = "http://proxysysx.beijing.itsec.honor.com:8080"

# ---------- 校验 ----------
if (-not $env:ZZG_VIDEO_API_KEY -or $env:ZZG_VIDEO_API_KEY -eq "sk-your-key-here") {
    Write-Host "[x] ZZG_VIDEO_API_KEY 未填写" -ForegroundColor Red
    Write-Host ""
    Write-Host "请编辑 set_env.ps1 填入 key, 或执行:"
    Write-Host '  $env:ZZG_VIDEO_API_KEY="sk-xxx"'
} else {
    $masked = $env:ZZG_VIDEO_API_KEY.Substring(0, [Math]::Min(6, $env:ZZG_VIDEO_API_KEY.Length)) + "...(已脱敏)"
    Write-Host "[ok] 环境变量已就绪" -ForegroundColor Green
    Write-Host "     BASE_URL = $env:ZZG_VIDEO_BASE_URL"
    Write-Host "     MODEL    = $env:ZZG_VIDEO_MODEL"
    Write-Host "     SIZE     = $env:ZZG_VIDEO_SIZE"
    Write-Host "     SECONDS  = $env:ZZG_VIDEO_SECONDS"
    Write-Host "     API_KEY  = $masked"
}
