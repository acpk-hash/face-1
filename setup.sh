#!/bin/bash
set -e

echo "============================================"
echo "  CM-FaceID Setup Script"
echo "  Privacy-Preserving Face Identification"
echo "============================================"
echo ""

# Check OS
if [ ! -f /etc/os-release ]; then
    echo "Warning: Cannot detect OS. This script is designed for Ubuntu/Debian."
fi

# Install system dependencies
echo "[1/5] Installing system dependencies..."
if command -v apt-get &> /dev/null; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq curl build-essential pkg-config libssl-dev python3 python3-pip python3-venv git > /dev/null 2>&1
elif command -v yum &> /dev/null; then
    sudo yum install -y curl gcc gcc-c++ make openssl-devel python3 python3-pip git > /dev/null 2>&1
elif command -v pacman &> /dev/null; then
    sudo pacman -Sy --noconfirm curl base-devel openssl python python-pip git > /dev/null 2>&1
else
    echo "Unsupported package manager. Please install: curl, gcc, make, openssl-dev, python3, pip manually."
    exit 1
fi
echo "  Done."

# Install Rust
echo "[2/5] Installing Rust toolchain..."
if ! command -v cargo &> /dev/null; then
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y > /dev/null 2>&1
    source "$HOME/.cargo/env"
else
    echo "  Rust already installed ($(rustc --version))"
fi

# Build Rust engine
echo "[3/5] Building TFHE engine (this may take 1-2 minutes)..."
cd rust_engine
cargo build --release 2>&1 | tail -1
cd ..
echo "  Done."

# Set up Python
echo "[4/5] Setting up Python environment..."
cd python_app
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip -q
pip install -r requirements.txt -q
echo "  Done."

# Copy binary
echo "[5/5] Linking components..."
cp ../rust_engine/target/release/cm-biovite-server ./
chmod +x cm-biovite-server
echo "  Done."

echo ""
echo "============================================"
echo "  Setup complete!"
echo ""
echo "  To run:"
echo "    cd python_app"
echo "    source venv/bin/activate"
echo "    python3 app.py"
echo ""
echo "  Then visit: http://localhost:7860"
echo "============================================"
