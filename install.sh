#!/bin/bash
# ============================================
# 로컬 STT 시스템 설치 스크립트
# whisper.cpp + large-v3-turbo 모델
# ============================================

set -e

echo "🎙️  로컬 STT 시스템 설치를 시작합니다..."
echo ""

# 1. Homebrew 확인
if ! command -v brew &> /dev/null; then
    echo "❌ Homebrew가 설치되어 있지 않습니다."
    echo "   https://brew.sh 에서 먼저 설치해주세요."
    exit 1
fi
echo "✅ Homebrew 확인 완료"

# 2. whisper-cpp 설치
if command -v whisper-cli &> /dev/null; then
    echo "✅ whisper-cpp 이미 설치됨"
else
    echo "📦 whisper-cpp 설치 중..."
    brew install whisper-cpp
    echo "✅ whisper-cpp 설치 완료"
fi

# 3. sox 설치 (실시간 녹음용)
if command -v sox &> /dev/null; then
    echo "✅ sox 이미 설치됨"
else
    echo "📦 sox 설치 중..."
    brew install sox
    echo "✅ sox 설치 완료"
fi

# 4. 모델 다운로드
MODEL_DIR="$(dirname "$0")/models"
MODEL_PATH="${MODEL_DIR}/ggml-large-v3-turbo.bin"

if [ -f "$MODEL_PATH" ]; then
    echo "✅ large-v3-turbo 모델 이미 존재"
else
    mkdir -p "$MODEL_DIR"
    echo "📥 large-v3-turbo 모델 다운로드 중 (~800MB)..."
    curl -L -o "$MODEL_PATH" \
        "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin"
    echo "✅ 모델 다운로드 완료"
fi

# 5. 커스텀 사전 생성 (없으면)
DICT_PATH="$(dirname "$0")/custom-dict.sed"
if [ ! -f "$DICT_PATH" ]; then
    cat > "$DICT_PATH" << 'DICT'
# 커스텀 사전: 자주 오인식되는 단어를 교정합니다
# 형식: s/잘못된표현/올바른표현/g
# 필요에 따라 추가해주세요
s/라이브 클라스/라이브클래스/g
s/라이브 클래스/라이브클래스/g
DICT
    echo "✅ 커스텀 사전 생성 완료 (custom-dict.sed)"
fi

echo ""
echo "============================================"
echo "🎉 설치 완료!"
echo ""
echo "사용법:"
echo "  파일 변환:  ./transcribe.sh <음성파일>"
echo "  실시간 녹음: ./record-and-transcribe.sh"
echo "============================================"
