#!/bin/bash

set -euo pipefail

# Test script for MultiQC WDL workflow
echo "=== MultiQC WDL Test Script ==="

# Configuration
WDL_FILE="multiqc.wdl"
INPUT_DIR="testdata"
SAMPLE_NAME="test_multiqc"
OUTPUT_DIR="test_output"

# Check if WDL file exists
if [[ ! -f "$WDL_FILE" ]]; then
    echo "Error: WDL file $WDL_FILE not found!"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Check if input directory exists, create dummy data if not
if [[ ! -d "$INPUT_DIR" ]]; then
    echo "Warning: Input directory $INPUT_DIR not found!"
    echo "Creating dummy test data for MultiQC testing..."
    mkdir -p "$INPUT_DIR"
    
    # Create dummy FastQC data files
    echo "Creating dummy FastQC data..."
    mkdir -p "$INPUT_DIR/fastqc_data"
    
    # Create a dummy FastQC summary file
    cat > "$INPUT_DIR/fastqc_data/sample1_fastqc.zip" << 'EOF'
# This is a dummy FastQC zip file for testing
# In a real scenario, this would contain actual FastQC data
EOF
    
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

echo "Input files found: ${#INPUT_FILES[@]}"
for file in "${INPUT_FILES[@]}"; do
    echo "  - $file"
done
echo "Sample name: $SAMPLE_NAME"
echo "Output directory: $OUTPUT_DIR"
echo ""

# Create input JSON for miniwdl
cat > test_input.json << EOF
{
  "MultiQCWorkflow.input_files": $(printf '%s\n' "${INPUT_FILES[@]}" | jq -R . | jq -s .),
  "MultiQCWorkflow.sample_name": "$SAMPLE_NAME",
  "MultiQCWorkflow.output_dir": "multiqc_results",
  "MultiQCWorkflow.output_filename": "multiqc_report",
  "MultiQCWorkflow.force": true,
  "MultiQCWorkflow.data_dir": true
}
EOF

echo "Created input JSON:"
cat test_input.json
echo ""

# Run miniwdl
echo "Running MultiQC workflow with miniwdl..."
echo "Command: miniwdl run $WDL_FILE -i test_input.json --dir $OUTPUT_DIR"
echo ""

miniwdl run "$WDL_FILE" -i test_input.json --dir "$OUTPUT_DIR"

echo ""
echo "=== Test completed ==="
echo "Check the output directory: $OUTPUT_DIR"
echo "Results should be in: $OUTPUT_DIR/multiqc_results/" 