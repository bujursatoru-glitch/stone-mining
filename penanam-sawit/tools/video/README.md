# Video perkenalan

Semua gambar direkam langsung dari game (`game/tests/film.gd`), semua musik dibuat dengan synth game (`tools/audio/synth.py`).

```bash
python3 tools/video/naskah.py                                  # melihat waktu setiap kalimat dan adegan
tools/video/semua.sh <folder>                                  # merekam semua adegan
python3 tools/video/gabung.py <folder> hasil.mp4 narasi.mp3    # menyusun video dengan narator
```

Tanpa `narasi.mp3`, video tetap jadi, hanya tanpa suara narator. Kalau rekamannya diganti, sesuaikan detik masuk dan keluar setiap kalimat di `KALIMAT` (`naskah.py`); subtitle, urutan gambar, dan pergantian musik ikut menyesuaikan. Musik mengecil sendiri selagi narator berbicara. Rekaman suaranya tidak disimpan di repo.

Kebutuhan: Godot 4.8, xvfb, ffmpeg, Python dengan numpy, Pillow, fonttools, dan brotli.
