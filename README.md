# CM-FaceID: Privacy-Preserving 1-to-N Face Identification

A complete implementation of **Common-Mask TFHE** for efficient privacy-preserving face matching.

## System Architecture

```
┌──────────────────────────────────────────────────┐
│  Python Application (Gradio Web UI)              │
│  - FaceNet feature extraction (512-d)            │
│  - Gaussian masking (σ=0.1)                      │
│  - K-Means routing (K=100, Top-3)                │
│  - Result visualization                          │
└──────────────────────────────────────────────────┘
         │  JSON stdin/stdout (subprocess)
         ▼
┌──────────────────────────────────────────────────┐
│  Rust TFHE Engine (cm-biovite-server)            │
│  - GLWE encryption/decryption                    │
│  - CM-GGSW construction (w=4 batch)              │
│  - Negacyclic FFT external product               │
│  - Score extraction & thresholding               │
└──────────────────────────────────────────────────┘
```

## Quick Start (Fresh Ubuntu/Debian Machine)

### 1. Install System Dependencies

```bash
sudo apt update && sudo apt install -y \
    curl build-essential pkg-config libssl-dev \
    python3 python3-pip python3-venv \
    git
```

### 2. Install Rust

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source $HOME/.cargo/env
```

### 3. Build the TFHE Engine

```bash
cd rust_engine
cargo build --release
cd ..
```

### 4. Set Up Python Environment

```bash
cd python_app
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

### 5. Prepare Data (Optional)

If you have the LFW dataset, run:
```bash
# Download LFW (if needed)
python3 -c "
from torchvision.datasets import LFWPeople
LFWPeople(root='./lfw_data', download=True)
"

# Extract features and train K-Means
python3 precompute_lfw.py
```

Without LFW data, the system starts with an empty database. You can register faces through the web interface.

### 6. Run

```bash
# Copy the Rust binary to the Python app directory
cp ../rust_engine/target/release/cm-biovite-server ./

# Start the application
python3 app.py
```

Visit `http://localhost:7860` in your browser.

## One-Line Install & Run

```bash
# After cloning this repo on a fresh machine:
./setup.sh
```

## Cryptographic Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| k | 3 | GLWE dimension |
| N | 512 | Polynomial degree |
| L | 2 | Gadget decomposition levels |
| B | 2^16 | Decomposition base |
| w | 4 | CM batch width |
| Scale | 200 | Feature quantization factor |
| τ | 0.7 | Matching threshold |
| Security | 128-bit | GLWE security level |

## Performance

| Operation | Time |
|-----------|------|
| GLWE encryption | ~0.8 ms |
| CM-GGSW build (4 templates) | ~0.3 ms |
| CM external product | ~0.4 ms |
| Total per-query (64 candidates) | ~5 ms |
| K-Means routing reduction | 97% |

## Project Structure

```
face-1/
├── rust_engine/
│   ├── Cargo.toml
│   └── src/
│       ├── main.rs       # JSON CLI server (stdin/stdout)
│       ├── params.rs     # Cryptographic parameters
│       ├── fft.rs        # Negacyclic FFT (concrete-fft)
│       ├── glwe.rs       # GLWE encrypt/decrypt, GGSW, CM-GGSW
│       ├── ggsw.rs       # CM external product, score extraction
│       └── lib.rs        # Module exports
├── python_app/
│   ├── app.py            # Gradio web interface
│   ├── tfhe_bridge.py    # Rust engine subprocess bridge
│   ├── facenet_encoder.py# FaceNet feature extraction
│   ├── image_masker.py   # Privacy masking (4 strategies)
│   ├── kmeans_clustering.py # K-Means routing
│   ├── config.py         # Configuration
│   ├── precompute_lfw.py # Data preparation script
│   └── requirements.txt
├── setup.sh              # One-line setup script
└── README.md
```

## Protocol Details

1. **Enrollment**: Face → FaceNet(512-d) → K-Means cluster → CM-GGSW encrypt → Store
2. **Query**: Face → Masked FaceNet → K-Means Top-3 → GLWE encrypt → Send to server
3. **Server**: CM external product (w=4 batch) on candidate templates → Return encrypted scores
4. **Client**: Decrypt scores → Apply threshold τ=0.7 → Return identity or reject

## License

Research use. Based on CM-BioVite (ESORICS 2026).
