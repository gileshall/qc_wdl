version 1.0

task MultiQC {
    input {
        # Required inputs
        Array[File] input_files                    # FastQC, BAM, or other QC files to analyze
        String sample_name                         # Base name for output files

        # Output configuration
        String output_dir = "multiqc_results"      # Output directory name
        String output_filename = "multiqc_report"  # Base name for output files
        
        # Analysis options
        Boolean force = false                      # Overwrite existing reports
        Boolean quiet = false                      # Suppress progress messages
        Boolean verbose = false                    # Increase output verbosity
        Boolean strict = false                     # Strict mode - exit with error if no data found
        
        # Module options
        String module = "fastqc"                   # Module to use (default: auto-detect)
        Boolean no_ansi = false                    # Disable ANSI color codes
        Boolean no_data_dir = false                # Don't create data directory
        Boolean no_report = false                  # Don't generate report
        
        # Template and styling
        String template = "default"                # Report template to use
        String? template_dir                       # Custom template directory
        String? css                                # Custom CSS file
        
        # Data export options
        Boolean data_dir = true                    # Create data directory with report data
        Boolean export_plots = false               # Export plots as static images
        String plots_format = "png"                # Plot format (png, svg, pdf)
        Boolean plots_flat = false                 # Use flat plots (no interactive)
        Boolean plots_interactive = true           # Use interactive plots
        
        # Runtime configuration
        String docker_image = "us-central1-docker.pkg.dev/broad-dsde-methods/multiqc/multiqc:v1.18"
        Int cpu_cores = 1
        Int disk_gb = ceil(size(input_files, "GB") * 2) + 10  # 2x input size + 10GB scratch
        
        # Memory configuration
        Int memory_gb = 4                          # Memory in GB (default 4GB)
    }

    command <<<
        set -euo pipefail
        
        # Create output directory
        mkdir -p ~{output_dir}
        
        # Build MultiQC command
        multiqc_cmd="multiqc"
        
        # Add options
        ~{if force then "multiqc_cmd=\"$multiqc_cmd --force\"" else ""}
        ~{if quiet then "multiqc_cmd=\"$multiqc_cmd --quiet\"" else ""}
        ~{if verbose then "multiqc_cmd=\"$multiqc_cmd --verbose\"" else ""}
        ~{if strict then "multiqc_cmd=\"$multiqc_cmd --strict\"" else ""}
        ~{if no_ansi then "multiqc_cmd=\"$multiqc_cmd --no-ansi\"" else ""}
        ~{if no_data_dir then "multiqc_cmd=\"$multiqc_cmd --no-data-dir\"" else ""}
        ~{if no_report then "multiqc_cmd=\"$multiqc_cmd --no-report\"" else ""}
        ~{if defined(module) then "multiqc_cmd=\"$multiqc_cmd --module " + module + "\"" else ""}
        ~{if defined(template) then "multiqc_cmd=\"$multiqc_cmd --template " + template + "\"" else ""}
        ~{if defined(template_dir) then "multiqc_cmd=\"$multiqc_cmd --template-dir " + template_dir + "\"" else ""}
        ~{if defined(css) then "multiqc_cmd=\"$multiqc_cmd --css " + css + "\"" else ""}
        ~{if data_dir then "multiqc_cmd=\"$multiqc_cmd --data-dir\"" else ""}
        ~{if export_plots then "multiqc_cmd=\"$multiqc_cmd --export-plots\"" else ""}
        ~{if defined(plots_format) then "multiqc_cmd=\"$multiqc_cmd --plots-format " + plots_format + "\"" else ""}
        ~{if plots_flat then "multiqc_cmd=\"$multiqc_cmd --plots-flat\"" else ""}
        ~{if !plots_interactive then "multiqc_cmd=\"$multiqc_cmd --no-interactive\"" else ""}
        
        # Set output directory and filename
        multiqc_cmd="$multiqc_cmd --outdir ~{output_dir} --filename ~{output_filename}"
        
        # Log command for debugging
        echo "Running MultiQC command:"
        echo "$multiqc_cmd ~{sep=' ' input_files}"
        echo ""
        
        # Run MultiQC
        eval "$multiqc_cmd ~{sep=' ' input_files}"
        
        # Verify outputs were created
        echo ""
        echo "MultiQC analysis complete. Output files:"
        ls -la ~{output_dir}/
        
        # Create summary of results
        echo ""
        echo "MultiQC Summary for ~{sample_name}:"
        echo "=================================="
        echo "Input files: ~{length(input_files)}"
        echo "Output directory: ~{output_dir}"
        
        # Count successful outputs
        html_count=$(find ~{output_dir} -name "*.html" | wc -l)
        data_count=$(find ~{output_dir} -name "*.txt" | wc -l)
        echo "HTML reports generated: $html_count"
        echo "Data files generated: $data_count"
        
        # Create a final status report
        echo ""
        echo "MultiQC analysis completed successfully at $(date)"
    >>>

    output {
        Array[File] html_reports = glob("~{output_dir}/*.html")
        Array[File] data_files = glob("~{output_dir}/*.txt")
        Array[File] plots = glob("~{output_dir}/*.png")
        String output_directory = output_dir
        
        # Main report file
        File? main_report = "~{output_dir}/~{output_filename}.html"
        File? data_dir_path = "~{output_dir}/~{output_filename}_data"
    }

    runtime {
        docker: docker_image
        cpu: cpu_cores
        memory: "~{memory_gb} GB"
        disks: "local-disk ~{disk_gb} SSD"
        maxRetries: 2
        preemptible: 2
    }

    parameter_meta {
        # Required inputs
        input_files: {
            description: "Array of FastQC, BAM, or other QC files to analyze with MultiQC",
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
        output_filename: {
            description: "Base name for output files",
            category: "common"
        }
        
        # Analysis options
        force: {
            description: "Overwrite existing reports",
            category: "common"
        }
        quiet: {
            description: "Suppress progress messages",
            category: "advanced"
        }
        verbose: {
            description: "Increase output verbosity",
            category: "advanced"
        }
        strict: {
            description: "Strict mode - exit with error if no data found",
            category: "advanced"
        }
        
        # Module options
        module: {
            description: "Module to use (default: auto-detect)",
            category: "common"
        }
        no_ansi: {
            description: "Disable ANSI color codes",
            category: "advanced"
        }
        no_data_dir: {
            description: "Don't create data directory",
            category: "advanced"
        }
        no_report: {
            description: "Don't generate report",
            category: "advanced"
        }
        
        # Template and styling
        template: {
            description: "Report template to use",
            category: "common"
        }
        template_dir: {
            description: "Custom template directory",
            category: "advanced"
        }
        css: {
            description: "Custom CSS file",
            category: "advanced"
        }
        
        # Data export options
        data_dir: {
            description: "Create data directory with report data",
            category: "common"
        }
        export_plots: {
            description: "Export plots as static images",
            category: "common"
        }
        plots_format: {
            description: "Plot format (png, svg, pdf)",
            category: "common"
        }
        plots_flat: {
            description: "Use flat plots (no interactive)",
            category: "advanced"
        }
        plots_interactive: {
            description: "Use interactive plots",
            category: "common"
        }
        
        # Runtime configuration
        docker_image: {
            description: "Docker image for MultiQC execution",
            category: "advanced"
        }
        cpu_cores: {
            description: "Number of CPU cores to request",
            category: "runtime"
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
            description: "MultiQC HTML report files"
        }
        data_files: {
            description: "MultiQC data files"
        }
        plots: {
            description: "Generated plot images"
        }
        output_directory: {
            description: "Path to output directory"
        }
        main_report: {
            description: "Main MultiQC HTML report"
        }
        data_dir_path: {
            description: "Path to data directory"
        }
    }

    meta {
        author: "Giles Hall"
        organization: "Broad Institute, DSP"
        email: "ghall@broadinstitute.org"
        description: "Comprehensive MultiQC task for aggregating quality control reports"
        version: "1.0.0"
        
        # Tool information
        tool_name: "MultiQC"
        tool_version: "1.18"
        tool_url: "https://multiqc.info/"
        
        # WDL information
        wdl_version: "1.0"
        
        # Keywords for searchability
        keywords: ["quality control", "QC", "sequencing", "aggregation", "reports", "bioinformatics"]
        
        # Change log
        changes: [
            "v1.0.0: Initial MultiQC implementation with essential features",
            "- Support for all MultiQC command line options",
            "- Simple memory and disk configuration",
            "- Comprehensive output handling",
            "- Straightforward runtime configuration"
        ]
    }
}

workflow MultiQCWorkflow {
    input {
        # Required inputs
        Array[File] input_files
        String sample_name
        
        # Output configuration
        String output_dir = "multiqc_results"
        String output_filename = "multiqc_report"
        
        # Analysis options
        Boolean force = false
        Boolean quiet = false
        Boolean verbose = false
        Boolean strict = false
        
        # Module options
        String module = "fastqc"
        
        # Template and styling
        String template = "default"
        String? template_dir
        String? css
        
        # Data export options
        Boolean data_dir = true
        Boolean export_plots = false
        String plots_format = "png"
        Boolean plots_flat = false
        Boolean plots_interactive = true
        
        # Runtime configuration
        String docker_image = "us-central1-docker.pkg.dev/broad-dsde-methods/multiqc/multiqc:v1.18"
        Int? cpu_cores
        Int memory_gb = 4
    }
    
    call MultiQC {
        input:
            input_files = input_files,
            sample_name = sample_name,
            output_dir = output_dir,
            output_filename = output_filename,
            force = force,
            quiet = quiet,
            verbose = verbose,
            strict = strict,
            module = module,
            template = template,
            template_dir = template_dir,
            css = css,
            data_dir = data_dir,
            export_plots = export_plots,
            plots_format = plots_format,
            plots_flat = plots_flat,
            plots_interactive = plots_interactive,
            docker_image = docker_image,
            cpu_cores = if defined(cpu_cores) then select_first([cpu_cores]) else 1,
            memory_gb = memory_gb
    }
    
    output {
        Array[File] html_reports = MultiQC.html_reports
        Array[File] data_files = MultiQC.data_files
        Array[File] plots = MultiQC.plots
        String output_directory = MultiQC.output_directory
        File? main_report = MultiQC.main_report
        File? data_dir_path = MultiQC.data_dir_path
    }
    
    parameter_meta {
        # Required inputs
        input_files: {
            description: "Array of FastQC, BAM, or other QC files to analyze with MultiQC",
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
        output_filename: {
            description: "Base name for output files",
            category: "common"
        }
        
        # Analysis options
        force: {
            description: "Overwrite existing reports",
            category: "common"
        }
        quiet: {
            description: "Suppress progress messages",
            category: "advanced"
        }
        verbose: {
            description: "Increase output verbosity",
            category: "advanced"
        }
        strict: {
            description: "Strict mode - exit with error if no data found",
            category: "advanced"
        }
        
        # Module options
        module: {
            description: "Module to use (default: auto-detect)",
            category: "common"
        }
        
        # Template and styling
        template: {
            description: "Report template to use",
            category: "common"
        }
        template_dir: {
            description: "Custom template directory",
            category: "advanced"
        }
        css: {
            description: "Custom CSS file",
            category: "advanced"
        }
        
        # Data export options
        data_dir: {
            description: "Create data directory with report data",
            category: "common"
        }
        export_plots: {
            description: "Export plots as static images",
            category: "common"
        }
        plots_format: {
            description: "Plot format (png, svg, pdf)",
            category: "common"
        }
        plots_flat: {
            description: "Use flat plots (no interactive)",
            category: "advanced"
        }
        plots_interactive: {
            description: "Use interactive plots",
            category: "common"
        }
        
        # Runtime configuration
        docker_image: {
            description: "Docker image for MultiQC execution",
            category: "advanced"
        }
        cpu_cores: {
            description: "Number of CPU cores to request (defaults to 1 if not specified)",
            category: "runtime"
        }
        memory_gb: {
            description: "Memory allocation in GB",
            category: "runtime"
        }
        
        # Outputs
        html_reports: {
            description: "MultiQC HTML report files"
        }
        data_files: {
            description: "MultiQC data files"
        }
        plots: {
            description: "Generated plot images"
        }
        output_directory: {
            description: "Path to output directory"
        }
        main_report: {
            description: "Main MultiQC HTML report"
        }
        data_dir_path: {
            description: "Path to data directory"
        }
    }
    
    meta {
        author: "Giles Hall"
        organization: "Broad Institute, DSP"
        email: "ghall@broadinstitute.org"
        description: "Workflow for running MultiQC aggregation of quality control reports"
        version: "1.0.0"
        
        # Tool information
        tool_name: "MultiQC"
        tool_version: "1.18"
        tool_url: "https://multiqc.info/"
        
        # WDL information
        wdl_version: "1.0"
        
        # Keywords for searchability
        keywords: ["quality control", "QC", "sequencing", "aggregation", "reports", "bioinformatics", "workflow"]
        
        # Change log
        changes: [
            "v1.0.0: Initial workflow implementation",
            "- Wraps MultiQC task with all available parameters",
            "- Provides comprehensive output handling",
            "- Supports all MultiQC analysis options",
            "- Flexible runtime configuration"
        ]
    }
} 