#!/bin/bash

set -euo pipefail

# Test script for FastQC WDL workflow
echo "=== FastQC WDL Test Script ==="

# Configuration
WDL_FILE="fastqc.wdl"
INPUT_FILE="testdata/MiSeq_Ecoli_MG1655_110721_PF_R1.fastq.gz"
SAMPLE_NAME="MiSeq_Ecoli_MG1655_110721_PF_R1"
OUTPUT_DIR="test_output"

# Check if input file exists
if [[ ! -f "$INPUT_FILE" ]]; then
    echo "Error: Input file $INPUT_FILE not found!"
    echo "Please ensure the test data file exists in the testdata directory."
    exit 1
fi

# Check if WDL file exists
if [[ ! -f "$WDL_FILE" ]]; then
    echo "Error: WDL file $WDL_FILE not found!"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

echo "Input file: $INPUT_FILE"
echo "Sample name: $SAMPLE_NAME"
echo "Output directory: $OUTPUT_DIR"
echo ""

# Create input JSON for miniwdl
cat > test_input.json << EOF
{
  "FastQCWorkflow.input_files": ["$INPUT_FILE"],
  "FastQCWorkflow.sample_name": "$SAMPLE_NAME",
  "FastQCWorkflow.output_dir": "fastqc_results",
  "FastQCWorkflow.extract": true,
  "FastQCWorkflow.threads": 1
}
EOF

echo "Created input JSON:"
cat test_input.json
echo ""

# Run miniwdl
echo "Running FastQC workflow with miniwdl..."
echo "Command: miniwdl run $WDL_FILE -i test_input.json --dir $OUTPUT_DIR"
echo ""

miniwdl run "$WDL_FILE" -i test_input.json --dir "$OUTPUT_DIR"

echo ""
echo "=== Test completed ==="
echo "Check the output directory: $OUTPUT_DIR"
echo "Results should be in: $OUTPUT_DIR/fastqc_results/" 