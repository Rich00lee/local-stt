#!/bin/bash
# ============================================
# 음성 파일 → 텍스트 변환 스크립트
# 사용법: ./transcribe.sh <음성파일> [옵션]
#
# 옵션:
#   --srt    SRT 자막 파일도 함께 생성
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODEL_PATH="${SCRIPT_DIR}/models/ggml-large-v3-turbo.bin"
DICT_PATH="${SCRIPT_DIR}/custom-dict.sed"

# 인자 확인
if [ -z "$1" ]; then
    echo "사용법: ./transcribe.sh <음성파일> [--srt]"
    echo ""
    echo "예시:"
    echo "  ./transcribe.sh meeting.mp3"
    echo "  ./transcribe.sh meeting.m4a --srt"
    exit 1
fi

INPUT_FILE="$1"
GENERATE_SRT=false

# 옵션 파싱
for arg in "$@"; do
    case $arg in
        --srt) GENERATE_SRT=true ;;
    esac
done

# 파일 존재 확인
if [ ! -f "$INPUT_FILE" ]; then
    echo "❌ 파일을 찾을 수 없습니다: $INPUT_FILE"
    exit 1
fi

# 모델 확인
if [ ! -f "$MODEL_PATH" ]; then
    echo "❌ 모델 파일이 없습니다. 먼저 ./install.sh 를 실행해주세요."
    exit 1
fi

# wav 변환이 필요한 경우 (whisper-cli는 wav 입력 권장)
TEMP_WAV=""
FILE_EXT="${INPUT_FILE##*.}"

if [ "$FILE_EXT" != "wav" ]; then
    echo "🔄 WAV 형식으로 변환 중..."
    TEMP_WAV="/tmp/stt_temp_$(date +%s).wav"
    # sox로 16kHz 모노 WAV 변환 (whisper 최적 입력 형식)
    sox "$INPUT_FILE" -r 16000 -c 1 -b 16 "$TEMP_WAV"
    INPUT_FOR_WHISPER="$TEMP_WAV"
else
    INPUT_FOR_WHISPER="$INPUT_FILE"
fi

echo ""
echo "🎙️  변환 시작: $(basename "$INPUT_FILE")"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# whisper-cli 실행
WHISPER_OPTS=(
    -m "$MODEL_PATH"
    -l ko
    -f "$INPUT_FOR_WHISPER"
    --no-timestamps
    -t 4
)

# SRT 옵션
if [ "$GENERATE_SRT" = true ]; then
    SRT_OUTPUT="${INPUT_FILE%.*}.srt"
    # SRT 생성을 위해 타임스탬프 포함 버전도 실행
    echo "📝 SRT 자막도 생성합니다..."
fi

# 변환 실행 + 커스텀 사전 적용
RESULT=$(whisper-cli "${WHISPER_OPTS[@]}" 2>/dev/null)

# 커스텀 사전 적용
if [ -f "$DICT_PATH" ]; then
    RESULT=$(echo "$RESULT" | sed -f "$DICT_PATH")
fi

echo ""
echo "$RESULT"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# SRT 생성
if [ "$GENERATE_SRT" = true ]; then
    whisper-cli -m "$MODEL_PATH" -l ko -f "$INPUT_FOR_WHISPER" -t 4 -osrt 2>/dev/null
    # whisper-cli가 생성한 SRT 파일 이동
    if [ -f "${INPUT_FOR_WHISPER}.srt" ]; then
        mv "${INPUT_FOR_WHISPER}.srt" "$SRT_OUTPUT"
        echo "📄 SRT 저장: $SRT_OUTPUT"
    fi
fi

# 임시 파일 정리
if [ -n "$TEMP_WAV" ] && [ -f "$TEMP_WAV" ]; then
    rm "$TEMP_WAV"
fi

echo "✅ 변환 완료"
