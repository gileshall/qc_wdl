#!/bin/bash

set -euo pipefail

# Configuration
IMAGE_NAME="fastqc"
TAG="v0.12.1"
FULL_IMAGE_NAME="${IMAGE_NAME}:${TAG}"

# GCS Artifact Registry configuration
GCS_PROJECT_ID="broad-dsde-methods"
GCS_REGION="us-central1"
GCS_REPOSITORY="fastqc"
GCS_IMAGE_NAME="${GCS_REGION}-docker.pkg.dev/${GCS_PROJECT_ID}/${GCS_REPOSITORY}/${IMAGE_NAME}:${TAG}"

# Build script for FastQC Docker container
echo "=== FastQC Docker Build Script ==="

# Show usage if help requested
if [[ $# -gt 0 && ("$1" == "-h" || "$1" == "--help") ]]; then
    echo "Usage: $0 [--push]"
    echo ""
    echo "Options:"
    echo "  --push    Build and push to Google Cloud Artifact Registry"
    echo "  -h, --help Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                    # Build locally only"
    echo "  $0 --push            # Build and push to GCS"
    exit 0
fi

# Parse command line arguments
PUSH_TO_GCS=false
if [[ $# -gt 0 && "$1" == "--push" ]]; then
    PUSH_TO_GCS=true
    echo "🚀 Push mode enabled - will build and push to GCS Artifact Registry"
    
    # Check if gcloud is available
    if ! command -v gcloud &> /dev/null; then
        echo "❌ Error: gcloud CLI is not installed or not in PATH"
        echo "Please install gcloud CLI: https://cloud.google.com/sdk/docs/install"
        exit 1
    fi
    
    # Check if user is authenticated
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
        echo "❌ Error: Not authenticated with gcloud"
        echo "Please run: gcloud auth login"
        exit 1
    fi
    
    # Check if user has necessary permissions
    echo "Checking permissions for project: $GCS_PROJECT_ID"
    if ! gcloud projects describe "$GCS_PROJECT_ID" &>/dev/null; then
        echo "❌ Error: Cannot access project '$GCS_PROJECT_ID'"
        echo "Please check your permissions or set the correct project:"
        echo "  gcloud config set project $GCS_PROJECT_ID"
        exit 1
    fi
fi

# Detect architecture and set build platform
ARCH=$(uname -m)
if [[ "$ARCH" == "arm64" ]]; then
    echo "🖥️  Detected Apple Silicon (ARM64) - cross-building to x86_64 for pipeline compatibility"
    BUILD_PLATFORM="linux/amd64"
    echo "Build platform: $BUILD_PLATFORM"
else
    echo "🖥️  Detected architecture: $ARCH"
    BUILD_PLATFORM="linux/$ARCH"
fi

echo "Building Docker image: $FULL_IMAGE_NAME"
echo ""

# Build the Docker image with platform specification
echo "Building image..."
docker build --platform "$BUILD_PLATFORM" -t "$FULL_IMAGE_NAME" .

if [[ $? -eq 0 ]]; then
    echo ""
    echo "✅ Docker image built successfully!"
    echo "Image: $FULL_IMAGE_NAME"
    
    # Test the container
    echo ""
    echo "Testing container..."
    if [[ "$ARCH" == "arm64" ]]; then
        echo "Testing x86_64 container on ARM64 host..."
        docker run --platform linux/amd64 --rm "$FULL_IMAGE_NAME" --version
    else
        docker run --rm "$FULL_IMAGE_NAME" --version
    fi
    
    echo ""
    echo "✅ Container test successful!"
    echo ""
    if [[ "$ARCH" == "arm64" ]]; then
        echo "📋 Cross-platform build completed:"
        echo "   - Built for: linux/amd64 (x86_64)"
        echo "   - Compatible with: Most pipeline engines and cloud platforms"
        echo "   - Local testing: Uses emulation (slower but functional)"
        echo ""
    fi
    
    # Push to GCS Artifact Registry if requested
    if [[ "$PUSH_TO_GCS" == "true" ]]; then
        echo "📤 Pushing to Google Cloud Artifact Registry..."
        echo "Repository: $GCS_IMAGE_NAME"
        echo ""
        
        # Tag the local image for GCS
        echo "Tagging image for GCS..."
        docker tag "$FULL_IMAGE_NAME" "$GCS_IMAGE_NAME"
        
        # Configure Docker for GCS Artifact Registry
        echo "Configuring Docker for GCS Artifact Registry..."
        gcloud auth configure-docker "$GCS_REGION"-docker.pkg.dev --quiet
        
        # Check if repository exists, create if it doesn't
        echo "Checking if repository exists..."
        if ! gcloud artifacts repositories describe "$GCS_REPOSITORY" --location="$GCS_REGION" --project="$GCS_PROJECT_ID" &>/dev/null; then
            echo "Repository '$GCS_REPOSITORY' not found. Creating it..."
            gcloud artifacts repositories create "$GCS_REPOSITORY" \
                --repository-format=docker \
                --location="$GCS_REGION" \
                --project="$GCS_PROJECT_ID" \
                --description="FastQC Docker images for bioinformatics workflows"
            
            if [[ $? -eq 0 ]]; then
                echo "✅ Repository created successfully!"
            else
                echo "❌ Failed to create repository. Please check your permissions."
                exit 1
            fi
        else
            echo "✅ Repository '$GCS_REPOSITORY' already exists."
        fi
        
        # Make repository public for pipeline access
        echo "Making repository public..."
        gcloud artifacts repositories add-iam-policy-binding "$GCS_REPOSITORY" \
            --location="$GCS_REGION" \
            --project="$GCS_PROJECT_ID" \
            --member="allUsers" \
            --role="roles/artifactregistry.reader"
        
        if [[ $? -eq 0 ]]; then
            echo "✅ Repository made public successfully!"
        else
            echo "⚠️  Warning: Could not make repository public. Image may not be accessible to pipeline engines."
            echo "You may need to manually set repository permissions."
        fi
        
        # Push to GCS
        echo "Pushing image to GCS..."
        docker push "$GCS_IMAGE_NAME"
        
        if [[ $? -eq 0 ]]; then
            echo ""
            echo "✅ Successfully pushed to GCS Artifact Registry!"
            echo "Public image URL: $GCS_IMAGE_NAME"
            echo ""
            echo "To use with your WDL workflow, update the docker_image parameter to:"
            echo "  docker_image = \"$GCS_IMAGE_NAME\""
            echo ""
            echo "Or use the public URL:"
            echo "  docker_image = \"us-central1-docker.pkg.dev/broad-dsde-methods/fastqc/fastqc:v0.12.1\""
        else
            echo ""
            echo "❌ Failed to push to GCS Artifact Registry!"
            echo "Please check your gcloud authentication and permissions."
            exit 1
        fi
    else
        echo "Usage examples:"
        if [[ "$ARCH" == "arm64" ]]; then
            echo "  docker run --platform linux/amd64 --rm -v \$(pwd):/data $FULL_IMAGE_NAME input.fastq.gz"
            echo "  docker run --platform linux/amd64 --rm -v \$(pwd):/data $FULL_IMAGE_NAME --help"
        else
            echo "  docker run --rm -v \$(pwd):/data $FULL_IMAGE_NAME input.fastq.gz"
            echo "  docker run --rm -v \$(pwd):/data $FULL_IMAGE_NAME --help"
        fi
        echo ""
        echo "To use with your WDL workflow, update the docker_image parameter to:"
        echo "  docker_image = \"$FULL_IMAGE_NAME\""
        echo ""
        echo "To build and push to GCS Artifact Registry, run:"
        echo "  ./build_docker.sh --push"
    fi
    
else
    echo ""
    echo "❌ Docker build failed!"
    exit 1
fi 
