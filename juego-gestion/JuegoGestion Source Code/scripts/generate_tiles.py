import random
import os
import subprocess
import struct

WIDTH = 64
HEIGHT = 64

def get_pixel_index(x, y):
    return y * WIDTH + x

# --- Image Saving ---

def save_image_png(filename, pixels):
    """
    Saves opaque image as PNG via PPM and sips.
    pixels: list of (r, g, b) tuples.
    """
    ppm_filename = filename + ".ppm"
    try:
        with open(ppm_filename, 'w') as f:
            f.write(f"P3\n{WIDTH} {HEIGHT}\n255\n")
            for r, g, b in pixels:
                f.write(f"{r} {g} {b} ")
            f.write("\n")
        
        subprocess.run(['sips', '-s', 'format', 'png', ppm_filename, '--out', filename], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.remove(ppm_filename)
        print(f"Generated {filename}")
    except Exception as e:
        print(f"Error converting {filename}: {e}")

def save_image_tga_transparent(filename, pixels_rgba):
    """
    Saves image with Alpha as TGA, then converts to PNG via sips.
    pixels_rgba: list of (r, g, b, a) tuples.
    """
    tga_filename = filename + ".tga"
    try:
        # TGA Header for 32-bit (BGRA) uncompressed
        header = struct.pack('<BBBHHBHHHHBB', 
                             0, 0, 2, 0, 0, 0, 0, 0, 
                             WIDTH, HEIGHT, 32, 8)
        
        with open(tga_filename, 'wb') as f:
            f.write(header)
            for r, g, b, a in pixels_rgba:
                f.write(struct.pack('BBBB', b, g, r, a)) # BGRA
        
        subprocess.run(['sips', '-s', 'format', 'png', tga_filename, '--out', filename], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.remove(tga_filename)
        print(f"Generated {filename} (Transparent)")
    except Exception as e:
        print(f"Error converting {filename}: {e}")

# --- Drawing Utilities ---

def fill_rect(pixels, x, y, w, h, color):
    for j in range(h):
        for i in range(w):
            if 0 <= x+i < WIDTH and 0 <= y+j < HEIGHT:
                pixels[get_pixel_index(x+i, y+j)] = color

def draw_horizontal_line(pixels, x, y, w, color):
    for i in range(w):
        if 0 <= x+i < WIDTH and 0 <= y < HEIGHT:
            pixels[get_pixel_index(x+i, y)] = color

def draw_vertical_line(pixels, x, y, h, color):
    for j in range(h):
        if 0 <= x < WIDTH and 0 <= y+j < HEIGHT:
            pixels[get_pixel_index(x, y+j)] = color

def generate_noise_background(base_color, dots_config):
    pixels = [base_color for _ in range(WIDTH * HEIGHT)]
    for count, color in dots_config:
        for _ in range(count):
            x = random.randint(0, WIDTH-1)
            y = random.randint(0, HEIGHT-1)
            pixels[get_pixel_index(x, y)] = color
    return pixels

# --- Level 1 Generators ---
# (Simplified versions included for completeness)

def gen_deep_water():
    pixels = [(0, 0, 100) for _ in range(WIDTH * HEIGHT)]
    for _ in range(10):
        sx = random.randint(5, WIDTH-20); sy = random.randint(5, HEIGHT-5); ln = random.randint(5, 15)
        for i in range(ln): 
            if sx+i<WIDTH: pixels[get_pixel_index(sx+i,sy)]=(100,150,255)
    return pixels

def gen_shallow_water():
    pixels = [(100, 200, 255) for _ in range(WIDTH*HEIGHT)]
    for _ in range(20):
        x=random.randint(2,WIDTH-3);y=random.randint(2,HEIGHT-3)
        pixels[get_pixel_index(x,y)]=(255,255,255)
            # Sparkle
        pixels[get_pixel_index(x,y)]=(255,255,255)
    return pixels
    
def gen_grass():
    pixels = [(100, 200, 100) for _ in range(WIDTH*HEIGHT)]
    for _ in range(30):
        x=random.randint(5,WIDTH-5);y=random.randint(5,HEIGHT-10);c=(50,150,50)
        pixels[get_pixel_index(x,y)]=c; pixels[get_pixel_index(x,y-1)]=c
    return pixels

def generate_wasteland():
    base = (128, 128, 128)
    dots = [ (50, (255,255,255)), (50, (100,70,30)), (50, (0,0,0)) ]
    return generate_noise_background(base, dots)

# --- Level 2 Generators (Objects) ---

def generate_mountain_drawn():
    pixels = [(100, 70, 30) for _ in range(WIDTH * HEIGHT)] # Base Ground
    pixels = [(80, 50, 20) for _ in range(WIDTH * HEIGHT)] # Darker Base
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if y > 10:
                rel_y = (y - 10) / 53.0
                half_width = rel_y * 30
                if abs(x - 32) < half_width:
                     pixels[get_pixel_index(x, y)] = (150, 100, 50) 
                     if y < 25: pixels[get_pixel_index(x, y)] = (255, 255, 255)
    return pixels

def generate_tree_drawn():
    pixels = [(34, 139, 34) for _ in range(WIDTH * HEIGHT)]
    fill_rect(pixels, 28, 45, 8, 19, (100, 70, 30))
    center_x, center_y = 32, 25; radius_x, radius_y = 20, 20
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if ((x-center_x)**2/radius_x**2)+((y-center_y)**2/radius_y**2)<=1:
                pixels[get_pixel_index(x, y)] = (50, 205, 50)
    return pixels

def generate_stone():
    # Drawn Rock
    pixels = [(100, 200, 100) for _ in range(WIDTH * HEIGHT)] # Grass Base
    
    # Rock Shape (Grey Blob)
    center_x, center_y = 32, 40
    radius = 15
    for y in range(HEIGHT):
        for x in range(WIDTH):
            dist_sq = (x - center_x)**2 + (y - center_y)**2
            if dist_sq < radius**2:
                pixels[get_pixel_index(x, y)] = (128, 128, 128) # Main Grey
                # Highlight top left
                if x < center_x and y < center_y:
                     pixels[get_pixel_index(x, y)] = (169, 169, 169)
                # Shadow bottom right
                if x > center_x + 5 and y > center_y + 5:
                     pixels[get_pixel_index(x, y)] = (105, 105, 105)
                     
    return pixels

def generate_gold():
    # Drawn Gold Ore
    pixels = [(100, 200, 100) for _ in range(WIDTH * HEIGHT)] # Grass Base
    
    # Rock Base
    center_x, center_y = 32, 40
    radius = 15
    for y in range(HEIGHT):
        for x in range(WIDTH):
            dist_sq = (x - center_x)**2 + (y - center_y)**2
            if dist_sq < radius**2:
                pixels[get_pixel_index(x, y)] = (110, 110, 110) # Darker rock for ore
                
                # Gold Veins (Random checks inside rock)
                if random.random() < 0.3: # 30% coverage inside rock
                     pixels[get_pixel_index(x, y)] = (255, 215, 0) # Gold
                     if random.random() < 0.5:
                         pixels[get_pixel_index(x, y)] = (255, 223, 0) # Lighter Gold
    return pixels

# --- Level 2 Generators (Buildings - DRAWN) ---

def generate_cultivo():
    # Brown soil base
    pixels = [(139, 69, 19) for _ in range(WIDTH * HEIGHT)]
    # Darker furrows
    dark_brown = (101, 67, 33)
    for y in range(0, HEIGHT, 8):
        draw_horizontal_line(pixels, 0, y, WIDTH, dark_brown)
        draw_horizontal_line(pixels, 0, y+1, WIDTH, dark_brown)
    return pixels

def generate_corral():
    # Dirt ground
    pixels = [(194, 178, 128) for _ in range(WIDTH * HEIGHT)]
    # Fence (Brown)
    fence_color = (139, 69, 19)
    margin = 5
    # Top/Bottom
    fill_rect(pixels, margin, margin, WIDTH-2*margin, 4, fence_color)
    fill_rect(pixels, margin, HEIGHT-margin-4, WIDTH-2*margin, 4, fence_color)
    # Left/Right
    fill_rect(pixels, margin, margin, 4, HEIGHT-2*margin, fence_color)
    fill_rect(pixels, WIDTH-margin-4, margin, 4, HEIGHT-2*margin, fence_color)
    return pixels

def generate_casa():
    # Grass Base
    pixels = [(100, 200, 100) for _ in range(WIDTH * HEIGHT)]
    
    # House Body (White/Beige)
    house_color = (245, 245, 220)
    body_w, body_h = 30, 25
    x, y = (WIDTH-body_w)//2, HEIGHT-body_h-10
    fill_rect(pixels, x, y, body_w, body_h, house_color)
    
    # Roof (Red Triangle)
    roof_color = (178, 34, 34)
    roof_h = 20
    for ry in range(roof_h):
        width_at_y = int(body_w + 10 * (ry/roof_h)) # Tapers up? No, tapers down.
        # Triangle: Top point at y - roof_h
        # Let's do trapezoid/triangle.
        # Top of roof at y - roof_h
        # Bottom of roof at y
        row_y = y - roof_h + ry
        # Width from 0 at top to body_w+4 at bottom
        half_w = int( (body_w/2 + 4) * (ry/roof_h) )
        start_x = (WIDTH//2) - half_w
        end_x = (WIDTH//2) + half_w
        if 0 <= row_y < HEIGHT:
            fill_rect(pixels, start_x, row_y, (end_x-start_x), 1, roof_color)
            
    # Door
    fill_rect(pixels, (WIDTH//2)-4, y+body_h-10, 8, 10, (100, 50, 0))
    return pixels

def generate_ayuntamiento():
    # Paved Base
    pixels = [(200, 200, 200) for _ in range(WIDTH * HEIGHT)]
    
    # Building Body (Stone Grey) - Robust/Wide
    body_color = (169, 169, 169)
    body_w, body_h = 50, 30
    x, y = (WIDTH-body_w)//2, HEIGHT-body_h-5
    fill_rect(pixels, x, y, body_w, body_h, body_color)
    
    # Pillars (White)
    pillar_color = (255, 255, 255)
    for i in range(4):
        px = x + 5 + i*12
        fill_rect(pixels, px, y, 6, body_h, pillar_color)
        
    # Roof (Blue Slate)
    roof_color = (70, 130, 180)
    fill_rect(pixels, x-2, y-10, body_w+4, 10, roof_color) # Flatish roof base
    # Dome?
    fill_rect(pixels, (WIDTH//2)-8, y-20, 16, 10, roof_color)
    
    # Door (Large)
    fill_rect(pixels, (WIDTH//2)-6, y+body_h-12, 12, 12, (50, 50, 50))
    return pixels

def generate_mina():
    # Rocky Ground
    pixels = [(128, 128, 128) for _ in range(WIDTH * HEIGHT)]
    
    # Mountain/Rock Mound Shape
    rock_color = (105, 105, 105)
    for y in range(HEIGHT):
        for x in range(WIDTH):
             if (x-32)**2 + (y-40)**2 < 30**2 and y < 55:
                 pixels[get_pixel_index(x, y)] = rock_color
    
    # Cave Entrance (Black Arch)
    cave_color = (0, 0, 0)
    cx, cy = 32, 45
    r = 10
    for y in range(cy-r, cy+r):
        for x in range(cx-r, cx+r):
             if (x-cx)**2 + (y-cy)**2 < r**2 and y >= cy-r: # Semi circle ish
                 if 0 <= x < WIDTH and 0 <= y < HEIGHT:
                     pixels[get_pixel_index(x, y)] = cave_color
    return pixels

def generate_granero():
    # Grass Base
    pixels = [(100, 200, 100) for _ in range(WIDTH * HEIGHT)]
    
    # Barn Red Body
    barn_color = (178, 34, 34)
    w, h = 36, 30
    x, y = (WIDTH-w)//2, HEIGHT-h-10
    fill_rect(pixels, x, y, w, h, barn_color)
    
    # Roof (Gambrel style approx or just triangle) - Darker
    roof_color = (139, 0, 0)
    # Triangle roof
    for ry in range(15):
        row_y = y - 15 + ry
        half_w = int( (w/2 + 2) * (ry/15.0) )
        start_x = (WIDTH//2) - half_w
        if 0 <= row_y < HEIGHT:
            fill_rect(pixels, start_x, row_y, half_w*2, 1, roof_color)
            
    # Barn Door (White X)
    door_color = (255, 255, 255)
    fill_rect(pixels, (WIDTH//2)-8, y+h-18, 16, 18, door_color)
    # X pattern?
    # Simple Cross
    fill_rect(pixels, (WIDTH//2)-8, y+h-18, 16, 18, (255,255,255))
    fill_rect(pixels, (WIDTH//2)-7, y+h-17, 14, 16, (178, 34, 34)) # Hollow out
    # Cross bars
    draw_vertical_line(pixels, WIDTH//2, y+h-18, 18, (255,255,255))
    draw_horizontal_line(pixels, (WIDTH//2)-8, y+h-9, 16, (255,255,255))
    
    return pixels

def generate_granja():
    # Similar to house but yellowish
    pixels = [(100, 200, 100) for _ in range(WIDTH * HEIGHT)]
    
    # Farmhouse Body
    house_color = (255, 255, 224) # Light Yellow
    w, h = 40, 25
    x, y = (WIDTH-w)//2, HEIGHT-h-10
    fill_rect(pixels, x, y, w, h, house_color)
    
    # Roof
    roof_color = (139, 69, 19)
    for ry in range(15):
        row_y = y - 15 + ry
        half_w = int( (w/2 + 2) * (ry/15.0) )
        start_x = (WIDTH//2) - half_w
        if 0 <= row_y < HEIGHT:
             fill_rect(pixels, start_x, row_y, half_w*2, 1, roof_color)
             
    # Silo? (Grey cylinder on side)
    silo_color = (192, 192, 192)
    fill_rect(pixels, x+w+2, y-5, 10, h+5, silo_color)
    # Silo Dome
    fill_rect(pixels, x+w+2, y-10, 10, 5, (169, 169, 169))
    
    return pixels

def generate_telar():
    # Stone/Workshop floor
    pixels = [(180, 180, 180) for _ in range(WIDTH * HEIGHT)]
    
    # Building
    w, h = 36, 28
    x, y = (WIDTH-w)//2, HEIGHT-h-10
    fill_rect(pixels, x, y, w, h, (210, 180, 140)) # Tan walls
    
    # Purple Roof (Cloth/Textile theme)
    roof_color = (128, 0, 128)
    fill_rect(pixels, x-2, y-8, w+4, 8, roof_color)
    
    # Windows showing fabric?
    fill_rect(pixels, x+5, y+5, 8, 10, (255, 255, 255))
    fill_rect(pixels, x+5, y+5, 8, 10, (240, 240, 255))
    # Thread lines
    draw_horizontal_line(pixels, x+5, y+7, 8, roof_color)
    draw_horizontal_line(pixels, x+5, y+10, 8, roof_color)
    
    return pixels

def generate_muelle():
    # Water background
    pixels = gen_deep_water()
    
    # Wooden Planks Deck
    plank_color = (139, 69, 19)
    # Main platform
    margin = 10
    fill_rect(pixels, margin, margin, WIDTH-2*margin, HEIGHT-2*margin, plank_color)
    
    # Plank lines (Darker)
    dark_brown = (101, 67, 33)
    for y in range(margin, HEIGHT-margin, 8):
        draw_horizontal_line(pixels, margin, y, WIDTH-2*margin, dark_brown)
        
    # Posts
    post_color = (70, 40, 10)
    fill_rect(pixels, margin-2, margin-2, 4, 4, post_color)
    fill_rect(pixels, WIDTH-margin-2, margin-2, 4, 4, post_color)
    fill_rect(pixels, margin-2, HEIGHT-margin-2, 4, 4, post_color)
    fill_rect(pixels, WIDTH-margin-2, HEIGHT-margin-2, 4, 4, post_color)
    
    return pixels

def generate_camino():
    # Dirt Path
    pixels = [(194, 178, 128) for _ in range(WIDTH * HEIGHT)]
    # Stones/Gravel on edges?
    for i in range(WIDTH * HEIGHT):
        x = i % WIDTH
        y = i // WIDTH
        # Noise
        if random.random() < 0.1:
            pixels[i] = (160, 150, 100)
            
    # Edges
    border_color = (139, 69, 19)
    # Just generic path look, maybe some horizontal lines to look like "road"
    return pixels

def generate_buildings_generic_text(label):
    # Fallback if needed, but we are replacing it
    # Just copying the func needed imports? 
    # Not using it, skipping.
    pass

# --- Level 3 (Transparent) ---

def generate_transparent_color(color, alpha):
    r, g, b = color
    return [(r, g, b, alpha) for _ in range(WIDTH * HEIGHT)]

# --- MAIN ---

def main():
    output_dir = "assets/tiles"
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    print("Generating Level 1...")
    save_image_png(os.path.join(output_dir, "deep_water.png"), gen_deep_water())
    save_image_png(os.path.join(output_dir, "shallow_water.png"), gen_shallow_water())
    save_image_png(os.path.join(output_dir, "grass.png"), gen_grass())
    save_image_png(os.path.join(output_dir, "wasteland.png"), generate_wasteland())

    print("Generating Level 2 (Objects)...")
    save_image_png(os.path.join(output_dir, "mountain.png"), generate_mountain_drawn())
    save_image_png(os.path.join(output_dir, "tree.png"), generate_tree_drawn())
    save_image_png(os.path.join(output_dir, "stone.png"), generate_stone())
    save_image_png(os.path.join(output_dir, "gold.png"), generate_gold())
    
    print("Generating Level 2 (Buildings - DRAWN)...")
    save_image_png(os.path.join(output_dir, "cultivo.png"), generate_cultivo())
    save_image_png(os.path.join(output_dir, "corral.png"), generate_corral())
    save_image_png(os.path.join(output_dir, "ayuntamiento.png"), generate_ayuntamiento())
    save_image_png(os.path.join(output_dir, "casa.png"), generate_casa())
    save_image_png(os.path.join(output_dir, "telar.png"), generate_telar())
    save_image_png(os.path.join(output_dir, "mina.png"), generate_mina())
    save_image_png(os.path.join(output_dir, "granero.png"), generate_granero())
    save_image_png(os.path.join(output_dir, "granja.png"), generate_granja())
    save_image_png(os.path.join(output_dir, "muelle.png"), generate_muelle())
    
    # NEW CAMINO
    save_image_png(os.path.join(output_dir, "camino.png"), generate_camino())

    print("Generating Level 3...")
    save_image_png(os.path.join(output_dir, "unexplored.png"), [(0,0,0) for _ in range(WIDTH*HEIGHT)])
    save_image_tga_transparent(os.path.join(output_dir, "fog_explored.png"), generate_transparent_color((0,0,0), 128))
    save_image_tga_transparent(os.path.join(output_dir, "pollution.png"), generate_transparent_color((0, 255, 0), 100))

    print("Done!")

if __name__ == "__main__":
    main()
