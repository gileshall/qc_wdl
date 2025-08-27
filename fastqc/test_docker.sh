#!/bin/bash

set -euo pipefail

# Test script for Docker container with WDL workflow
echo "=== Docker + WDL Test Script ==="

# Configuration
IMAGE_NAME="fastqc"
TAG="v0.12.1"
FULL_IMAGE_NAME="${IMAGE_NAME}:${TAG}"
WDL_FILE="fastqc.wdl"
INPUT_FILE="testdata/MiSeq_Ecoli_MG1655_110721_PF_R1.fastq.gz"
SAMPLE_NAME="MiSeq_Ecoli_MG1655_110721_PF_R1"
OUTPUT_DIR="test_docker_output"

# Detect architecture for platform-specific testing
ARCH=$(uname -m)
if [[ "$ARCH" == "arm64" ]]; then
    echo "🖥️  Detected Apple Silicon (ARM64) - will use x86_64 container"
    DOCKER_PLATFORM="linux/amd64"
else
    echo "🖥️  Detected architecture: $ARCH"
    DOCKER_PLATFORM=""
fi

# Build Docker image
echo "Building Docker image..."
./build_docker.sh

if [[ $? -ne 0 ]]; then
    echo "❌ Docker build failed!"
    exit 1
fi

echo ""
echo "Testing Docker container with WDL workflow..."

# Check if input file exists
if [[ ! -f "$INPUT_FILE" ]]; then
    echo "Warning: Input file $INPUT_FILE not found!"
    echo "Creating a dummy test file for container testing..."
    mkdir -p testdata
    echo "@test_read" > testdata/test.fastq
    echo "ATCGATCGATCG" >> testdata/test.fastq
    echo "+" >> testdata/test.fastq
    echo "IIIIIIIIIIII" >> testdata/test.fastq
    INPUT_FILE="testdata/test.fastq"
    SAMPLE_NAME="test"
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Create input JSON with custom Docker image
cat > test_docker_input.json << EOF
{
  "FastQCWorkflow.input_files": ["$INPUT_FILE"],
  "FastQCWorkflow.sample_name": "$SAMPLE_NAME",
  "FastQCWorkflow.output_dir": "fastqc_results",
  "FastQCWorkflow.extract": true,
  "FastQCWorkflow.threads": 1,
  "FastQCWorkflow.docker_image": "$FULL_IMAGE_NAME"
}
EOF

echo "Created input JSON with custom Docker image:"
cat test_docker_input.json
echo ""

# Run miniwdl with custom Docker image
echo "Running FastQC workflow with custom Docker container..."
echo "Command: miniwdl run $WDL_FILE -i test_docker_input.json --dir $OUTPUT_DIR"
echo ""

miniwdl run "$WDL_FILE" -i test_docker_input.json --dir "$OUTPUT_DIR"

echo ""
echo "=== Docker + WDL Test completed ==="
echo "Check the output directory: $OUTPUT_DIR"
echo "Results should be in: $OUTPUT_DIR/fastqc_results/"
echo ""
echo "Docker image used: $FULL_IMAGE_NAME"
if [[ "$ARCH" == "arm64" ]]; then
    echo "Platform: x86_64 (cross-built for pipeline compatibility)"
fi 