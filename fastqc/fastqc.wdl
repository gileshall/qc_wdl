version 1.0

task FastQC {
    input {
        # Required inputs
        File input_file                              # Single FASTQ, BAM, or SAM file to analyze
        String sample_name                           # Base name for output files

        # Output configuration
        String output_dir = "fastqc_results"        # Output directory name
        Boolean extract = false                      # Extract ZIP files (--extract/--noextract)
        
        # File format options
        String? format                               # Force format: fastq, bam, sam, bam_mapped, sam_mapped
        
        # Analysis options
        Boolean casava = false                       # Use Casava mode for Illumina pipeline files
        Boolean nano = false                         # Use Nano mode for Oxford Nanopore files
        Boolean nofilter = false                     # Disable default quality filters
        Boolean nogroup = false                      # Disable grouping of bases for reads >50bp
        Int min_length = 0                           # Minimum sequence length for analysis
        Int kmers = 7                               # Kmer length for Kmer analysis (2-10)
        
        # Quality thresholds and configuration files
        File? contaminants                           # Custom contaminants file
        File? adapters                              # Custom adapters file
        File? limits                                # Custom limits/thresholds file
        
        # Processing options
        Boolean quiet = false                       # Suppress progress messages
        String? temp_dir                            # Temporary directory for intermediate files
        String? java_options                        # Additional Java options
        
        # Runtime configuration
        String docker_image = "us-central1-docker.pkg.dev/broad-dsde-methods/fastqc/fastqc:v0.12.1"
        Int disk_gb = ceil(size(input_file, "GB") * 3) + 20                # 3x input size + 20GB scratch
        
        # Memory configuration
        Int memory_gb = 4                            # Memory in GB (default 4GB)
    }

    command <<<
        set -euo pipefail
        
        # Create output directory
        mkdir -p ~{output_dir}
        
        # Set temporary directory if specified
        ~{if defined(temp_dir) then "export TMPDIR=" + temp_dir else ""}
        
        # Build FastQC command
        fastqc_cmd="fastqc"
        
        # Add options
        ~{if extract then "fastqc_cmd=\"$fastqc_cmd --extract\"" else "fastqc_cmd=\"$fastqc_cmd --noextract\""}
        ~{if defined(format) then "fastqc_cmd=\"$fastqc_cmd --format " + format + "\"" else ""}
        ~{if casava then "fastqc_cmd=\"$fastqc_cmd --casava\"" else ""}
        ~{if nano then "fastqc_cmd=\"$fastqc_cmd --nano\"" else ""}
        ~{if nofilter then "fastqc_cmd=\"$fastqc_cmd --nofilter\"" else ""}
        ~{if nogroup then "fastqc_cmd=\"$fastqc_cmd --nogroup\"" else ""}
        ~{if quiet then "fastqc_cmd=\"$fastqc_cmd --quiet\"" else ""}
        ~{if defined(contaminants) then "fastqc_cmd=\"$fastqc_cmd --contaminants " + contaminants + "\"" else ""}
        ~{if defined(adapters) then "fastqc_cmd=\"$fastqc_cmd --adapters " + adapters + "\"" else ""}
        ~{if defined(limits) then "fastqc_cmd=\"$fastqc_cmd --limits " + limits + "\"" else ""}
        ~{if min_length > 0 then "fastqc_cmd=\"$fastqc_cmd --min_length " + min_length + "\"" else ""}
        ~{if kmers != 7 then "fastqc_cmd=\"$fastqc_cmd --kmers " + kmers + "\"" else ""}
        
        # Set threads to 1 and output directory
        fastqc_cmd="$fastqc_cmd --threads 1 --outdir ~{output_dir}"
        
        # Add Java options if specified
        ~{if defined(java_options) then "export JAVA_OPTS=\"" + java_options + "\"" else ""}
        
        # Log command for debugging
        echo "Running FastQC command:"
        echo "$fastqc_cmd ~{input_file}"
        echo ""
        
        # Run FastQC
        eval "$fastqc_cmd ~{input_file}"
        
        # Verify outputs were created
        echo ""
        echo "FastQC analysis complete. Output files:"
        ls -la ~{output_dir}/
        
        # Create summary of results
        echo ""
        echo "FastQC Summary for ~{sample_name}:"
        echo "=================================="
        echo "Input file: ~{basename(input_file)}"
        echo "Threads used: 1"
        echo "Output directory: ~{output_dir}"
        
        # Count successful outputs
        html_count=$(find ~{output_dir} -name "*.html" | wc -l)
        zip_count=$(find ~{output_dir} -name "*.zip" | wc -l)
        echo "HTML reports generated: $html_count"
        echo "ZIP files generated: $zip_count"
        
        # Check for any summary files and concatenate them
        if find ~{output_dir} -name "*summary.txt" -type f | head -1 | grep -q .; then
            echo ""
            echo "Concatenating summary files:"
            cat ~{output_dir}/*/summary.txt > ~{output_dir}/~{sample_name}_fastqc_summary.txt 2>/dev/null || true
        fi
        
        # Create a final status report
        echo ""
        echo "FastQC analysis completed successfully at $(date)"
    >>>

    output {
        Array[File] html_reports = glob("~{output_dir}/*.html")
        Array[File] zip_files = glob("~{output_dir}/*.zip")
        Array[File] summary_files = glob("~{output_dir}/*summary.txt")
        File? combined_summary = "~{output_dir}/~{sample_name}_fastqc_summary.txt"
        String output_directory = output_dir
        
        # Optional extracted content (only if extract=true)
        Array[File] extracted_dirs = if extract then glob("~{output_dir}/*/") else []
        Array[File] fastqc_data = if extract then glob("~{output_dir}/*/fastqc_data.txt") else []
        Array[File] images = if extract then glob("~{output_dir}/*/Images/*.png") else []
    }

    runtime {
        docker: docker_image
        cpu: 1
        memory: "~{memory_gb} GB"
        disks: "local-disk ~{disk_gb} SSD"
        maxRetries: 2
        preemptible: 2
    }

    parameter_meta {
        # Required inputs
        input_file: {
            description: "Single FASTQ, BAM, or SAM file to analyze with FastQC",
            category: "required"
        }
        sample_name: {
            description: "Base name for output files and directories",
            category: "required"
        }
        
        # Output configuration
        output_dir: {
            description: "Name of output directory to create",
            category: "common"
        }
        extract: {
            description: "Whether to extract ZIP files to show individual components",
            category: "common"
        }
        
        # File format options
        format: {
            description: "Force specific input format (fastq, bam, sam, bam_mapped, sam_mapped)",
            category: "common"
        }
        
        # Analysis options
        casava: {
            description: "Use Casava mode for processing Illumina pipeline output",
            category: "advanced"
        }
        nano: {
            description: "Use Nano mode optimized for Oxford Nanopore data",
            category: "advanced"
        }
        nofilter: {
            description: "Disable default quality filtering",
            category: "advanced"
        }
        nogroup: {
            description: "Show data for every base position (WARNING: can crash on long reads)",
            category: "advanced"
        }
        min_length: {
            description: "Minimum sequence length threshold for analysis",
            category: "advanced"
        }
        kmers: {
            description: "Kmer length for analysis (2-10, default 7)",
            category: "advanced"
        }
        
        # Configuration files
        contaminants: {
            description: "Custom contaminants file (tab-delimited: name\\tsequence)",
            category: "advanced"
        }
        adapters: {
            description: "Custom adapters file for adapter content analysis",
            category: "advanced"
        }
        limits: {
            description: "Custom limits file for warn/error thresholds",
            category: "advanced"
        }
        
        # Processing options
        quiet: {
            description: "Suppress progress messages",
            category: "advanced"
        }
        temp_dir: {
            description: "Directory for temporary files",
            category: "advanced"
        }
        java_options: {
            description: "Additional Java JVM options",
            category: "advanced"
        }
        
        # Runtime configuration
        docker_image: {
            description: "Docker image for FastQC execution",
            category: "advanced"
        }
        memory_gb: {
            description: "Memory allocation in GB",
            category: "runtime"
        }
        disk_gb: {
            description: "Disk space in GB (auto-calculated based on input size)",
            category: "runtime"
        }
        
        # Outputs
        html_reports: {
            description: "FastQC HTML report files"
        }
        zip_files: {
            description: "FastQC ZIP files containing raw data and plots"
        }
        summary_files: {
            description: "FastQC summary text files"
        }
        combined_summary: {
            description: "Concatenated summary file for all input files"
        }
        output_directory: {
            description: "Path to output directory"
        }
        extracted_dirs: {
            description: "Extracted directories (only if extract=true)"
        }
        fastqc_data: {
            description: "FastQC data files (only if extract=true)"
        }
        images: {
            description: "Generated plot images (only if extract=true)"
        }
    }

    meta {
        author: "Giles Hall"
        organization: "Broad Institute, DSP"
        email: "ghall@broadinstitute.org"
        description: "FastQC task for quality control analysis of a single sequencing file"
        version: "1.0.0"
        
        # Tool information
        tool_name: "FastQC"
        tool_version: "0.12.1"
        tool_url: "https://www.bioinformatics.babraham.ac.uk/projects/fastqc/"
        
        # WDL information
        wdl_version: "1.0"
        
        # Keywords for searchability
        keywords: ["quality control", "QC", "sequencing", "FASTQ", "BAM", "SAM", "bioinformatics"]
        
        # Change log
        changes: [
            "v1.0.0: Updated to process single file per task instance",
            "- Single file input instead of array",
            "- Fixed CPU count to 1",
            "- Removed CPU-related parameters",
            "- Simplified command execution"
        ]
    }
}

workflow FastQCWorkflow {
    input {
        # Required inputs
        Array[File] input_files
        String sample_name
        
        # Output configuration
        String output_dir = "fastqc_results"
        Boolean extract = false
        
        # File format options
        String? format
        
        # Analysis options
        Boolean casava = false
        Boolean nano = false
        Boolean nofilter = false
        Boolean nogroup = false
        Int min_length = 0
        Int kmers = 7
        
        # Quality thresholds and configuration files
        File? contaminants
        File? adapters
        File? limits
        
        # Processing options
        Boolean quiet = false
        String? temp_dir
        String? java_options
        
        # Runtime configuration
        String docker_image = "us-central1-docker.pkg.dev/broad-dsde-methods/fastqc/fastqc:v0.12.1"
        Int memory_gb = 4
    }
    
    scatter (input_file in input_files) {
        call FastQC {
            input:
                input_file = input_file,
                sample_name = sample_name,
                output_dir = output_dir,
                extract = extract,
                format = format,
                casava = casava,
                nano = nano,
                nofilter = nofilter,
                nogroup = nogroup,
                min_length = min_length,
                kmers = kmers,
                contaminants = contaminants,
                adapters = adapters,
                limits = limits,
                quiet = quiet,
                temp_dir = temp_dir,
                java_options = java_options,
                docker_image = docker_image,
                memory_gb = memory_gb
        }
    }
    
    output {
        Array[File] all_html_reports = flatten(FastQC.html_reports)
        Array[File] all_zip_files = flatten(FastQC.zip_files)
        Array[File] all_summary_files = flatten(FastQC.summary_files)
        Array[File] all_extracted_dirs = flatten(FastQC.extracted_dirs)
        Array[File] all_fastqc_data = flatten(FastQC.fastqc_data)
        Array[File] all_images = flatten(FastQC.images)
    }
    
    parameter_meta {
        # Required inputs
        input_files: {
            description: "Array of FASTQ, BAM, or SAM files to analyze with FastQC",
            category: "required"
        }
        sample_name: {
            description: "Base name for output files and directories",
            category: "required"
        }
        
        # Output configuration
        output_dir: {
            description: "Name of output directory to create",
            category: "common"
        }
        extract: {
            description: "Whether to extract ZIP files to show individual components",
            category: "common"
        }
        
        # File format options
        format: {
            description: "Force specific input format (fastq, bam, sam, bam_mapped, sam_mapped)",
            category: "common"
        }
        
        # Analysis options
        casava: {
            description: "Use Casava mode for processing Illumina pipeline output",
            category: "advanced"
        }
        nano: {
            description: "Use Nano mode optimized for Oxford Nanopore data",
            category: "advanced"
        }
        nofilter: {
            description: "Disable default quality filtering",
            category: "advanced"
        }
        nogroup: {
            description: "Show data for every base position (WARNING: can crash on long reads)",
            category: "advanced"
        }
        min_length: {
            description: "Minimum sequence length threshold for analysis",
            category: "advanced"
        }
        kmers: {
            description: "Kmer length for analysis (2-10, default 7)",
            category: "advanced"
        }
        
        # Configuration files
        contaminants: {
            description: "Custom contaminants file (tab-delimited: name\\tsequence)",
            category: "advanced"
        }
        adapters: {
            description: "Custom adapters file for adapter content analysis",
            category: "advanced"
        }
        limits: {
            description: "Custom limits file for warn/error thresholds",
            category: "advanced"
        }
        
        # Processing options
        quiet: {
            description: "Suppress progress messages",
            category: "advanced"
        }
        temp_dir: {
            description: "Directory for temporary files",
            category: "advanced"
        }
        java_options: {
            description: "Additional Java JVM options",
            category: "advanced"
        }
        
        # Runtime configuration
        docker_image: {
            description: "Docker image for FastQC execution",
            category: "advanced"
        }
        memory_gb: {
            description: "Memory allocation in GB",
            category: "runtime"
        }
        
        # Outputs
        html_reports: {
            description: "FastQC HTML report files (array per input file)"
        }
        zip_files: {
            description: "FastQC ZIP files containing raw data and plots (array per input file)"
        }
        summary_files: {
            description: "FastQC summary text files (array per input file)"
        }
        combined_summaries: {
            description: "Concatenated summary file for each input file"
        }
        output_directories: {
            description: "Path to output directory for each input file"
        }
        extracted_dirs: {
            description: "Extracted directories (array per input file, only if extract=true)"
        }
        fastqc_data: {
            description: "FastQC data files (array per input file, only if extract=true)"
        }
        images: {
            description: "Generated plot images (array per input file, only if extract=true)"
        }
    }
    
    meta {
        author: "Giles Hall"
        organization: "Broad Institute, DSP"
        email: "ghall@broadinstitute.org"
        description: "Workflow for running FastQC quality control analysis on sequencing data with scattered execution"
        version: "1.0.0"
        
        # Tool information
        tool_name: "FastQC"
        tool_version: "0.12.1"
        tool_url: "https://www.bioinformatics.babraham.ac.uk/projects/fastqc/"
        
        # WDL information
        wdl_version: "1.0"
        
        # Keywords for searchability
        keywords: ["quality control", "QC", "sequencing", "FASTQ", "BAM", "SAM", "bioinformatics", "workflow", "scatter"]
        
        # Change log
        changes: [
            "v1.0.0: Updated workflow to scatter over input files",
            "- Each input file processed in separate task instance",
            "- Fixed CPU count to 1 per task",
            "- Removed CPU-related parameters",
            "- Updated outputs to handle scattered results"
        ]
    }
}
