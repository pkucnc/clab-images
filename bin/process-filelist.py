#!/usr/bin/env python3
"""
Process YAML filelist and generate bash script for image building.
This script reads a YAML configuration file and generates bash commands
for file copying, permissions, and ownership operations.
"""

import sys
import os
import yaml
import argparse
import glob
from pathlib import Path


def escape_bash_string(s):
    """Escape string for safe use in bash commands."""
    return s.replace("'", "'\"'\"'")


def generate_file_operations(files_config, mount_point, source_root):
    """Generate bash commands for file operations."""
    commands = []
    commands.append("# File operations generated from YAML filelist")
    commands.append("")
    
    for file_entry in files_config:
        src = file_entry.get('src', '')
        dest = file_entry.get('dest', '')
        mode = file_entry.get('mode', '')
        owner = file_entry.get('owner', '')
        create_dirs = file_entry.get('create_dirs', False)
        recursive = file_entry.get('recursive', False)
        preserve = file_entry.get('preserve', False)
        
        if not src or not dest:
            print(f"Warning: Skipping entry with missing src or dest: {file_entry}")
            continue
            
        # Handle source path
        src_path = os.path.join(source_root, src)
        dest_path = os.path.join(mount_point, dest.lstrip('/'))
        
        # Always create destination directories for file operations
        if dest.endswith('/'):
            dest_dir = dest_path
        else:
            dest_dir = os.path.dirname(dest_path)
        commands.append(f"mkdir -p '{escape_bash_string(dest_dir)}'")
        
        # Handle glob patterns
        if '*' in src or '?' in src:
            commands.append(f"# Copy files matching pattern: {src}")
            # Use bash glob expansion - don't quote the glob pattern
            commands.append(f"for file in {src_path}; do")
            commands.append(f"    if [ -e \"$file\" ]; then")
            commands.append(f"        cp \"$file\" '{escape_bash_string(dest_path)}'")
            if mode:
                commands.append(f"        chmod {mode} '{escape_bash_string(dest_path)}'$(basename \"$file\")")
            if owner:
                commands.append(f"        chown {owner} '{escape_bash_string(dest_path)}'$(basename \"$file\")")
            commands.append(f"    fi")
            commands.append("done")
        else:
            # Regular file/directory copy
            if recursive and os.path.isdir(src_path.rstrip('/')):
                if preserve:
                    commands.append(f"cp -a '{escape_bash_string(src_path)}' '{escape_bash_string(dest_path)}'")
                else:
                    commands.append(f"cp -r '{escape_bash_string(src_path)}' '{escape_bash_string(dest_path)}'")
            else:
                if preserve:
                    commands.append(f"cp -p '{escape_bash_string(src_path)}' '{escape_bash_string(dest_path)}'")
                else:
                    commands.append(f"cp '{escape_bash_string(src_path)}' '{escape_bash_string(dest_path)}'")
            
            # Set permissions if specified
            if mode:
                target_path = dest_path
                if dest.endswith('/'):
                    target_path = os.path.join(dest_path, os.path.basename(src))
                commands.append(f"chmod {mode} '{escape_bash_string(target_path)}'")
            
            # Set ownership if specified
            if owner:
                target_path = dest_path
                if dest.endswith('/'):
                    target_path = os.path.join(dest_path, os.path.basename(src))
                commands.append(f"chown {owner} '{escape_bash_string(target_path)}'")
        
        commands.append("")  # Add blank line between operations
    
    return commands


def generate_ownership_operations(ownership_config, mount_point):
    """Generate bash commands for ownership operations."""
    commands = []
    commands.append("# Ownership operations generated from YAML filelist")
    commands.append("")
    
    for ownership_entry in ownership_config:
        path = ownership_entry.get('path', '')
        owner = ownership_entry.get('owner', '')
        recursive = ownership_entry.get('recursive', False)
        
        if not path or not owner:
            print(f"Warning: Skipping ownership entry with missing path or owner: {ownership_entry}")
            continue
        
        full_path = os.path.join(mount_point, path.lstrip('/'))
        
        if recursive:
            commands.append(f"chown -R {owner} '{escape_bash_string(full_path)}'")
        else:
            commands.append(f"chown {owner} '{escape_bash_string(full_path)}'")
        
        commands.append("")
    
    return commands


def process_filelist(yaml_file, mount_point, source_root, output_file=None):
    """Process YAML filelist and generate bash script."""
    try:
        with open(yaml_file, 'r', encoding='utf-8') as f:
            config = yaml.safe_load(f)
    except FileNotFoundError:
        print(f"Warning: Filelist not found: {yaml_file}, skipping file processing")
        return
    except yaml.YAMLError as e:
        print(f"Error parsing YAML file {yaml_file}: {e}")
        sys.exit(1)
    
    commands = []
    commands.append("#!/bin/bash")
    commands.append("# Generated bash script from YAML filelist")
    commands.append("# DO NOT EDIT MANUALLY - This file is auto-generated")
    commands.append("")
    commands.append("set -o nounset -o errexit")
    commands.append("")
    
    # Process files section
    if 'files' in config and config['files']:
        file_commands = generate_file_operations(config['files'], mount_point, source_root)
        commands.extend(file_commands)
    
    # Process ownership section
    if 'ownership' in config and config['ownership']:
        ownership_commands = generate_ownership_operations(config['ownership'], mount_point)
        commands.extend(ownership_commands)
    
    # Generate the script
    script_content = '\n'.join(commands)
    
    if output_file:
        with open(output_file, 'w', encoding='utf-8') as f:
            f.write(script_content)
        os.chmod(output_file, 0o755)  # Make executable
        print(f"Generated bash script: {output_file}")
    else:
        print(script_content)


def main():
    parser = argparse.ArgumentParser(description='Process YAML filelist and generate bash script')
    parser.add_argument('yaml_file', help='Path to YAML filelist file')
    parser.add_argument('mount_point', help='Mount point (destination root)')
    parser.add_argument('source_root', help='Source root directory (flavor directory)')
    parser.add_argument('-o', '--output', help='Output bash script file (default: stdout)')
    
    args = parser.parse_args()
    
    process_filelist(args.yaml_file, args.mount_point, args.source_root, args.output)


if __name__ == '__main__':
    main()
