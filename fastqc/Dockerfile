FROM ubuntu:22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV FASTQC_VERSION=0.12.1

# Install system dependencies
RUN apt-get update && apt-get install -y \
    wget \
    unzip \
    default-jre \
    default-jdk \
    perl \
    build-essential \
    libgd-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libtiff5-dev \
    libwebp-dev \
    libxpm-dev \
    libx11-dev \
    libxt-dev \
    libfontconfig1-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    libxft-dev \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install FastQC
WORKDIR /opt
RUN wget https://www.bioinformatics.babraham.ac.uk/projects/fastqc/fastqc_v${FASTQC_VERSION}.zip \
    && unzip fastqc_v${FASTQC_VERSION}.zip \
    && chmod +x FastQC/fastqc \
    && ln -s /opt/FastQC/fastqc /usr/local/bin/fastqc

# Create a non-root user
RUN useradd -m -s /bin/bash fastqc && \
    chown -R fastqc:fastqc /opt/FastQC

# Set working directory
WORKDIR /data

# Switch to non-root user
USER fastqc

# Set default command
ENTRYPOINT ["fastqc"]
CMD ["--help"] 