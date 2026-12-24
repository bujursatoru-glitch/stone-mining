# Video perkenalan

Semua gambar direkam langsung dari game (`game/tests/film.gd`), semua musik dibuat dengan synth game (`tools/audio/synth.py`).

```bash
tools/video/semua.sh <folder>                                  # merekam semua adegan
python3 tools/video/gabung.py <folder> hasil.mp4               # versi tanpa narator
```

Dengan narator: simpan 16 rekaman sebagai `01.mp3` sampai `16.mp3`, satu berkas per kalimat, urut seperti `KALIMAT` di `naskah.py`. Lalu:

```bash
python3 tools/video/naskah.py <folder suara>                   # melihat waktu yang baru
tools/video/semua.sh <folder> <folder suara>                   # merekam ulang sesuai panjang suara
python3 tools/video/gabung.py <folder> hasil.mp4 <folder suara>
```

Panjang adegan, subtitle, dan pergantian musik mengikuti panjang rekaman suara. Musik mengecil sendiri selagi narator berbicara.

Kebutuhan: Godot 4.8, xvfb, ffmpeg, Python dengan numpy, Pillow, fonttools, dan brotli.
