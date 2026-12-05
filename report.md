# Image Detail Through Sound

**EE 102A Final Project** · Ethan Lai & Brian Chen · December 2026

## Goal

We built a system that sends a grayscale image as sound from one computer's speaker to another computer's microphone in under 30 seconds, and tested how many Fourier coefficients and how many bits per coefficient give the best image in that time.

## System

1. **Prepare:** convert the image to grayscale, low-pass filter it with a 10 × 10 averaging filter to prevent aliasing, and downsample by 4 (1200 × 1200 to 300 × 300).
2. **Compress:** take the 2D FFT and keep a block of low-frequency coefficients. Since the image is real, the spectrum has conjugate symmetry, so we only send half the block. Each real and imaginary part is quantized to a set number of bits, using μ-law so small high-frequency values don't round to zero.
3. **Encode:** add a header (image size, K, bits, scale, DC value) and a Hamming (7,4) code to fix bit errors, then play the bits as tones. Every 40 ms, 12 tones play at once, each picking 1 of 16 frequencies between 800 Hz and 10,350 Hz, for 1200 bits per second. A chirp at the start marks where the data begins.
4. **Decode:** band-pass filter the recording, find the chirp by cross-correlation, and pick the loudest tone in each channel using the DFT. The decoder subtracts part of the previous tone to cancel room echo and zeros out coefficients that are clearly wrong. It then restores the conjugate partners and takes the inverse FFT.
5. **Rebuild:** upsample back to full size with 2nd-order interpolation and sharpen with an unsharp mask.

## Tests

**Simulation.** In 30 seconds we can send about 34,000 bits, so more bits per coefficient means fewer coefficients. For each bit depth, we kept as many coefficients as fit and measured PSNR (higher is better) over 5 trials in a simulated room with delay, echo, and noise.

| Bits | Coefficients | PSNR (dB) |
|---|---|---|
| 3 | 2964 | 19.2 |
| 4 | 2244 | 26.5 |
| 5 | 1860 | 29.1 |
| **6** | **1512** | **29.6** |
| 8 | 1104 | 28.8 |
| 10 | 924 | 28.3 |

With too few bits, each coefficient is too rough and the image is noisy. With too many, fewer coefficients fit and the image is blurry. 6 bits was the best.

**Physical test.** We then sent the image from one laptop to another at the best setting (1512 coefficients, 6 bits, 29.2 seconds). The decoder fixed the few bits that came through wrong (0.7% before error correction), and the image came out at 28.9 dB, close to the 29.6 dB of a perfect transmission.

![Original, simulated, and received images](results/final_results.png)

## Conclusion

The best way to send an image through sound in 30 seconds with our system is **1512 Fourier coefficients with 6 bits for each real and imaginary part**. It gave the highest quality in simulation, and in a real test between two computers the received image was nearly as good as a perfect transmission.
