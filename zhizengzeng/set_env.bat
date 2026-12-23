@echo off
REM ============================================================
REM 环境变量设置脚本 (Windows CMD)
REM
REM 用法 (在当前 CMD 窗口生效):
REM   set_env.bat
REM
REM 注意:
REM   - 用 set 设置的是"当前窗口"的变量, 关掉窗口即失效
REM   - 想永久生效用 setx (但 setx 只影响"新开"的窗口)
REM   - 若你更想用 .env 文件, 直接 copy .env.example .env 填好即可,
REM     gen_video.py 会自动读取, 无需本脚本
REM
REM PowerShell 用户请改用 set_env.ps1
REM ============================================================

REM ---------- 必填: 在这里填写 ----------
if "%ZZG_VIDEO_API_KEY%"=="" set "ZZG_VIDEO_API_KEY=sk-your-key-here"
if "%ZZG_VIDEO_BASE_URL%"=="" set "ZZG_VIDEO_BASE_URL=https://api.zhizengzeng.com/v1"

REM ---------- 可选 ----------
if "%ZZG_VIDEO_MODEL%"==""    set "ZZG_VIDEO_MODEL=gpt-6.3-astra"
if "%ZZG_VIDEO_SECONDS%"==""  set "ZZG_VIDEO_SECONDS=15"
if "%ZZG_VIDEO_SIZE%"==""     set "ZZG_VIDEO_SIZE=1920x1080"

REM ---------- 代理 (按需取消注释) ----------
REM set "HTTPS_PROXY=http://proxysysx.beijing.itsec.honor.com:8080"
REM set "HTTP_PROXY=http://proxysysx.beijing.itsec.honor.com:8080"

REM ---------- 校验 ----------
if "%ZZG_VIDEO_API_KEY%"=="sk-your-key-here" goto :nokey
if "%ZZG_VIDEO_API_KEY%"=="" goto :nokey

echo [ok] 环境变量已就绪
echo      BASE_URL = %ZZG_VIDEO_BASE_URL%
echo      MODEL    = %ZZG_VIDEO_MODEL%
echo      SIZE     = %ZZG_VIDEO_SIZE%
echo      SECONDS  = %ZZG_VIDEO_SECONDS%
echo      API_KEY  = %ZZG_VIDEO_API_KEY:~0,6%...(已脱敏)
goto :eof

:nokey
echo [x] ZZG_VIDEO_API_KEY 未填写
echo.
echo 请编辑 set_env.bat 填入 key, 或手动执行:
echo   set ZZG_VIDEO_API_KEY=sk-xxx
echo   set ZZG_VIDEO_BASE_URL=https://api.zhizengzeng.com/v1
goto :eof
