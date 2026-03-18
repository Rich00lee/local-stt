#!/bin/bash
# ============================================
# 실시간 녹음 → 텍스트 변환 스크립트
# 사용법: ./record-and-transcribe.sh
#
# Ctrl+C로 녹음 종료 → 자동 변환 시작
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODEL_PATH="${SCRIPT_DIR}/models/ggml-large-v3-turbo.bin"
DICT_PATH="${SCRIPT_DIR}/custom-dict.sed"
RECORDINGS_DIR="${SCRIPT_DIR}/recordings"

# 모델 확인
if [ ! -f "$MODEL_PATH" ]; then
    echo "❌ 모델 파일이 없습니다. 먼저 ./install.sh 를 실행해주세요."
    exit 1
fi

# 녹음 폴더 생성
mkdir -p "$RECORDINGS_DIR"

# 녹음 파일명 (날짜+시간)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
RECORDING_FILE="${RECORDINGS_DIR}/recording_${TIMESTAMP}.wav"

echo ""
echo "🎙️  실시간 녹음 + 변환"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📍 녹음 시작합니다. 말씀해주세요!"
echo "📍 녹음 종료: Ctrl+C"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Ctrl+C 시 녹음 중단 후 변환으로 넘어가기
RECORDING_PID=""

cleanup_and_transcribe() {
    echo ""
    echo ""
    echo "⏹️  녹음 종료"

    # sox 프로세스 종료
    if [ -n "$RECORDING_PID" ] && kill -0 "$RECORDING_PID" 2>/dev/null; then
        kill "$RECORDING_PID" 2>/dev/null
        wait "$RECORDING_PID" 2>/dev/null
    fi

    # 녹음 파일 확인
    if [ ! -f "$RECORDING_FILE" ] || [ ! -s "$RECORDING_FILE" ]; then
        echo "❌ 녹음 파일이 비어있습니다."
        exit 1
    fi

    DURATION=$(sox "$RECORDING_FILE" -n stat 2>&1 | grep "Length" | awk '{print $3}')
    echo "📊 녹음 길이: ${DURATION}초"
    echo "📁 파일 저장: $RECORDING_FILE"
    echo ""
    echo "🔄 텍스트 변환 중..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    # whisper-cli로 변환
    RESULT=$(whisper-cli \
        -m "$MODEL_PATH" \
        -l ko \
        -f "$RECORDING_FILE" \
        --no-timestamps \
        -t 4 \
        2>/dev/null)

    # 커스텀 사전 적용
    if [ -f "$DICT_PATH" ]; then
        RESULT=$(echo "$RESULT" | sed -f "$DICT_PATH")
    fi

    echo ""
    echo "$RESULT"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "✅ 변환 완료"
    echo "📁 녹음 파일: $RECORDING_FILE"

    exit 0
}

# Ctrl+C 핸들러 등록
trap cleanup_and_transcribe INT

# sox로 마이크 녹음 시작 (16kHz 모노 WAV)
sox -d -r 16000 -c 1 -b 16 "$RECORDING_FILE" &
RECORDING_PID=$!

# 녹음 진행 표시
while kill -0 "$RECORDING_PID" 2>/dev/null; do
    sleep 1
done
