"""用 gpt-6.3-astra 生成「K-pop 5 人舞蹈练习室」评测视频。

设计目标 (影像算法验证用, 不是 MV):
    - 5 人稳定, 身份可区分且遮挡前后一致
    - 固定机位, 一镜到底, 无运镜/切镜
    - 前排距相机 2~3 米, 人脸清晰
    - 真实多人遮挡 + 交叉走位

环境变量 (独立命名, 避免与其它工程相撞):
    ZZG_VIDEO_API_KEY     必填, 鉴权 key
    ZZG_VIDEO_BASE_URL    必填, 形如 https://xxx/v1
  以下可选, 缺省用代码里的默认值:
    ZZG_VIDEO_MODEL       默认 gpt-6.3-astra
    ZZG_VIDEO_SECONDS     默认 15  (若服务端不支持 15s, 需按平台文档改)
    ZZG_VIDEO_SIZE        默认 1920x1080 (人脸像素密度更高; 服务端不支持时改 1280x720)

配置方式 (三选一, 优先级从高到低):
    1. 系统环境变量  export ZZG_VIDEO_API_KEY=sk-xxx   (Windows: set / setx)
    2. 同目录 .env 文件: cp .env.example .env 后填写 (脚本启动自动读取)
    3. 命令行 --env-file 指定其它路径的 .env

用法:
    cp .env.example .env && vim .env   # 填好 key 和 url
    python gen_video.py                # 真正创建任务 (会先做网络预检)
    python gen_video.py --dry-run      # 只打印将要发送的请求, 不调用 API
    python gen_video.py --reference dancer5.jpg   # 用 5 人参考图锁定身份
    python gen_video.py --no-proxy     # 绕开代理直连 (本机可直连时才有效)
    python gen_video.py --skip-preflight          # 跳过网络预检
    python gen_video.py --env-file /path/to/.env  # 指定配置文件

网络报错排查:
    若出现 [SSL: WRONG_VERSION_NUMBER], 通常是企业安全网关/代理拦截了目标域名
    (返回 403 "Content Filter - Access Denied", 或 CONNECT 隧道建立后不回 TLS 握手).
    脚本会给出可操作的提示; 也会在发请求前先做一次 preflight 探测.
"""

import argparse
import json
import mimetypes
import os
import sys
import time
from datetime import datetime
from pathlib import Path

import requests

# ===============================
# .env 自动加载 (零依赖, 兼容 Linux/Windows)
# ===============================
# 在读取任何配置之前先加载, 这样 API_KEY / BASE_URL 等才能取到 .env 里的值。
# 规则:
#   1. 优先读脚本同目录的 .env; 也支持 --env-file 指定其它路径 (见 main)
#   2. 已存在的系统环境变量优先, 不会被 .env 覆盖 (方便临时 export 覆盖)
#   3. 支持 # 注释、空行、export 前缀、值两侧引号、Windows CRLF


def _strip_quotes(v):
    if len(v) >= 2 and v[0] == v[-1] and v[0] in ("'", '"'):
        return v[1:-1]
    return v


def load_dotenv(env_path=None):
    """读取 .env -> os.environ (不覆盖已存在的变量). 返回实际加载的路径或 None."""
    p = Path(env_path) if env_path else Path(__file__).resolve().parent / ".env"
    if not p.is_file():
        return None
    loaded = 0
    try:
        # utf-8-sig 兼容 Windows 记事本保存的 BOM
        text = p.read_text(encoding="utf-8-sig")
    except OSError as e:
        print(f"[env] 读取失败 {p}: {e}", file=sys.stderr)
        return None

    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[len("export "):].strip()
        if "=" not in line:
            continue
        key, val = line.split("=", 1)
        key = key.strip()
        val = _strip_quotes(val.strip())
        if not key:
            continue
        if key not in os.environ:          # 系统环境变量优先
            os.environ[key] = val
            loaded += 1
    print(f"[env] 已加载 {p} ({loaded} 项, 已存在的系统变量不覆盖)")
    return str(p)


# 先处理 --env-file (若有), 再加载默认 .env, 最后才读取配置
def _preload_env():
    """在读取配置常量前, 从命令行里捞 --env-file 并加载."""
    env_file = None
    argv = sys.argv[1:]
    for i, a in enumerate(argv):
        if a == "--env-file" and i + 1 < len(argv):
            env_file = argv[i + 1]
        elif a.startswith("--env-file="):
            env_file = a.split("=", 1)[1]
    if env_file:
        load_dotenv(env_file)
    load_dotenv()          # 默认 .env (已存在变量不覆盖)


_preload_env()

# ===============================
# 配置区域
# ===============================

API_KEY = os.environ.get("ZZG_VIDEO_API_KEY")
BASE_URL = (os.environ.get("ZZG_VIDEO_BASE_URL") or "").rstrip("/")

MODEL_NAME = os.environ.get("ZZG_VIDEO_MODEL", "gpt-6.3-astra")

# 时长: 需求是 15s。部分平台只支持 4/8/12 等固定档位, 若报错请按平台文档调整。
SECONDS = os.environ.get("ZZG_VIDEO_SECONDS", "15")

# 分辨率: 5 人在 2~3m 同时入镜, 1080p 下人脸像素更多, 更利于后续检测/识别评测。
# 若平台只支持 720p, 用 ZZG_VIDEO_SIZE=1280x720 覆盖。
SIZE = os.environ.get("ZZG_VIDEO_SIZE", "1920x1080")

# 可选随机种子 (部分平台支持), 用于复现同一段编舞; 不需要时留空。
SEED = None

# 参考图 (可选): 建议放一张「同 5 人、同练习室、同服装」的广角站姿图。
# 图生视频通常把该图作为首帧, 对身份一致性帮助很大; 纯文生视频时设为 None。
REFERENCE_IMAGE = None

# 负向提示词: 若平台不接受该字段, 把 USE_NEGATIVE_PROMPT 置 False 即可。
USE_NEGATIVE_PROMPT = True

SAVE_DIR = "outputs"
SAVE_PATH = None          # None -> outputs/kpop_5d_<时间戳>.mp4

POLL_INTERVAL = 10        # 轮询间隔(秒)
MAX_WAIT_TIME = 3600      # 15s 视频生成较慢, 默认最多等 60 分钟


# ===============================
# 提示词
# ===============================
# 关键点:
#   1. 明确「练习室直拍 / 一镜到底」, 排除 MV 风格的运镜、切镜、特写、景深变化
#   2. 固定 5 人 + 外貌区分, 便于遮挡前后做身份一致性核对
#   3. 显式列出四类遮挡 + 三类走位, 让模型有明确动作目标
#   4. 明确距离与人脸清晰度要求, 避免模型给全景导致人脸过小

PROMPT = """
【视频类型】K-pop 舞蹈练习室直拍（Dance Practice），一镜到底，不是 MV。
【时长与镜头】15 秒连续拍摄，全程固定机位、三脚架锁定，相机正对舞者，与人眼同高；
中景到全身构图（从头顶到膝盖），画面不推近也不拉远。
【人物】画面中始终恰好 5 名舞者，不出现第 6 个人，中途没有人离场或入场。
5 人外形区分明显：发型分别为短发、高马尾、丸子头、齐肩卷发、短寸；
上衣颜色分别为白、黑、红、蓝、黄；下装各不相同，便于区分身份。
【距离与清晰度】前排舞者距离相机 2 到 3 米，人脸正面清晰可见，五官、眼睛、皮肤纹理可辨；
五张脸同时保持清晰，无运动模糊，无虚焦，景深充足。
【走位与遮挡】编舞包含前后排站位互换、左右交叉穿行、中心位轮换；
过程中出现真实的多人大面积遮挡：
局部遮挡（手臂或肩膀挡住他人半边脸）、
完全遮挡（舞者从另一人身后完全消失 0.5 到 1 秒）、
连续遮挡（多名舞者依次从镜头前走过）、
以及遮挡后重新出现。
【身份一致性】被遮挡前与重新出现后，同一名舞者的脸、发型、服装颜色、体态保持完全一致，
不换脸、不变形、不融合。
【光线与画面】练习室均匀柔和的顶光与侧光，无强烈阴影，无频闪；
浅色墙面与木质地板，背景简洁，无镜子反光干扰；
画面干净，无文字、无字幕、无水印、无 logo。
【动作】整齐的 K-pop 编舞动作，节奏适中，动作幅度清晰；
不做高速旋转或剧烈甩头，避免人脸模糊。
【禁止项】禁止运镜（推、拉、摇、移、跟拍），禁止变焦，禁止切镜，禁止转场，
禁止慢动作，禁止景深变化，禁止自动对焦呼吸，禁止镜头畸变，
禁止人物数量变化，禁止脸部替换或融脸。
""".strip()

# 英文版备选 (部分视频模型英文指令遵循更好)。
# 需要时把 PROMPT 换成 PROMPT_EN 即可。
PROMPT_EN = """
K-pop dance practice room video, one continuous 15-second take,
locked-off tripod camera, eye level, facing the dancers,
medium-to-full shot from head to knees, no push-in or pull-back.

Exactly five dancers at all times, no one enters or leaves, no sixth person.
Five clearly distinct identities: hairstyles = short crop, high ponytail, bun,
shoulder-length curly, buzz cut; tops = white, black, red, blue, yellow;
different bottoms. Distinct outfits help identity tracking.

Front row stands 2 to 3 meters from the camera.
All five faces are sharp and clearly visible at the same time: facial features,
eyes and skin texture discernible, no motion blur, no defocus.

Choreography includes front-row and back-row swaps, left-right crossings,
and center-position rotation, with real multi-person occlusion:
partial occlusion (an arm or shoulder covering half of another dancer's face),
full occlusion (a dancer completely hidden behind another for 0.5 to 1 second),
consecutive occlusion (several dancers passing in front of the camera),
and re-appearance after occlusion.

Identity consistency: each dancer's face, hairstyle, clothing color and body
proportions stay identical before occlusion and after re-appearance,
no face swapping, no morphing, no blending.

Even soft studio lighting, no harsh shadows, no flicker.
Light-colored wall and wooden floor, clean minimal background,
no mirror reflections, no text, no subtitles, no watermark, no logo.

Clean synchronized K-pop choreography, moderate tempo, clear movement,
no fast spins, no violent head whips.

Forbidden: camera movement (pan, tilt, dolly, tracking), zoom, cuts, transitions,
slow motion, depth-of-field changes, focus hunting, lens distortion,
changing number of people, face replacement or blending.
""".strip()

NEGATIVE_PROMPT = (
    "camera movement, pan, tilt, zoom, dolly, tracking shot, handheld shake, "
    "cut, transition, multiple shots, slow motion, depth of field change, "
    "focus hunting, motion blur, defocused face, blurry face, "
    "extra person, missing person, person entering, person leaving, "
    "sixth person, crowd, face swap, morphing, face blending, flicker, "
    "text, subtitle, watermark, logo, mirror reflection, heavy shadow, "
    "fast spin, head whip, low resolution, distorted face"
)


# ===============================
# 通用工具
# ===============================

def _require_env():
    missing = [n for n in ("ZZG_VIDEO_API_KEY", "ZZG_VIDEO_BASE_URL") if not os.environ.get(n)]
    if missing:
        sys.exit(
            "缺少环境变量: " + ", ".join(missing) + "\n"
            "请先设置, 例如:\n"
            "  export ZZG_VIDEO_API_KEY=sk-xxx\n"
            "  export ZZG_VIDEO_BASE_URL=https://xxx/v1"
        )


def _output_path():
    if SAVE_PATH:
        return SAVE_PATH
    os.makedirs(SAVE_DIR, exist_ok=True)
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    return os.path.join(SAVE_DIR, f"kpop_5d_{ts}.mp4")


def _request_with_retry(method, url, retries=3, **kwargs):
    """网络抖动重试; 4xx 不重试 (参数错误重试无意义).

    SSL / DNS / 连接类错误重试无意义 (多半是网关拦截), 直接抛给调用方友好提示.
    """
    last = None
    for i in range(retries):
        try:
            return requests.request(method, url, **kwargs)
        except requests.exceptions.SSLError as e:
            _die_for_ssl(e, url)
        except requests.ConnectionError as e:
            # ConnectionError 也可能包着 SSLError, 先判断
            if "WRONG_VERSION_NUMBER" in str(e) or "SSL" in str(e):
                _die_for_ssl(e, url)
            last = e
            if i < retries - 1:
                wait = 5 * (i + 1)
                print(f"[retry] {method} {url} 失败: {e}; {wait}s 后重试 ({i+1}/{retries})")
                time.sleep(wait)
        except requests.Timeout as e:
            last = e
            if i < retries - 1:
                wait = 5 * (i + 1)
                print(f"[retry] {method} {url} 超时; {wait}s 后重试 ({i+1}/{retries})")
                time.sleep(wait)
    raise last


def _die_for_ssl(err, url):
    """SSL 握手被中间设备打断 -> 给出可操作的排查提示, 而不是抛裸 SSLError."""
    msg = str(err)
    print("=" * 70, file=sys.stderr)
    if "WRONG_VERSION_NUMBER" in msg:
        print("【网络错误】TLS 握手被中断, 通常不是证书/协议版本问题,", file=sys.stderr)
        print("          而是代理或企业安全网关拦截了该域名。", file=sys.stderr)
        print(f"  目标: {url}", file=sys.stderr)
        print("  常见原因:", file=sys.stderr)
        print("    1) 公司内容过滤网关拦截(返回 403 'Content Filter - Access Denied')", file=sys.stderr)
        print("    2) 代理隧道建立后网关不回 TLS 握手(只回几字节)", file=sys.stderr)
        print("  处理办法:", file=sys.stderr)
        print("    - 找 IT 把该域名加入网络白名单", file=sys.stderr)
        print("    - 换一台能正常出网的机器运行", file=sys.stderr)
        print("    - 若本机可直连, 加 --no-proxy 绕开代理", file=sys.stderr)
        print("    - 或有其它可用代理: export https_proxy=http://ip:port", file=sys.stderr)
    else:
        print(f"【网络错误】SSL 握手失败: {msg}", file=sys.stderr)
        print(f"  目标: {url}", file=sys.stderr)
    print("=" * 70, file=sys.stderr)
    sys.exit(2)


def preflight():
    """发真实请求前先探测网络可达性, 把网关拦截翻译成人话."""
    print(f"[preflight] 探测 {BASE_URL} ...", flush=True)
    try:
        # 用一个一定存在的路径探测, 只看能否完成 TLS 握手
        requests.get(f"{BASE_URL}/models", timeout=15)
        print("[preflight] OK")
        return
    except requests.exceptions.SSLError as e:
        _die_for_ssl(e, BASE_URL)
    except requests.ConnectionError as e:
        if "WRONG_VERSION_NUMBER" in str(e) or "SSL" in str(e):
            _die_for_ssl(e, BASE_URL)
        print("=" * 70, file=sys.stderr)
        print(f"【网络错误】无法连接到 {BASE_URL}", file=sys.stderr)
        print(f"  {e}", file=sys.stderr)
        print("  检查: 网络出口是否可达 / 是否需要代理 / 若本机可直连试 --no-proxy",
              file=sys.stderr)
        print("=" * 70, file=sys.stderr)
        sys.exit(2)
    except requests.Timeout:
        print("=" * 70, file=sys.stderr)
        print(f"【网络错误】连接 {BASE_URL} 超时", file=sys.stderr)
        print("  直连超时说明出口不通; 若应走代理, 确认 https_proxy 已设置",
              file=sys.stderr)
        print("=" * 70, file=sys.stderr)
        sys.exit(2)


def _apply_no_proxy():
    """--no-proxy: 清掉代理环境变量, 走直连.

    注意 requests 会读环境变量; 这里同时清 subprocess 可见的变量并显式设置
    session 级的 trust_env=False 不必要, 因为本脚本只用 requests.request.
    """
    for k in ("http_proxy", "https_proxy", "HTTP_PROXY", "HTTPS_PROXY",
              "all_proxy", "ALL_PROXY"):
        os.environ.pop(k, None)
    os.environ["NO_PROXY"] = "*"
    os.environ["no_proxy"] = "*"
    print("[no-proxy] 已清空代理环境变量, 本次直连", flush=True)


# ===============================
# 1. 创建视频生成任务
# ===============================

def create_video(dry_run=False):
    url = f"{BASE_URL}/videos"
    headers = {"Authorization": f"Bearer {API_KEY}"}

    data = {
        "model": MODEL_NAME,
        "prompt": PROMPT,
        "size": SIZE,
        "seconds": SECONDS,
    }
    if USE_NEGATIVE_PROMPT and NEGATIVE_PROMPT:
        data["negative_prompt"] = NEGATIVE_PROMPT
    if SEED is not None:
        data["seed"] = str(SEED)

    if dry_run:
        print("=" * 70)
        print("[dry-run] POST", url)
        print("[dry-run] model  :", MODEL_NAME)
        print("[dry-run] size   :", SIZE)
        print("[dry-run] seconds:", SECONDS)
        print("[dry-run] 参考图 :", REFERENCE_IMAGE or "(无, 纯文生视频)")
        print("[dry-run] prompt :")
        print(PROMPT)
        print("[dry-run] negative_prompt:", NEGATIVE_PROMPT if USE_NEGATIVE_PROMPT else "(不发)")
        print("=" * 70)
        return None

    if REFERENCE_IMAGE:
        if not os.path.isfile(REFERENCE_IMAGE):
            sys.exit(f"参考图不存在: {REFERENCE_IMAGE}")
        mime = mimetypes.guess_type(REFERENCE_IMAGE)[0] or "image/jpeg"
        with open(REFERENCE_IMAGE, "rb") as f:
            files = {
                # 表单字段 + 文件字段混传: requests 里文件字段必须走 files
                **{k: (None, v) for k, v in data.items()},
                "input_reference": (os.path.basename(REFERENCE_IMAGE), f, mime),
            }
            response = _request_with_retry("POST", url, headers=headers, files=files, timeout=180)
    else:
        files = {k: (None, v) for k, v in data.items()}
        response = _request_with_retry("POST", url, headers=headers, files=files, timeout=180)

    print("创建任务状态码:", response.status_code)
    print("创建任务返回:", response.text)
    response.raise_for_status()

    result = response.json()
    if "id" not in result:
        sys.exit("返回中没有 id 字段, 无法继续轮询: " + json.dumps(result, ensure_ascii=False))
    return result["id"]


# ===============================
# 2. 查询视频生成状态
# ===============================

def query_video(video_id):
    url = f"{BASE_URL}/videos/{video_id}"
    headers = {"Authorization": f"Bearer {API_KEY}"}
    response = _request_with_retry("GET", url, headers=headers, timeout=60)
    response.raise_for_status()
    return response.json()


# ===============================
# 3. 等待生成完成
# ===============================

def wait_video(video_id):
    start = time.monotonic()
    while True:
        result = query_video(video_id)
        status = result.get("status")
        progress = result.get("progress", 0)
        elapsed = time.monotonic() - start
        print(f"任务状态: {status} | 进度: {progress}% | 耗时: {elapsed:.1f}s")

        if status == "completed":
            print("视频生成完成！")
            print(json.dumps(result, ensure_ascii=False, indent=4))
            return result

        if status in ("failed", "cancelled", "canceled"):
            raise RuntimeError(json.dumps(result, ensure_ascii=False))

        if elapsed > MAX_WAIT_TIME:
            raise TimeoutError(f"等待视频生成超时 ({MAX_WAIT_TIME}s)")

        time.sleep(POLL_INTERVAL)


# ===============================
# 4. 下载视频
# ===============================

def download_video(video_id, save_path):
    url = f"{BASE_URL}/videos/{video_id}/content"
    headers = {"Authorization": f"Bearer {API_KEY}"}

    with requests.get(url, headers=headers, stream=True, timeout=300) as response:
        response.raise_for_status()
        content_type = response.headers.get("Content-Type", "")
        if "json" in content_type:
            raise RuntimeError(response.text)

        with open(save_path, "wb") as f:
            for chunk in response.iter_content(chunk_size=1024 * 1024):
                if chunk:
                    f.write(chunk)

    size_mb = os.path.getsize(save_path) / 1024 / 1024
    print(f"视频保存成功: {save_path} ({size_mb:.2f} MB)")


# ===============================
# 5. 主程序
# ===============================

def main():
    global REFERENCE_IMAGE

    ap = argparse.ArgumentParser(description="生成 K-pop 5 人舞蹈评测视频")
    ap.add_argument("--dry-run", action="store_true", help="只打印请求, 不调用 API")
    ap.add_argument("--reference", default=None,
                    help="5 人参考图路径 (作为首帧, 提升身份一致性)")
    ap.add_argument("--prompt-en", action="store_true", help="改用英文提示词")
    ap.add_argument("--size", default=None, help="覆盖分辨率, 如 1280x720")
    ap.add_argument("--seconds", default=None, help="覆盖时长, 如 15")
    ap.add_argument("--no-proxy", action="store_true",
                    help="清空 http(s)_proxy 走直连 (适用于本机可直连、代理反而拦截的情况)")
    ap.add_argument("--skip-preflight", action="store_true",
                    help="跳过网络预检 (默认会先探测一次, 便于快速暴露网关拦截)")
    ap.add_argument("--env-file", default=None,
                    help="指定 .env 文件路径 (默认读脚本同目录的 .env; 在读取配置前生效)")
    args = ap.parse_args()

    if args.no_proxy:
        _apply_no_proxy()

    global SIZE, SECONDS, PROMPT
    if args.size:
        SIZE = args.size
    if args.seconds:
        SECONDS = args.seconds
    if args.prompt_en:
        PROMPT = PROMPT_EN
    if args.reference:
        REFERENCE_IMAGE = args.reference

    if not args.dry_run:
        _require_env()
        if not args.skip_preflight:
            preflight()

    start = time.perf_counter()
    video_id = create_video(dry_run=args.dry_run)
    if args.dry_run:
        return

    print("视频任务ID:", video_id)
    wait_video(video_id)

    save_path = _output_path()
    download_video(video_id, save_path)
    print(f"总耗时: {time.perf_counter() - start:.2f}s")


if __name__ == "__main__":
    main()
