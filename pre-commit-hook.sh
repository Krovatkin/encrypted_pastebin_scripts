#!/bin/bash

# Configuration
SECRETS_DIR="secrets"
MAPPING_FILE=".secret_map.json"
GENERATOR_SCRIPT="./generate_pastebin.py"
PASSWORD_FILE=".build_password"

if [ ! -f "$PASSWORD_FILE" ]; then
    echo "Error: No password found for encryption."
    echo "Please create a file named '$PASSWORD_FILE' containing the encryption password."
    exit 1
fi

PASSWORD=$(cat "$PASSWORD_FILE")

# Python script to manage mapping and trigger generation
python3 -c "
import os
import json
import secrets
import subprocess
import sys

secrets_dir = '$SECRETS_DIR'
mapping_file = '$MAPPING_FILE'
generator_script = '$GENERATOR_SCRIPT'
password = '$PASSWORD'

if not os.path.exists(secrets_dir):
    print(f'Secrets directory {secrets_dir} not found. Skipping.')
    sys.exit(0)

# Load existing mapping
mapping = {}
if os.path.exists(mapping_file):
    try:
        with open(mapping_file, 'r') as f:
            mapping = json.load(f)
            # Inverse mapping to find reserved hexes
            # But keys are filenames, values are hex.
    except Exception as e:
        print(f'Error reading mapping file: {e}')
        # proceed with empty mapping

# List files in secrets
secret_files = [f for f in os.listdir(secrets_dir) if not f.startswith('.')]

new_mapping = mapping.copy()
updated = False

for filename in secret_files:
    # Key is relative path inside secrets/ or just basename?
    # Let's say basename for simplicity since secrets_dir is flat.
    # If nested, we'd need relpath.
    
    if filename not in new_mapping:
        # Generate new random 32-char hex string (16 bytes)
        random_hex = secrets.token_hex(16)
        output_filename = f'{random_hex}.html'
        new_mapping[filename] = output_filename
        updated = True
        print(f'New secret file detected: {filename} -> {output_filename}')
    
    output_filename = new_mapping[filename]
    input_path = os.path.join(secrets_dir, filename)
    
    # Run generator
    # Adding --privacy to hide filename in the rendered HTML header
    cmd = [
        sys.executable, generator_script, 
        '-p', password, 
        input_path, 
        '-o', output_filename,
        '--privacy'
    ]
    
    try:
        subprocess.run(cmd, check=True)
        # Stage the output file
        subprocess.run(['git', 'add', output_filename], check=True)
    except subprocess.CalledProcessError as e:
        print(f'Failed to generate for {filename}: {e}')
        sys.exit(1)

# Save mapping if updated
if updated:
    with open(mapping_file, 'w') as f:
        json.dump(new_mapping, f, indent=2)
    # Note: We are NOT adding the mapping file to git here, ensuring it stays local 
    # as per the decision (or we can add it if user wants persistence).
    # If user wants persistence across clones, we SHOULD add it. 
    # User said \"keep unencrypted content locally\". 
    # Mapping leaks filenames. Let's keep it local (not git add).
    print('Mapping updated locally.')

"
