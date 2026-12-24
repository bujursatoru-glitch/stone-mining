"""Tulis pengaturan impor tekstur: kompresi VRAM (ETC2/ASTC + S3TC), mipmap, peta normal. Jalankan sebelum impor Godot."""
import glob, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
T = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=%d
compress/high_quality=false
compress/lossy_quality=0.8
compress/hdr_compression=1
compress/normal_map=%d
compress/channel_pack=0
mipmaps/generate=%s
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=%s
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
'''
n = 0
for f in glob.glob(ROOT + '/assets/**/*.png', recursive=True):
    r = os.path.relpath(f, ROOT); nm = r.endswith('_n.png'); ui = r.startswith('assets/ui'); raw = os.path.basename(r) in ('splat.png', 'clouds.png')
    if os.path.exists(f + '.import') and '--force' not in sys.argv: 
        if 'detect_3d/compress_to=0' in open(f + '.import').read(): continue
    open(f + '.import', 'w').write(T % (r, 0 if ui or raw else 2, 1 if nm else 2, 'false' if ui else 'true', 'false' if raw else 'true')); n += 1
print(n, 'berkas .import ditulis')
