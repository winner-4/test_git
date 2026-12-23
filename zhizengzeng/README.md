# 视频生成 (gpt-6.3-astra)

用接口生成 **K-pop 5 人舞蹈练习室**评测视频：固定机位、15s 一镜到底、
多人遮挡 + 交叉走位、前排 2~3m 人脸清晰。

## 快速开始

### 方式 A：`.env` 文件（推荐，最省事）

```bash
cp .env.example .env      # Windows: copy .env.example .env
# 编辑 .env，填 ZZG_VIDEO_API_KEY 和 ZZG_VIDEO_BASE_URL
python gen_video.py --dry-run   # 先看请求内容
python gen_video.py             # 真正生成
```

`gen_video.py` 启动时会自动读取同目录 `.env`，**不需要手动 export**。

### 方式 B：环境变量

**Linux / macOS**
```bash
source set_env.sh        # 必须先编辑 set_env.sh 填入 key
```

**Windows CMD**
```bat
set_env.bat
```

**Windows PowerShell**
```powershell
. .\set_env.ps1
```

> 注意 `source` / `.` 不能省略，否则变量只在子进程生效，当前窗口拿不到。

### 方式 C：临时覆盖

```bash
# Linux
ZZG_VIDEO_SIZE=1280x720 python gen_video.py

# Windows CMD
set ZZG_VIDEO_SIZE=1280x720 && python gen_video.py
```

## 配置项

| 名称 | 必填 | 默认 | 说明 |
|---|---|---|---|
| `ZZG_VIDEO_API_KEY` | ✅ | — | 鉴权 key |
| `ZZG_VIDEO_BASE_URL` | ✅ | — | 接口地址，结尾带 `/v1` |
| `ZZG_VIDEO_MODEL` | | `gpt-6.3-astra` | 模型名 |
| `ZZG_VIDEO_SECONDS` | | `15` | 时长（平台若只支持固定档位需改） |
| `ZZG_VIDEO_SIZE` | | `1920x1080` | 分辨率（平台只支持 720p 时改 `1280x720`） |

**优先级：系统环境变量 > `.env` 文件 > 代码默认值**

## 命令行参数

| 参数 | 说明 |
|---|---|
| `--dry-run` | 只打印请求，不调用 API（不花钱） |
| `--reference 图片路径` | 5 人参考图作为首帧，提升身份一致性 |
| `--prompt-en` | 改用英文提示词（部分模型英文遵循更好） |
| `--size WxH` | 覆盖分辨率 |
| `--seconds N` | 覆盖时长 |
| `--no-proxy` | 清空代理走直连 |
| `--skip-preflight` | 跳过网络预检 |
| `--env-file 路径` | 指定其它 `.env` 文件 |

## 提示词要点

- **不是 MV**：明确 Dance Practice 直拍，禁止运镜/切镜/变焦/景深变化
- **5 人可区分**：指定 5 种发型 + 5 种上衣颜色（白黑红蓝黄）
- **人脸清晰**：前排 2~3m，五张脸同时清晰，无运动模糊
- **遮挡**：局部 / 完全（0.5–1s）/ 连续 / 遮挡后重现
- **走位**：前后排互换、左右交叉、中心位轮换
- **一致性**：遮挡前后脸、发型、服装不变

## 网络排错

若报 `[SSL: WRONG_VERSION_NUMBER]`，**通常不是证书问题**，而是企业安全网关拦截了域名（返回 403 `Content Filter - Access Denied`，或 CONNECT 隧道建立后不回 TLS 握手）。

脚本会自动预检并给出可操作提示。处理办法：

1. 找 IT 把 `api.zhizengzeng.com` 加入网络白名单（最正规）
2. 换一台能正常出网的机器运行
3. 若有其它可用代理：`export https_proxy=http://ip:port`
4. 若本机可直连：`python gen_video.py --no-proxy`

## 输出

```
outputs/kpop_5d_<时间戳>.mp4
```

## 文件说明

| 文件 | 作用 |
|---|---|
| `gen_video.py` | 主脚本 |
| `.env.example` | 配置模板（复制成 `.env` 使用） |
| `set_env.sh` | Linux/macOS 环境变量脚本 |
| `set_env.bat` | Windows CMD |
| `set_env.ps1` | Windows PowerShell |
