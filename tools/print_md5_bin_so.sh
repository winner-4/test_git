#!/bin/bash

rm -r *md5_*.txt
current_date=$(date "+%Y-%m-%d")

# ==================== 1. 检测 C++ 链接方式 ====================
detect_cxx_link_method() {
    local so_path="$1"
    local link_method="N/A" # 默认值
    # 检查文件是否存在且是普通文件
    if [[ -f "$so_path" ]]; then
        # 使用 readelf 提取 NEEDED 库
        local needed_libs=$(readelf -d "$so_path" 2>/dev/null | grep 'NEEDED' | \
                            sed -n 's/.*Shared library: \[\(.*\)\]/\1/p' | sed 's/\.so$//')
        if echo "$needed_libs" | grep -q 'libc++_shared'; then
            link_method="c++_shared"
        else
            link_method="c++_static"
        fi
    fi
    echo "$link_method"
}

# ==================== 2. 计算 MD5 及提取元数据 ====================
calculate_md5() {
    local file_pattern="$1"
    local output_file="$2"

    find . -type f -name "$file_pattern" -not -path "./FD2.0/*" -not -path "./AICloud/*" -exec md5sum {} \; 2>/dev/null | while read -r line; do
        md5=$(echo "$line" | awk '{print $1}')
        filepath=$(echo "$line" | awk '{print $2}')
        filename=$(basename "$filepath")

        # 提取平台和手机信息
        platform=$(echo "$filepath" | awk -F'/' '{print $9}')
        phone=$(echo "$filepath" | awk -F'/' '{print $10}')

        # 计算文件大小并转换为 KB 和 MB
        filesize_kb=$(du -k "$filepath" | awk '{print $1}')
        filesize_mb=$(echo "scale=2; $filesize_kb / 1024" | bc)

        # 默认清空相关字段
        cxx_link_method=""
        NDK_VERSION=""

        # 如果是 .so 文件，检测 C++ 链接方式和 NDK 版本
        if [[ "$filename" == *.so* ]]; then
            cxx_link_method=$(detect_cxx_link_method "$filepath")
            # head -n 1：note 段里可能匹配出多个 rXX，多行会把一条记录拆成两条
            NDK_VERSION=$(readelf -p .note.android.ident "$filepath" 2>/dev/null | grep -oE 'r[0-9]+[a-z]?' | head -n 1)
        fi

        # 拼接输出完整信息行
        local record=""
        if [[ -n "$cxx_link_method" && "$cxx_link_method" != "N/A" ]]; then
            record="$current_date $platform $phone $md5 $filesize_kb KB $filesize_mb MB $cxx_link_method $NDK_VERSION $filename $filepath"
        else
            record="$current_date $platform $phone $md5 $filesize_kb KB $filesize_mb MB $NDK_VERSION $filename $filepath"
        fi

        # 按文件后缀（so / xml / bin）暂存至临时文件，便于后续分块排序与插入空行
        if [[ "$filename" == *.so* ]]; then
            echo "$record" >> "${output_file}.tmp_so"
        elif [[ "$filename" == *.xml* ]]; then
            echo "$record" >> "${output_file}.tmp_xml"
        else
            echo "$record" >> "${output_file}.tmp_bin"
        fi
    done
}

# ==================== 3. 手机端部署路径推导 ====================
# 小包目录结构：
#   ./<平台>/vendor/honor/chipset/prebuilt/<odm*>/qcom/<soc>/<机型>/camera/<子树>
# 以 camera 目录段为锚点，取其后的子树映射到手机端：
#   camera/etc/<X>    ->  /odm/etc/camera/<X>   （etc 与 camera 位置互换）
#   camera/<其他>/<X>  ->  /odm/<其他>/<X>        （如 lib64，camera 段直接丢弃）
# 例：
#   .../AAK/camera/lib64/libHnFaceMotv5.so
#       -> /odm/lib64/libHnFaceMotv5.so
#   .../AAK/camera/etc/semanticEngine/faceRelated/FaceMotConfigv5.xml
#       -> /odm/etc/camera/semanticEngine/faceRelated/FaceMotConfigv5.xml
#   .../AMM/camera/etc/semanticEngine/facefeature/bnArray.bin
#       -> /odm/etc/camera/semanticEngine/facefeature/bnArray.bin
#
# 推导不出（目录结构不符合预期）时输出空串，由调用方兜底。
phone_path() {
    echo "$1" | awk -F'/' '
    {
        # 定位 camera 目录段：整段精确匹配，避免误命中 odm_camera 之类
        ci = 0
        for (i = 1; i <= NF; i++) {
            if ($i == "camera") { ci = i; break }
        }
        if (ci == 0 || ci >= NF) { print ""; next }

        is_etc = ($(ci + 1) == "etc")
        out = is_etc ? "/odm/etc/camera" : "/odm"
        for (i = (is_etc ? ci + 2 : ci + 1); i <= NF; i++) {
            out = out "/" $i
        }
        print out
    }'
}

# ==================== 4. 最终文件排版与排序 ====================
# 排版规则：
#   1) 按整行去重，保留首次出现的顺序（即脚本中 pattern 的声明顺序）；
#   2) 以「文件名」为单位分块，同一文件名的所有平台/机型聚在一起，块之间空一行；
#   3) 每块开头加一行标题，内容为该文件在手机端的部署路径（推导失败则退回文件名）；
#   4) 块内再按平台（第2列 sm 型号）和机型（第3列）递增排序。
#
# 注意一：不能写成 sort -k2,2V -k3,3V -u。
#   sort 的 -u 只按 -k 指定的字段判重，而不是按整行；同一平台同一机型下的
#   所有文件这两列完全相同，会被当成重复记录，只保留第一条，其余全部丢失
#   （表现为一个 txt 里每种类型只剩一个文件）。
#
# 注意二：文件名取 $(NF-1) 而不是固定列号。
#   .so 的记录带 cxx_link_method 字段，.bin/.xml 不带，空字段会让列号整体错位；
#   filepath 恒为最后一列，所以倒数第2列始终是 filename。
sort_records() {
    local src="$1"
    local uniq_file="${src}.uniq"

    awk '!seen[$0]++' "$src" > "$uniq_file"

    # 文件名分块的先后顺序 = 各文件名首次出现的顺序 = 脚本中的声明顺序
    local first_group=1
    local fname filepath ppath
    while read -r fname; do
        [[ -z "$fname" ]] && continue
        if [[ $first_group -eq 1 ]]; then
            first_group=0
        else
            echo ""   # 不同文件名之间空一行
        fi

        # 标题行：手机端部署路径。
        # 同一文件名在各平台下的子树结构一致，故取本组第一条记录的 filepath 推导即可。
        filepath=$(awk -v f="$fname" '$(NF-1) == f {print $NF; exit}' "$uniq_file")
        ppath=$(phone_path "$filepath")
        echo "# ${ppath:-$fname}"

        awk -v f="$fname" '$(NF-1) == f' "$uniq_file" | sort -s -k2,2V -k3,3V
    done < <(awk '{print $(NF-1)}' "$uniq_file" | awk '!seen[$0]++')

    rm -f "$uniq_file"
}

finalize_txt() {
    local target_file="$1"

    # 清空或新建输出文件
    > "$target_file"

    local has_prev=0

    # 1. 写入 SO 库：按文件名分块，块内按平台（第2列sm型号）和机型（第3列）递增排序
    if [[ -s "${target_file}.tmp_so" ]]; then
        sort_records "${target_file}.tmp_so" >> "$target_file"
        has_prev=1
    fi

    # 2. 写入 XML 配置：与上一块之间空一行
    if [[ -s "${target_file}.tmp_xml" ]]; then
        [[ $has_prev -eq 1 ]] && echo "" >> "$target_file"
        sort_records "${target_file}.tmp_xml" >> "$target_file"
        has_prev=1
    fi

    # 3. 写入 BIN 权重/模型文件：与上一块之间空一行
    if [[ -s "${target_file}.tmp_bin" ]]; then
        [[ $has_prev -eq 1 ]] && echo "" >> "$target_file"
        sort_records "${target_file}.tmp_bin" >> "$target_file"
    fi

    # 清理临时文件
    rm -f "${target_file}.tmp_so" "${target_file}.tmp_xml" "${target_file}.tmp_bin"
}

# ==================== 5. 模块执行入口 ====================
process_module() {
    local module_name="$1"
    shift
    echo "Starting to process ${module_name} files..."
    
    local target_files=()

    for item in "$@"; do
        [ -z "$item" ] && continue
        local file_pattern="${item%%:*}"
        local output_file="${item##*:}"
        
        calculate_md5 "$file_pattern" "$output_file"
        
        if [[ ! " ${target_files[*]} " =~ " ${output_file} " ]]; then
            target_files+=("$output_file")
        fi
    done

    # 本模块所有匹配完成后，将涉及的 txt 进行分块与排序
    for out in "${target_files[@]}"; do
        finalize_txt "$out"
    done

    echo "${module_name} files processing completed."
    echo
}

# ==================== 执行任务区域 ====================

# 1. AI构图 (AIComposition)
# process_module "AIC" \
#     "libHnAIComposition.so:md5_AIComposition.txt" \
#     "aicomposition.xml:md5_AIComposition.txt"


# 2. 美学构图 (Aesthetic Composition)
# process_module "AC" \
#     "libHnAestheticComposition.so:md5_AestheticComposition.txt" \
#     "aesthetic_composition.xml:md5_AestheticComposition.txt" \
#     "HnAestheticComposition.bin:md5_AestheticComposition.txt"

# # # 3. 引导构图 (Post Composition) - 按需启用
# process_module "PC" \
#     "libHnPostComposition.so:md5_PostComposition.txt" \
#     "post_composition.xml:md5_PostComposition.txt"

# 4. 目标追焦 (Cyberfocus / SOT)
process_module "Cyberfocus" \
    "config.xml:md5_Cyberfocus.txt" \
    "libHnSOT.so:md5_Cyberfocus.txt" \
    "libcamera_cyberfocus*.so:md5_Cyberfocus.txt"

# 5. 人脸解析/分割 (Face Parsing / Unified Segmentation) - 按需启用
# process_module "FP" \
#     "libUnifiedSeg.so:md5_FaceParsing.txt" \
#     "face_parse.xml:md5_FaceParsing.txt" \
#     "faceparsing.bin:md5_FaceParsing.txt"

# 6. 人脸检测与识别流水线 V5 (Face Detection Pipeline V5 子算法集)
# process_module "FDPV5" \
#     "libcamera_fdpipelinev1.so:01_md5_FDPipeline_v5.txt" \
#     "FaceDetPipelineConfig.xml:01_md5_FDPipeline_v5.txt" \
#     \
#     "libHnFaceDetectionv5.so:02_md5_FaceDetection_v5.txt" \
#     "FaceDetectConfigv5.xml:02_md5_FaceDetection_v5.txt" \
#     "HnFaceDetectionv5.bin:02_md5_FaceDetection_v5.txt" \
#     \
#     "libHnFaceTrackingv5.so:03_md5_FaceTracking_v5.txt" \
#     "FaceTrackConfigv5.xml:03_md5_FaceTracking_v5.txt" \
#     \
#     "libHnFacePreprocessv5.so:04_md5_FacePreprocess_v5.txt" \
#     "FacePreprocessConfigv5.xml:04_md5_FacePreprocess_v5.txt" \
#     \
#     "libHnFaceLandmarkv5.so:05_md5_FaceLandmark_v5.txt" \
#     "FaceLandmarkConfigv5.xml:05_md5_FaceLandmark_v5.txt" \
#     "HnFaceLandmarkv5.bin:05_md5_FaceLandmark_v5.txt" \
#     \
#     "libHnFaceAttributev5.so:06_md5_FaceAttribute_v5.txt" \
#     "FaceAttributeConfigv5.xml:06_md5_FaceAttribute_v5.txt" \
#     "HnFaceAttributeEMBv5.bin:06_md5_FaceAttribute_v5.txt" \
#     "HnFaceAttributeRGAv5.bin:06_md5_FaceAttribute_v5.txt" \
#     \
#     "libHnByteTrackMotv5.so:07_md5_FaceByteTrackMot_v5.txt" \
#     \
#     "libHnFaceMotv5.so:08_md5_FaceMot_v5.txt" \
#     "FaceMotConfigv5.xml:08_md5_FaceMot_v5.txt" \
#     "bnArray.bin:08_md5_FaceMot_v5.txt" \
#     "faceFeature.serialized.bin:08_md5_FaceMot_v5.txt" \
#     "faceFeatureV1.0.4.serialized.bin:08_md5_FaceMot_v5.txt" \
#     "faceFeatureV1.0.5.serialized.bin:08_md5_FaceMot_v5.txt" \
#     \
#     "libHnFaceAttributeBlink.so:09_md5_FaceAttributeBlink.txt" \
#     "HnFaceAttributeBlink.bin:09_md5_FaceAttributeBlink.txt"

echo "All files processing completed."