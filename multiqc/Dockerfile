FROM ubuntu:22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV MULTIQC_VERSION=1.18

# Install system dependencies
RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    python3-dev \
    build-essential \
    wget \
    curl \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install MultiQC
RUN pip3 install --no-cache-dir multiqc==${MULTIQC_VERSION}

# Create a non-root user
RUN useradd -m -s /bin/bash multiqc

# Set working directory
WORKDIR /data

# Switch to non-root user
USER multiqc

# Set default command
ENTRYPOINT ["multiqc"]
CMD ["--help"] 