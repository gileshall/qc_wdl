#!/bin/bash

set -euo pipefail

# Test script for Docker container with WDL workflow
echo "=== MultiQC Docker + WDL Test Script ==="

# Configuration
IMAGE_NAME="multiqc"
TAG="v1.18"
FULL_IMAGE_NAME="${IMAGE_NAME}:${TAG}"
WDL_FILE="multiqc.wdl"
INPUT_DIR="testdata"
SAMPLE_NAME="test_multiqc"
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

# Check if input directory exists, create dummy data if not
if [[ ! -d "$INPUT_DIR" ]]; then
    echo "Warning: Input directory $INPUT_DIR not found!"
    echo "Creating dummy test data for MultiQC testing..."
    mkdir -p "$INPUT_DIR"
    
    # Create dummy FastQC data files
    echo "Creating dummy FastQC data..."
    mkdir -p "$INPUT_DIR/fastqc_data"
    
    # Create a dummy FastQC data file
    cat > "$INPUT_DIR/fastqc_data/sample1_fastqc_data.txt" << 'EOF'
##FastQC	0.12.1
>>Basic Statistics	pass
#Measure	Value
Total Sequences	1000000
Filtered Sequences	0
Sequence length	150
%GC	50
>>END_MODULE
EOF
    
    # Create another dummy file
    cat > "$INPUT_DIR/fastqc_data/sample2_fastqc_data.txt" << 'EOF'
##FastQC	0.12.1
>>Basic Statistics	pass
#Measure	Value
Total Sequences	2000000
Filtered Sequences	0
Sequence length	150
%GC	52
>>END_MODULE
EOF
    
    echo "Created dummy test data in $INPUT_DIR/"
fi

# Find all potential input files
INPUT_FILES=()
if [[ -d "$INPUT_DIR" ]]; then
    # Look for common MultiQC input files
    while IFS= read -r -d '' file; do
        INPUT_FILES+=("$file")
    done < <(find "$INPUT_DIR" -type f \( -name "*.txt" -o -name "*.zip" -o -name "*.html" -o -name "*.json" \) -print0 2>/dev/null)
fi

# If no files found, create a simple test file
if [[ ${#INPUT_FILES[@]} -eq 0 ]]; then
    echo "No input files found. Creating a simple test file..."
    cat > "$INPUT_DIR/test_data.txt" << 'EOF'
# Test data for MultiQC
Sample1	1000000	150	50
Sample2	2000000	150	52
EOF
    INPUT_FILES=("$INPUT_DIR/test_data.txt")
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Create input JSON with custom Docker image
cat > test_docker_input.json << EOF
{
  "MultiQCWorkflow.input_files": $(printf '%s\n' "${INPUT_FILES[@]}" | jq -R . | jq -s .),
  "MultiQCWorkflow.sample_name": "$SAMPLE_NAME",
  "MultiQCWorkflow.output_dir": "multiqc_results",
  "MultiQCWorkflow.output_filename": "multiqc_report",
  "MultiQCWorkflow.force": true,
  "MultiQCWorkflow.data_dir": true,
  "MultiQCWorkflow.docker_image": "$FULL_IMAGE_NAME"
}
EOF

echo "Created input JSON with custom Docker image:"
cat test_docker_input.json
echo ""

# Run miniwdl with custom Docker image
echo "Running MultiQC workflow with custom Docker container..."
echo "Command: miniwdl run $WDL_FILE -i test_docker_input.json --dir $OUTPUT_DIR"
echo ""

miniwdl run "$WDL_FILE" -i test_docker_input.json --dir "$OUTPUT_DIR"

echo ""
echo "=== Docker + WDL Test completed ==="
echo "Check the output directory: $OUTPUT_DIR"
echo "Results should be in: $OUTPUT_DIR/multiqc_results/"
echo ""
echo "Docker image used: $FULL_IMAGE_NAME"
if [[ "$ARCH" == "arm64" ]]; then
    echo "Platform: x86_64 (cross-built for pipeline compatibility)"
fi 