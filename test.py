import ctypes
import functools
import math
from pathlib import Path
from PIL import Image
import argparse
import subprocess

lib = None

def get_lib(path: Path = "./MBPixelCalc.so"):
    global lib
    if path.suffix == ".s":
        path = compileS(path)
    lib = ctypes.CDLL(str(path))
    lib.MBPixelCalc.argtypes = (ctypes.c_double, ctypes.c_double)
    lib.MBPixelCalc.restype = ctypes.c_int

def compileS(path: Path) -> Path:
    output_file = path.parent / (path.name + ".so")
    subprocess.run(['gcc', '-shared', '-g', '-fPIC', str(path), '-o', str(output_file)])
    return output_file
def mandelbrot2(x, y, max_iterations):
    if lib is None:
        raise ValueError("Can't run mandelbrot, no so file detected")
    return lib.MBPixelCalc(x,y)

def mandelbrot(x, y, max_iterations=1000):
    c = complex(x,y)
    z = 0
    for i in range(max_iterations):
        if abs(z) > 2:
            return i
        z = z * z + c
    return max_iterations


def hsv_to_rgb(h, s, v):
    """
    Manual HSV → RGB conversion. h ∈ [0,1], s ∈ [0,1], v ∈ [0,1].
    """
    h = h % 1.0
    i = int(h * 6)
    f = (h * 6) - i
    p = v * (1 - s)
    q = v * (1 - f * s)
    t = v * (1 - (1 - f) * s)

    i = i % 6
    if i == 0: r, g, b = v, t, p
    elif i == 1: r, g, b = q, v, p
    elif i == 2: r, g, b = p, v, t
    elif i == 3: r, g, b = p, q, v
    elif i == 4: r, g, b = t, p, v
    elif i == 5: r, g, b = v, p, q

    return int(r * 255), int(g * 255), int(b * 255)


def color_map(smooth_value, max_iter):
    """
    Maps a smooth iteration count to RGB.
    """
    if smooth_value >= max_iter:
        return (0, 0, 0)

    # Normalized smooth value
    v = smooth_value / max_iter

    # Color scheme (you can replace)
    hue = (0.95 + 20 * v) % 1.0  # cycling hue based on smooth count
    sat = 1.0
    val = 1.0 if v < 1 else 0

    return hsv_to_rgb(hue, sat, val)


def render(width=800, height=600,
    center_x=-0.75, center_y=0.0, zoom=1.0,
    max_iter=1000, outfile="mandelbrot_C.png", mandelbrot_calculator = mandelbrot2):
    img = Image.new("RGB", (width, height))
    pix = img.load()

    # width height → complex plane scaling
    scale = 4.0 / (zoom * min(width, height))

    for y in range(height):
        cy = center_y + (y - height / 2) * scale
        for x in range(width):
            cx = center_x + (x - width / 2) * scale

            smooth = mandelbrot_calculator(cx, cy, max_iter)
            pix[x, y] = color_map(smooth, max_iter)

    img.save(outfile)

def path_arg(string, suffix=".so", must_exist: bool = True):
    path = Path(string).resolve()
    if (not must_exist or path.exists()) and path.suffix in suffix:  # in returns true if string ==
        return Path(string)
    else:
        name = 'directory' if suffix == '' else 'file'
        raise argparse.ArgumentTypeError(f'Invalid {name} given, it must be an existing {suffix} {name}')

def get_parser():
    argparser = argparse.ArgumentParser()
    argparser.add_argument('-o', '--output', type=functools.partial(path_arg, suffix=['.png', '.jpeg'], must_exist=False), default=Path("./mandelbrot.png"),
                           help="The file path to output. If relative, is relative to mandelbrotpath")
    argparser.add_argument("-m", "--mandelbrotpath", type=functools.partial(path_arg, suffix=['.s', '.so']), required=True,
                           help="The path to the mbPixelCalc file, either .s or .so")
    return argparser

if __name__ == "__main__":
    parser = get_parser()
    args = parser.parse_args()
    if not args.output.is_absolute():
        args.output = args.mandelbrotpath.parent / args.output
    get_lib(args.mandelbrotpath)
    render(outfile=args.output, mandelbrot_calculator = mandelbrot2)
    print('done')
