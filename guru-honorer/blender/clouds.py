"""Derau awan 512 px yang benar-benar bisa diubin (sintesis Fourier)."""
import os
import numpy as np
from PIL import Image
N = 512; r = np.random.default_rng(4); f = np.fft.fftfreq(N) * N; k = np.hypot(*np.meshgrid(f, f)); k[0, 0] = 1
s = np.fft.fft2(r.normal(size=(N, N))) * k ** -1.75 * (k >= 3) * (k < 170); a = np.fft.ifft2(s).real; a = (a - a.mean()) / a.std()
Image.fromarray((np.clip(.5 + a * .19, 0, 1) * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/env/clouds.png'))
