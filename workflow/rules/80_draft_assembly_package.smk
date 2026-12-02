

rule draft_assembly_package:
    input:
        str_path(
            manifest.get_dir("results"),
            "bpa_draft_assembly",
            "post_assembly_package_to_transfer_server.done",
        ),


rule post_assembly_package_to_transfer_server:
    input:
        bpa_package=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "bpa_package"
        ),
        dp_foldername=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "foldername"
        ),
    output:
        flagfile=touch(
            str_path(
                manifest.get_dir("results"),
                "bpa_draft_assembly",
                "post_assembly_package_to_transfer_server.done",
            )
        ),
    log:
        str_path(log_dir_base, "post_assembly_package_to_transfer_server.log"),
    benchmark:
        str_path(log_dir_base, "post_assembly_package_to_transfer_server.stats.jsonl")
    retries: 2
    container:
        config["containers"]["curl"]
    resources:
        runtime=lambda wildcards, attempt: f"{int(4* attempt)}h",
        shell_exec="sh",
    params:
        bpatransfer_user=check_env_var("BPATRANSFER_USER"),
        bpatransfer_passwd=check_env_var("BPATRANSFER_PASSWD"),
        dp_foldername=lambda wildcards, input: open(input.dp_foldername, "rt")
        .read()
        .strip(),
    shell:
        "find {input.bpa_package} -maxdepth 1 -type f "
        "-not -name '.*' "
        "-exec "
        "curl -kv "
        '--upload-file "{{}}" '
        "--ftp-create-dirs "
        "'sftp://{params.bpatransfer_user}:{params.bpatransfer_passwd}@bpatransfer.bioplatforms.com/incoming/{params.dp_foldername}/' "
        " \; "
        "&> {log}"


rule copy_files_for_dataportal_package:
    input:
        dp_filelist=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "filelist.json"
        ),
        dp_metadata=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "metadata.xlsx"
        ),
    output:
        package_dir=directory(
            str_path(manifest.get_dir("results"), "bpa_draft_assembly", "bpa_package")
        ),
    log:
        str_path(log_dir_base, "copy_files_for_dataportal_package.log"),
    benchmark:
        str_path(log_dir_base, "copy_files_for_dataportal_package.stats.jsonl")
    container:
        config["containers"]["atol_genome_launcher"]
    resources:
        runtime=lambda wildcards, attempt: f"{int(1* attempt)}h",
    script:
        "../scripts/copy_files_for_dataportal_package.py"


rule generate_dataportal_metadata:
    input:
        manifest=config["manifest"],
        stats=str_path(manifest.get_dir("assembly_stats"), "stats.with_depth.tsv"),
        busco_primary=str_path(genomeassembly_output.get("PRIMARY_BUSCO_JSON")),
        busco_secondary=str_path(genomeassembly_output.get("HAPLO_BUSCO_JSON")),
    output:
        dp_filelist=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "filelist.json"
        ),
        dp_metadata=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "metadata.xlsx"
        ),
        dp_transfer_line=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "transfer_line.txt"
        ),
        dp_email=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "email.txt"
        ),
        dp_foldername=str_path(
            manifest.get_dir("results"), "bpa_draft_assembly", "foldername"
        ),
    log:
        str_path(log_dir_base, "generate_dataportal_metadata.log"),
    benchmark:
        str_path(log_dir_base, "generate_dataportal_metadata.stats.jsonl")
    container:
        config["containers"]["atol_genome_launcher"]
    shell:
        "generate-dataportal-metadata "
        "--stats {input.stats} "
        "--busco_primary {input.busco_primary} "
        "--busco_secondary {input.busco_secondary} "
        "--dp_filelist {output.dp_filelist} "
        "--dp_metadata {output.dp_metadata} "
        "--dp_transfer_line {output.dp_transfer_line} "
        "--dp_email {output.dp_email} "
        "--dp_foldername {output.dp_foldername} "
        "{input.manifest} "
        "&> {log}"
