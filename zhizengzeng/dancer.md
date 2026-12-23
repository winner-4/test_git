K-pop 5 人舞蹈练习室｜影像算法评测视频
以多人目标跟踪（MOT）、人脸识别、身份一致性（Re-ID）、人体姿态估计及遮挡恢复能力为主要验证目标，不采用 MV 式拍摄手法。

当前对话无法直接渲染 MP4 文件，以下是按照算法评测需求设计的完整视频生成方案，可直接用于 AI 视频生成平台。

一、视频规格
参数	设定
视频时长	20 秒
分辨率	3840 × 2160（4K）
画面比例	16:9
帧率	30 FPS，恒定帧率
人物数量	严格固定 5 人
人物设定	5 名成年女性舞者，22～28 岁
拍摄方式	固定三脚架，一镜到底
镜头	全画幅等效 24 mm，低畸变
相机高度	1.35 米
前排距离	2.5～3 米
后排距离	3.5～4.5 米
快门速度	1/250 秒
光照	均匀白色室内照明，5000K
对焦	固定焦点，大景深
画面风格	真实摄影、未经美化的练习室录像
音频	可选，固定 120 BPM 节拍
二、人物身份设计
通过发型、面部轮廓、服装颜色及鞋子建立稳定的身份特征。

ID	上衣	下装	发型	鞋子
A	🔴 红色短袖	黑色运动长裤	黑色高马尾	白色
B	🔵 蓝色短袖	浅灰色运动长裤	深棕色齐肩短发	黑色
C	⚪ 白色短袖	黑色宽松长裤	黑色长直发	灰色
D	🟢 绿色短袖	深灰色运动长裤	棕色低马尾	白色
E	🟡 黄色短袖	黑色运动长裤	黑色短发	黑色
身份一致性约束：

每个人具有独立且明显不同的真实面部特征。
全程服装、发型、身高、体型保持一致。
遮挡后重新出现时，必须恢复原有身份。
不交换面部、服装或身体特征。
不新增人物，不出现复制人。
ID 仅用于设计说明，不显示在实际视频画面中。
三、练习室及机位布局
采用浅灰色墙面、浅木色地板、均匀顶灯的现代舞蹈练习室。

不使用镜面墙，避免倒影干扰人数检测。

初始站位（俯视图）
text
                 后方墙面
┌─────────────────────────────────┐
│                                 │
│                                 │
│       🔵 B           🟢 D       │  4.2m
│                                 │
│                                 │
│  🔴 A       ⚪ C       🟡 E    │  2.8m
│                                 │
│                                 │
│                                 │
└─────────────────────────────────┘
                 📷
             固定摄像机
相机画面构图
text
┌──────────────────────────────────────────┐
│                                          │
│            B                 D           │
│    A       ○       C         ○      E    │
│    ○      /|\      ○        /|\     ○    │
│   /|\     / \     /|\       / \    /|\   │
│   / \             / \              / \   │
│                                          │
└──────────────────────────────────────────┘
全身入镜，头顶和脚底保留安全边距。
前排人物占画面高度约 70%～85%。
非遮挡阶段，五张人脸均可辨认。
允许人物由于真实交叉走位产生暂时遮挡，而不是强制所有人始终可见。
四、20 秒动作与遮挡设计
时间	帧范围	舞蹈动作	评测目标
0～2s	0～59	五人正面站立，准备动作	初始身份注册
2～5s	60～149	同步侧步、手臂摆动、肩部律动	基础姿态跟踪
5～8s	150～239	A 与 C 交叉换位，A 从 C 前方经过	单人遮挡、身份恢复
8～11s	240～329	B 与 D 在后排交叉，前排同步横移	多层遮挡
11～14s	330～419	E 向中央移动，C 向后移动，B 向前移动	前后景身份关联
14～17s	420～509	五人连续交叉换阵，形成短暂密集队形	密集多人跟踪
17～19s	510～569	五人重新展开，完成新队形	遮挡后 Re-ID
19～20s	570～599	正面定格，所有人完整可见	最终身份核验
关键遮挡场景
场景 1：单人交叉遮挡

text
遮挡前            遮挡中            遮挡后

🔴 → ⚪           🔴(⚪)            ⚪ ← 🔴
A 在靠近相机的一侧经过 C，C 的面部及上半身短暂被遮挡约 0.3～0.6 秒。

场景 2：多目标同时遮挡

text
遮挡前              遮挡中

   🔵    🟢           🔵  🟢
 ⚪   🔴   🟡          ⚪🔴🟡
同时发生两组人物轮廓重叠，包括腿部、手臂、躯干及部分面部。

场景 3：密集队形恢复

text
分散队形          密集交叉          重新展开

 🔵    🟢            🟡              🔴    ⚪
⚪  🔴  🟡          🟢🔴🔵           🟢  🟡  🔵
                     ⚪
要求所有人物通过连续、符合物理规律的移动完成换位，不允许瞬移或通过画面融合完成身份交换。

五、视频生成提示词（建议直接使用英文版）
text
Create a 20-second photorealistic continuous video specifically
designed for computer vision algorithm evaluation, multi-object
tracking, person re-identification, face recognition, human pose
estimation and occlusion recovery.

This is NOT a music video. This is a controlled technical
evaluation recording of a K-pop dance practice session.

EXACTLY FIVE distinct adult female dancers, ages 22–28,
performing synchronized K-pop choreography inside a realistic
modern Korean dance practice studio.

CAMERA SETUP:
A completely stationary tripod-mounted camera.
One continuous uninterrupted shot for the entire 20 seconds.
No camera movement whatsoever.
No cuts, no transitions, no zoom, no panning, no tilting,
no tracking, no reframing, no handheld movement.
Fixed 24mm full-frame equivalent low-distortion lens.
Camera height approximately 1.35 meters.
The front row is 2.5–3 meters from the camera.
The back row is 3.5–4.5 meters from the camera.
Keep all dancers fully inside the frame throughout the video.
Show complete bodies from head to feet.
Large, clearly recognizable faces, especially in the front row.
Deep depth of field, fixed focus, fixed exposure,
fixed white balance, minimal motion blur.
4K UHD, 16:9, 30 fps.

ENVIRONMENT:
A realistic spacious professional dance rehearsal studio,
matte light gray walls, light natural wooden flooring,
uniform neutral white ceiling lights, approximately 5000K.
Clean, simple, consistent background.
No mirrors, no reflective walls, no windows showing people,
no posters of people, no audience, no additional humans.
No dramatic lighting, no colored stage lights.
Natural shadows and realistic skin textures.

PERSISTENT CHARACTER IDENTITIES:

Dancer A:
Red short-sleeved T-shirt, black athletic pants,
white sneakers, black high ponytail,
distinct oval face and defined eyebrows.

Dancer B:
Blue short-sleeved T-shirt, light gray athletic pants,
black sneakers, shoulder-length dark brown hair,
distinct round face.

Dancer C:
White short-sleeved T-shirt, loose black trousers,
gray sneakers, long straight black hair,
distinct narrow face and prominent cheekbones.

Dancer D:
Green short-sleeved T-shirt, dark gray athletic pants,
white sneakers, brown low ponytail,
distinct angular face.

Dancer E:
Yellow short-sleeved T-shirt, black athletic pants,
black sneakers, short black hair,
distinct heart-shaped face.

All five dancers must have different recognizable facial
identities, natural adult body proportions and consistent
physical appearances throughout the entire recording.

The same five individuals must persist across every frame,
including when partially or completely hidden behind another
dancer.

CHOREOGRAPHY TIMELINE:

0–2 seconds:
All five dancers face the camera in a staggered formation.
A, C and E stand in the front row.
B and D stand in the back row.
Every face is clearly visible.
Natural preparation movements.

2–5 seconds:
Perform synchronized moderate-tempo K-pop dance movements,
side steps, coordinated arm movements and shoulder movements.
Maintain clear separation between individual bodies.

5–8 seconds:
Dancer A and dancer C exchange horizontal positions.
Dancer A physically walks in front of dancer C while dancing.
Dancer C becomes temporarily partially and almost completely
occluded by dancer A for approximately 0.3–0.6 seconds.
Dancer C then naturally reappears on the opposite side
with exactly the same face, hair and clothing.

8–11 seconds:
Dancers B and D cross each other in the back row while
the front row performs lateral dance steps.
Create realistic simultaneous overlapping silhouettes,
partial face occlusions, arm occlusions and leg occlusions.

11–14 seconds:
Dancer E moves toward the center.
Dancer C moves diagonally backward.
Dancer B moves diagonally forward.
Create realistic depth changes and foreground-background
interactions while maintaining continuous physical trajectories.

14–17 seconds:
All five dancers execute a coordinated formation exchange.
They briefly form a compact central cluster with multiple
overlapping bodies and realistic temporary occlusions.
Maintain physically plausible spacing.
No body intersections.
No teleportation.

17–19 seconds:
All dancers smoothly separate into a new staggered formation.
Every previously occluded dancer reappears with the exact
same original facial identity, clothing, hairstyle and body.

19–20 seconds:
All five dancers face the stationary camera in a final pose,
fully visible and individually distinguishable.

CRITICAL TEMPORAL CONSISTENCY:
Exactly five persistent human identities.
Real physical occlusion, not visual morphing.
Occluded people continue moving naturally behind other people.
Preserve identity before, during and after every occlusion.
Maintain continuous trajectories and realistic human anatomy.
Maintain stable clothing colors and facial geometry.
Natural foot-ground contact and physically realistic motion.

The output must resemble raw footage from a fixed professional
camera used in a computer vision testing laboratory.
Prioritize identity consistency, facial clarity, physical
motion continuity and realistic occlusion over aesthetics.
六、负面提示词（Negative Prompt）
text
music video, cinematic editing, camera movement, camera shake,
handheld camera, zoom in, zoom out, dolly, pan, tilt,
tracking shot, automatic reframing, camera rotation,
scene cut, jump cut, transition, slow motion, speed ramp,

extra person, sixth dancer, missing dancer, duplicated person,
cloned face, face swapping, identity switching, identity drift,
facial morphing, changing hairstyles, changing clothes,
changing clothing colors, disappearing people, teleportation,

merged bodies, fused limbs, extra arms, extra legs,
missing limbs, malformed hands, distorted anatomy,
body penetration, floating feet, foot sliding,
unnatural movement, inconsistent body proportions,

blurry faces, excessive motion blur, shallow depth of field,
autofocus hunting, exposure changes, flickering lights,
beauty filter, skin smoothing, artificial plastic skin,
dramatic shadows, cinematic color grading,

mirrors, human reflections, background people,
audience, stage lighting, flashing lights,
subtitles, text, watermark, bounding boxes, tracking IDs,
cropped heads, cropped feet, out-of-frame dancers
七、算法评测建议
如果这段视频用于正式影像算法验证，建议设置以下验收指标。

验证项目	建议验收标准
实际人物数量	全程严格 5 人
持续身份数量	5 个独立身份
人物身份漂移	0 次
人物凭空出现或消失	0 次
镜头切换	0 次
固定背景漂移	≤ 1 px
前排人脸宽度	4K 下建议 ≥ 120 px
有效交叉走位	≥ 4 次
部分遮挡	≥ 6 次
高比例遮挡	≥ 2 次
遮挡持续时间	0.3～1.0 秒
首尾身份可核对	5/5
视频总帧数	600 帧
推荐输出文件
text
KPOP_5P_MOT_TEST_001/
├── video_4k_30fps.mp4       # 无标注原始评测视频
├── reference_frame.png      # 初始身份参考帧
├── identity_reference/      # 五人身份参考图
│   ├── A.png
│   ├── B.png
│   ├── C.png
│   ├── D.png
│   └── E.png
├── gt.txt                   # MOT 格式逐帧真值标注
├── face_gt.json             # 人脸位置与身份标注
├── occlusion.json           # 遮挡区间及可见比例
└── metadata.json            # 相机及视频参数
**特别注意：**由于你的用途是影像算法验证，而非娱乐视频，纯生成式 AI 视频容易在多人交叉遮挡时产生身份漂移、人体融合及局部纹理重建，这些生成缺陷可能被误判为待测算法的错误。

建议优先采用固定人物资产＋3D 动作捕捉＋真实物理遮挡＋离线渲染的方式制作正式评测数据，可以同时输出精确的人物 ID、人体关键点、深度图、实例分割 Mask 和遮挡比例真值。纯 AI 视频则更适合作为补充压力测试素材。