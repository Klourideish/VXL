"""Author the lane, delivery and scenery records served by world-stream."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from world_pack import pack

WIDTH = 512
PERIOD = 64


def address(i):
    z, x = divmod(i - 1, WIDTH)
    return z % PERIOD * PERIOD + x % PERIOD


def block(index):
    z, x = divmod(index, PERIOD)
    palette = (x // 4 + z // 5 + x * z // 113) % 4
    plan = 2 * palette + (x + z + x * z // 7) % 2
    departure = (31 * x + 61 * z) % 256
    colour = (x + z * 3 + x * z) % 6
    return bytes((plan + 1, departure, colour + 1))


if __name__ == "__main__":
    pack(Path(__file__).resolve().parent, world_id="lantern-line",
         count=WIDTH ** 2, pages=[block(i) for i in range(PERIOD ** 2)], assign=address)
