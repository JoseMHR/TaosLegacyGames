import zlib
import struct

def make_png(width, height, red, green, blue, alpha):
    # PNG Signature
    png = b'\x89PNG\r\n\x1a\n'

    # IHDR Chunk
    # Width, Height, BitDepth(8), ColorType(6=RGBA), Compress(0), Filter(0), Interlace(0)
    ihdr_data = struct.pack('!I I B B B B B', width, height, 8, 6, 0, 0, 0)
    ihdr_crc = zlib.crc32(b'IHDR' + ihdr_data) & 0xffffffff
    png += struct.pack('!I', len(ihdr_data)) + b'IHDR' + ihdr_data + struct.pack('!I', ihdr_crc)

    # IDAT Chunk
    # Each scanline: FilterByte(0) + (R,G,B,A) * Width
    # We want 64x64, Alpha 128 (approx 50%)
    raw_data = b''
    pixel = struct.pack('BBBB', red, green, blue, alpha)
    scanline = b'\x00' + pixel * width
    raw_data = scanline * height
    
    compressed_data = zlib.compress(raw_data)
    idat_crc = zlib.crc32(b'IDAT' + compressed_data) & 0xffffffff
    png += struct.pack('!I', len(compressed_data)) + b'IDAT' + compressed_data + struct.pack('!I', idat_crc)

    # IEND Chunk
    iend_crc = zlib.crc32(b'IEND') & 0xffffffff
    png += struct.pack('!I', 0) + b'IEND' + struct.pack('!I', iend_crc)

    return png

# Create 64x64, Black (0,0,0) with 50% Alpha (128)
data = make_png(64, 64, 0, 0, 0, 128)

with open('/Users/josemanuel.heredia/Documents/Godot/JuegoGestion/assets/tiles/fog_explored.png', 'wb') as f:
    f.write(data)

print("Created fog_explored.png")
