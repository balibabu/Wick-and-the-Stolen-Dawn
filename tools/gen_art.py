import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from art.tiles import tileset
from art.backgrounds import generate_backgrounds
from art.ui_art import make_icon, panel_button, title_bg, world_map
from art.common import ASSETS, ROOT, save_png


def main():
    os.makedirs(os.path.join(ASSETS, "tiles"), exist_ok=True)
    os.makedirs(os.path.join(ASSETS, "backgrounds"), exist_ok=True)
    os.makedirs(os.path.join(ASSETS, "ui_sprites"), exist_ok=True)
    save_png(title_bg(), os.path.join(ASSETS, "ui_sprites", "title_bg.png"))
    save_png(world_map(), os.path.join(ASSETS, "ui_sprites", "world_map.png"))
    save_png(panel_button(False), os.path.join(ASSETS, "ui_sprites", "panel_button.png"))
    save_png(panel_button(True), os.path.join(ASSETS, "ui_sprites", "panel_button_pressed.png"))
    save_png(make_icon(), os.path.join(ROOT, "icon.png"))
    for world in range(1, 6):
        save_png(tileset(world), os.path.join(ASSETS, "tiles", "w%d.png" % world))
    generate_backgrounds()



if __name__ == "__main__":
    main()
