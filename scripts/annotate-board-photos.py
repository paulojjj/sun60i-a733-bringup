#!/usr/bin/env python3
"""Board diagrams of the Radxa Cubie A7A V1.10 from the raw photos (#211).

Corrects the perspective so the PCB becomes an 85 x 56 mm rectangle at 20 px/mm, whitens the
background (only the PCB and the connectors that overhang it are kept), marks each component with a
numbered box and writes a legend next to the board.

Needs Pillow and numpy (not used by the build). Usage:
    annotate-board-photos.py <photo dir> <output dir> [en|pt]
Photo dir: docs/fontes-fotos (frente.jpg, verso.jpg). Writes front.jpg and back.jpg.

Coordinates: boxes are in the 1659 x 2212 preview of each upright photo (scaled by K to the
1932 x 2576 photo); PCB corners are in photo pixels, measured on the board edges and mounting holes.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

K = 1932 / 1659
MM = 20                       # px per mm
PCB_W, PCB_H = 56 * MM, 85 * MM
ML, MT, MR, MB = 90, 270, 150, 150   # margins around the PCB for overhanging connectors
LEGEND_W = 980
FONT = "/usr/share/fonts/noto/NotoSans-Regular.ttf"
FONT_B = "/usr/share/fonts/noto/NotoSans-Bold.ttf"

COLORS = ["#e6194b", "#f58231", "#ffe119", "#3cb44b", "#42d4f4", "#4363d8", "#911eb4", "#f032e6",
          "#9a6324", "#000075", "#469990", "#808000", "#800000", "#bfef45", "#fabed4", "#dcbeff",
          "#aaffc3", "#ffd8b1", "#a9a9a9", "#00a0a0", "#ff6f00", "#6d4c41", "#2e7d32", "#c2185b",
          "#5e35b1"]

SIDES = {
    "front": dict(
        photo="frente.jpg",
        corners=[(251, 370), (1431, 358), (1451, 2143), (265, 2165)],  # TL TR BR BL
        title={"en": "Radxa Cubie A7A V1.10: front", "pt": "Radxa Cubie A7A V1.10: frente"},
        keep=[(170, 130, 510, 640), (580, 80, 862, 560), (945, 85, 1248, 560), (1075, 1125, 1328, 1415),
              (1135, 1555, 1290, 1735), (1030, 780, 1305, 945), (608, 1785, 865, 1885),
              (992, 1785, 1065, 1855), (210, 790, 338, 1725)],
        items=[
            ((700, 1025, 975, 1300), "Allwinner A733 SoC: 6x Cortex-A55 + 2x Cortex-A76, GPU, Ethernet MACs, USB, PCIe, HDMI",
             "SoC Allwinner A733: 6x A55 + 2x A76, GPU, rede, USB, PCIe, HDMI"),
            ((688, 655, 962, 885), "LPDDR5 RAM", "Memória RAM LPDDR5"),
            ((443, 692, 551, 808), "Maxio MAE0621A Gigabit Ethernet PHY", "PHY de rede Maxio MAE0621A"),
            ((170, 130, 510, 640), "RJ45 Ethernet jack", "Conector de rede RJ45"),
            ((775, 1500, 925, 1650), "X-Powers AXP318W PMIC (supply rails)", "PMIC AXP318W (fontes de tensão)"),
            ((376, 1016, 468, 1138), "Winbond W25Q64JW SPI NOR flash, 8 MB", "Flash SPI Winbond W25Q64JW, 8 MB"),
            ((402, 1447, 604, 1667), "Quectel FCU760K Wi-Fi/BT module (AIC8800)", "Módulo Wi-Fi/BT Quectel FCU760K (AIC8800)"),
            ((580, 80, 862, 560), "USB-A: top USB 2.0, bottom USB 3.0", "USB-A: em cima USB 2.0, embaixo USB 3.0"),
            ((945, 85, 1248, 560), "USB-A J4: 2x USB 2.0 through the hub", "USB-A J4: 2x USB 2.0 pelo hub"),
            ((1075, 1125, 1328, 1415), "HDMI output", "Saída HDMI"),
            ((1135, 1555, 1290, 1735), "USB-C: 5 V power input", "USB-C: entrada de 5 V"),
            ((210, 790, 338, 1725), "40-pin GPIO header", "Header GPIO de 40 pinos"),
            ((333, 688, 432, 782), "PoE header", "Header PoE"),
            ((1140, 1030, 1228, 1092), "Fan connector", "Conector do ventilador"),
            ((975, 555, 1128, 652), "RTC battery connector", "Conector da bateria do RTC"),
            ((1030, 780, 1305, 945), "Audio jack", "Saída de áudio"),
            ((348, 1755, 598, 1845), "DSI display connector", "Conector de tela DSI"),
            ((608, 1785, 865, 1885), "PCIe FPC connector (NVMe adapter)", "Conector PCIe (adaptador NVMe)"),
            ((992, 1785, 1065, 1855), "POWER button", "Botão POWER"),
            ((1178, 565, 1240, 645), "UBOOT button", "Botão UBOOT"),
            ((592, 1128, 648, 1188), "26 MHz crystal: main SoC clock (hosc)", "Cristal 26 MHz: clock principal do SoC"),
            ((546, 1158, 588, 1228), "32.768 kHz crystal: SoC low-speed clock", "Cristal 32,768 kHz: relógio do SoC"),
            ((553, 650, 614, 697), "25 MHz crystal: PHY clock", "Cristal 25 MHz do PHY"),
            ((676, 1422, 768, 1668), "DC-DC inductors (PMIC rails)", "Indutores das fontes DC-DC"),
            ((572, 1660, 630, 1720), "U.FL antenna connector", "Conector da antena (U.FL)"),
        ]),
    "back": dict(
        photo="verso.jpg",
        corners=[(235, 115), (1841, 115), (1746, 2534), (191, 2468)],
        title={"en": "Radxa Cubie A7A V1.10: back", "pt": "Radxa Cubie A7A V1.10: verso"},
        keep=[(290, 40, 600, 100), (695, 40, 1030, 100), (1125, 40, 1515, 100), (130, 780, 200, 900),
              (120, 1200, 180, 1530), (145, 1655, 180, 1890), (690, 2100, 980, 2212)],
        items=[
            ((235, 980, 375, 1140), "X-Powers AC101 audio codec", "Codec de áudio X-Powers AC101"),
            ((365, 580, 470, 695), "Terminus FE1.1s USB 2.0 hub (J4 and Wi-Fi)", "Hub USB 2.0 Terminus FE1.1s (J4 e Wi-Fi)"),
            ((400, 490, 495, 565), "12 MHz crystal: hub clock", "Cristal 12 MHz do hub"),
            ((1010, 960, 1360, 1415), "eMMC / UFS module connectors (empty)", "Conectores de módulo eMMC / UFS (vazios)"),
            ((1435, 1175, 1535, 1365), "HYM8563 RTC + 32.768 kHz crystal", "RTC HYM8563 + cristal 32,768 kHz"),
            ((690, 1850, 985, 2190), "microSD slot (boot card)", "Slot microSD (cartão de boot)"),
            ((1060, 2035, 1335, 2125), "CSI camera connector", "Conector de câmera CSI"),
            ((200, 1245, 420, 1560), "HDMI common-mode filters + ESD protection", "HDMI: filtros + proteção ESD"),
            ((1125, 1700, 1375, 1880), "DSI backlight supply, SY7203 (likely)", "Fonte da luz de fundo DSI, SY7203 (provável)"),
            ((1095, 140, 1535, 545), "RJ45 through-hole pins", "Pinos do RJ45"),
            ((735, 280, 985, 410), "USB 2.0 + 3.0 stack pins", "Pinos da pilha USB 2.0 + 3.0"),
            ((215, 230, 515, 445), "USB J4 pins", "Pinos da USB J4"),
            ((120, 770, 200, 900), "Audio jack (body)", "Saída de áudio (corpo)"),
            ((120, 1200, 180, 1530), "HDMI connector (body)", "Conector HDMI (corpo)"),
            ((140, 1655, 180, 1890), "USB-C connector (body)", "Conector USB-C (corpo)"),
        ]),
}


def ink(col):
    """Black or white number, whichever reads better on the badge colour."""
    r, g, b = (int(col[i:i + 2], 16) for i in (1, 3, 5))
    return "black" if 0.299 * r + 0.587 * g + 0.114 * b > 150 else "white"


def homography(src, dst):
    """3x3 H with dst ~ H @ src (4 point pairs)."""
    a = []
    for (x, y), (u, v) in zip(src, dst):
        a.append([x, y, 1, 0, 0, 0, -u * x, -u * y, -u])
        a.append([0, 0, 0, x, y, 1, -v * x, -v * y, -v])
    _, _, vt = np.linalg.svd(np.array(a, float))
    h = vt[-1].reshape(3, 3)
    return h / h[2, 2]


def apply(h, pts):
    p = np.c_[np.array(pts, float), np.ones(len(pts))] @ h.T
    return p[:, :2] / p[:, 2:]


def box_px(box):
    x1, y1, x2, y2 = (v * K for v in box)
    return [(x1, y1), (x2, y1), (x2, y2), (x1, y2)]


def render(side, cfg, src_dir, lang):
    photo = ImageOps.exif_transpose(Image.open(f"{src_dir}/{cfg['photo']}")).convert("RGB")
    bw, bh = ML + PCB_W + MR, MT + PCB_H + MB
    dst = [(ML, MT), (ML + PCB_W, MT), (ML + PCB_W, MT + PCB_H), (ML, MT + PCB_H)]
    h = homography(cfg["corners"], dst)
    hinv = np.linalg.inv(h)
    hinv = hinv / hinv[2, 2]
    board = photo.transform((bw, bh), Image.PERSPECTIVE, tuple(hinv.flatten()[:8]), Image.BICUBIC)

    # Keep the PCB (rounded corners, 3 mm) and the overhanging connectors; whiten the rest.
    mask = Image.new("L", (bw, bh), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([ML, MT, ML + PCB_W, MT + PCB_H], radius=3 * MM, fill=255)
    for box in cfg["keep"]:
        md.polygon([tuple(p) for p in apply(h, box_px(box))], fill=255)
    canvas = Image.new("RGB", (bw + LEGEND_W, bh), "white")
    canvas.paste(board, (0, 0), mask)

    d = ImageDraw.Draw(canvas)
    f_num = ImageFont.truetype(FONT_B, 26)
    f_leg = ImageFont.truetype(FONT, 27)
    f_title = ImageFont.truetype(FONT_B, 38)
    f_note = ImageFont.truetype(FONT, 24)
    r = 19
    for i, (box, en, pt) in enumerate(cfg["items"], 1):
        col = COLORS[(i - 1) % len(COLORS)]
        q = apply(h, box_px(box))
        x1, y1 = q.min(axis=0)
        x2, y2 = q.max(axis=0)
        d.rounded_rectangle([x1, y1, x2, y2], radius=6, outline="black", width=7)
        d.rounded_rectangle([x1, y1, x2, y2], radius=6, outline=col, width=4)
        cx, cy = x1 + 4, y1 + 4
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col, outline="black", width=3)
        d.text((cx, cy), str(i), font=f_num, fill=ink(col), anchor="mm")

    # Legend
    lx, ly = bw + 30, 60
    d.text((lx, ly), cfg["title"][lang], font=f_title, fill="black")
    ly += 70
    note = {"en": "PCB 85 x 56 mm, perspective corrected; see docs/board-components.md",
            "pt": "PCB 85 x 56 mm, perspectiva corrigida; ver docs/board-components.md"}[lang]
    d.text((lx, ly), note, font=f_note, fill="#444")
    ly += 60
    for i, (box, en, pt) in enumerate(cfg["items"], 1):
        col = COLORS[(i - 1) % len(COLORS)]
        d.ellipse([lx, ly, lx + 2 * r, ly + 2 * r], fill=col, outline="black", width=3)
        d.text((lx + r, ly + r), str(i), font=f_num, fill=ink(col), anchor="mm")
        text = en if lang == "en" else pt
        words, lines, cur = text.split(), [], ""
        for w in words:  # wrap to the legend width
            t = (cur + " " + w).strip()
            if d.textlength(t, font=f_leg) > LEGEND_W - 110:
                lines.append(cur)
                cur = w
            else:
                cur = t
        lines.append(cur)
        for j, line in enumerate(lines):
            d.text((lx + 2 * r + 16, ly + 2 + j * 36), line, font=f_leg, fill="black")
        ly += max(54, 36 * len(lines) + 16)
    return canvas


def main():
    src, out = sys.argv[1], sys.argv[2]
    lang = sys.argv[3] if len(sys.argv) > 3 else "en"
    for side, cfg in SIDES.items():
        render(side, cfg, src, lang).save(f"{out}/{side}.jpg", quality=88, optimize=True)


if __name__ == "__main__":
    main()
