# Bioinformatics WDL Workflows

This repository contains WDL workflows for common bioinformatics tools, organized by tool type.

## Directory Structure

```
.
├── fastqc/                    # FastQC quality control workflow
│   ├── fastqc.wdl            # FastQC WDL task and workflow
│   ├── Dockerfile            # FastQC Docker container
│   ├── build_docker.sh       # Build and push Docker image
│   ├── test_fastqc.sh        # Test WDL workflow
│   ├── test_docker.sh        # Test Docker + WDL integration
│   └── .dockerignore         # Docker build optimization
├── multiqc/                   # MultiQC aggregation workflow
│   ├── multiqc.wdl           # MultiQC WDL task and workflow
│   ├── Dockerfile            # MultiQC Docker container
│   ├── build_docker.sh       # Build and push Docker image
│   ├── test_multiqc.sh       # Test WDL workflow
│   ├── test_docker.sh        # Test Docker + WDL integration
│   └── .dockerignore         # Docker build optimization
└── README.md                 # This file
```

## FastQC Workflow

FastQC is a quality control tool for high throughput sequencing data.

### Features
- Comprehensive FastQC analysis with all command line options
- Cross-platform Docker container (x86_64 compatible)
- Public Docker image available on Google Cloud Artifact Registry
- Simple memory and disk configuration
- Comprehensive output handling

### Usage

#### Local Testing
```bash
cd fastqc
./test_fastqc.sh
```

#### Docker Build and Push
```bash
cd fastqc
./build_docker.sh --push
```

#### Manual Docker Usage
```bash
cd fastqc
docker build -t fastqc:v0.12.1 .
docker run --rm -v $(pwd):/data fastqc:v0.12.1 input.fastq.gz
```

### Public Docker Image
```
us-central1-docker.pkg.dev/broad-dsde-methods/fastqc/fastqc:v0.12.1
```

## MultiQC Workflow

MultiQC aggregates results from bioinformatics analyses into a single report.

### Features
- Comprehensive MultiQC analysis with all command line options
- Cross-platform Docker container (x86_64 compatible)
- Public Docker image available on Google Cloud Artifact Registry
- Support for multiple input file types (FastQC, BAM, etc.)
- Interactive and static plot generation

### Usage

#### Local Testing
```bash
cd multiqc
./test_multiqc.sh
```

#### Docker Build and Push
```bash
cd multiqc
./build_docker.sh --push
```

#### Manual Docker Usage
```bash
cd multiqc
docker build -t multiqc:v1.18 .
docker run --rm -v $(pwd):/data multiqc:v1.18 .
```

### Public Docker Image
```
us-central1-docker.pkg.dev/broad-dsde-methods/multiqc/multiqc:v1.18
```

## Common Features

### Cross-Platform Support
Both workflows automatically detect Apple Silicon (ARM64) and cross-build to x86_64 for pipeline compatibility.

### Public Docker Images
All Docker images are pushed to Google Cloud Artifact Registry as public repositories, making them accessible to pipeline engines.

### Simplified Configuration
- No complex memory calculations
- Straightforward parameter structure
- Easy to understand and modify

### Comprehensive Testing
- Local WDL testing with miniwdl
- Docker container testing
- End-to-end integration testing

## Requirements

- Docker
- miniwdl (for local testing)
- gcloud CLI (for pushing to GCS)

## Author

Giles Hall  
Broad Institute, DSP  
ghall@broadinstitute.org 