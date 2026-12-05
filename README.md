# Image Detail Through Sound

EE 102A Final Project · Ethan Lai and Brian Chen

We send a grayscale image as audio tones from one computer's speaker to another computer's microphone in under 30 seconds, then rebuild the image. The best setting we found is **1512 Fourier coefficients with 6 bits for each real and imaginary part**. See [report.md](report.md) for the full write-up.

![Original, simulated, and received images](results/final_results.png)

## How to run

Put this folder on both computers and open it in MATLAB.

1. **Receiving computer:** run `receiver`. It records for 45 seconds, then decodes and shows the image. (On a Mac, MATLAB needs microphone access in System Settings → Privacy & Security → Microphone.)
2. **Transmitting computer:** run `transmitter`, pick an image from `input_images/`, and press Enter. It plays for about 29 seconds.

To try everything on one computer without a speaker or mic, run `main`, which sends the audio through a simulated room. To decode a saved recording instead of recording live, set `useMic = false` in `receiver.m`.

## Files

| File | What it does |
|---|---|
| `deconstructor.m` | Converts to grayscale, low-pass filters, and downsamples by 4 (Brian) |
| `encoder.m` | 2D FFT, keeps the low-frequency coefficients, quantizes them, and turns them into tones (Ethan) |
| `decoder.m` | Finds the transmission, detects the tones, and rebuilds the coefficients and the downsampled image (Ethan) |
| `constructor.m` | Upsamples with 2nd-order interpolation and sharpens (Brian) |
| `transmitter.m` / `receiver.m` | The two sides of a real transmission |
| `main.m` | The whole pipeline on one computer through a simulated room |
| `experiment.m` | Tries different bits per coefficient in the 30-second budget and saves plots to `results/` |
| `audioSettings.m` | Tone settings both computers have to agree on |
| `coefficientIndices.m` | Which Fourier coefficients get sent |
| `hammingEncode.m` / `hammingDecode.m` | Hamming (7,4) error correction |
| `toBits.m` / `fromBits.m` | Convert numbers to bits and back |

## How it works

- **Compression:** we keep a block of low-frequency 2D FFT coefficients. Since the image is real, the spectrum is conjugate-symmetric, so we only send half of them. Each real and imaginary part is quantized with μ-law so the small high-frequency values don't round to zero.
- **Packet:** a header (image size, downsampling factor, K, bits, scale, and DC value) is sent 3 times, then the coefficients. Everything goes through a Hamming (7,4) code with interleaving.
- **Audio:** after a sync chirp, every 40 ms we play 12 tones at once, one per channel. Each channel picks 1 of 16 tones between 800 Hz and 10,350 Hz, so that's 48 bits per symbol, or 1200 bits per second.
- **Decoding:** the decoder finds the chirp by cross-correlation and detects the tones with the DFT. It subtracts half of each tone's strength from the previous symbol to cancel room echo, and zeros out any coefficient more than 10 times bigger than the others at the same frequency, since that is almost always a bit error.

## Results

Simulated room, tower image, 5 trials each:

| Bits | K | Coefficients | Time (s) | PSNR, downsampled (dB) | PSNR, final (dB) |
|---|---|---|---|---|---|
| 3 | 39 | 2964 | 28.7 | 19.2 | 18.2 |
| 4 | 34 | 2244 | 28.9 | 26.5 | 23.8 |
| 5 | 31 | 1860 | 29.9 | 29.1 | 25.2 |
| **6** | **28** | **1512** | **29.2** | **29.6** | **25.4** |
| 8 | 24 | 1104 | 28.5 | 28.8 | 25.1 |
| 10 | 22 | 924 | 29.7 | 28.3 | 24.8 |

Between two laptops at the 6-bit setting, 0.7% of bits came through wrong before error correction, and the image came out at 28.9 dB. The recordings are in `audio_files/` and the received images in `output_images/`.
