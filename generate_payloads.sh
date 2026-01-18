#!/bin/bash

# Create dummy source files
echo '#include <iostream>
int main() {
    std::cout << "Hello from C++ Encrypted Payload!" << std::endl;
    return 0;
}' > test.cpp

echo 'def greet():
    print("Hello from Python Encrypted Payload!")

if __name__ == "__main__":
    greet()' > test.py

# Encrypt them
# Using the command format provided by the user:
# echo "content" | openssl enc -aes-256-cbc -pbkdf2 -iter 100000 -salt -a -k "mySecretPassword"

CPP_PAYLOAD=$(cat test.cpp | openssl enc -aes-256-cbc -pbkdf2 -iter 100000 -salt -a -k "mySecretPassword")
PY_PAYLOAD=$(cat test.py | openssl enc -aes-256-cbc -pbkdf2 -iter 100000 -salt -a -k "mySecretPassword")

# Output the payloads for easy copying or piping
echo "--- C++ Payload ---"
echo "$CPP_PAYLOAD"
echo "-------------------"
echo ""
echo "--- Python Payload ---"
echo "$PY_PAYLOAD"
echo "----------------------"

# Clean up
rm test.cpp test.py
