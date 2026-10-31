#!/usr/bin/env python3
"""Fetch the game's sound effects and music from CC0 sources, trim and normalise them.

Run from the repo root:  python3 game/tools/fetch_audio.py
Needs ffmpeg and network access. Writes game/assets/audio/<name>.ogg and
game/assets/audio/SOURCES.md (copied into CREDITS.md). Every source below is CC0 1.0
(public domain on Wikimedia for frying.ogg), so attribution is a courtesy, not a requirement.
"""
import os
import subprocess
import sys
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
CACHE = os.path.join(os.environ.get("TMPDIR", "/tmp"), "ganh_audio_cache")
UA = "GanhGameAssetFetch/1.0 (student project)"

OGA = "https://opengameart.org/sites/default/files/"
MIRROR = "https://cc0-sounds.netlify.app/sounds/"  # mirror of Kenney and OpenGameArt CC0 packs
WIKI = "https://upload.wikimedia.org/wikipedia/commons/"
KI = MIRROR + "kenney_interfacesounds/Audio/"
KM = MIRROR + "kenney_impactsounds/Audio/"
KR = MIRROR + "kenney_rpgaudio/Audio/"
KJ = MIRROR + "kenney_musicjingles/Audio/Pizzicato jingles/"
KS = MIRROR + "kenney_musicjingles/Audio/Steel jingles/"

KENNEY_IF = ("Kenney", "Interface Sounds", "https://kenney.nl/assets/interface-sounds")
KENNEY_IM = ("Kenney", "Impact Sounds", "https://kenney.nl/assets/impact-sounds")
KENNEY_RPG = ("Kenney", "RPG Audio", "https://kenney.nl/assets/rpg-audio")
KENNEY_JG = ("Kenney", "Music Jingles", "https://kenney.nl/assets/music-jingles")

# name: (url, (author, title, page), start s, duration s or None, target loudness dB (mean), kind)
# kind "sfx" is trimmed of leading silence; "music" / "loop" keep the full take.
SOUNDS = {
    "ui_click": (KI + "click_002.ogg", KENNEY_IF, 0, None, -20, "sfx"),
    "pickup": (KI + "select_003.ogg", KENNEY_IF, 0, None, -20, "sfx"),
    "deliver": (OGA + "snd_purchase_0.wav", ("spring-spring", "Purchasing Sound Effect", "https://opengameart.org/content/purchasing-sound-effect"), 0, 1.4, -18, "sfx"),
    "spill": (KM + "impactPlate_heavy_000.ogg", KENNEY_IM, 0, None, -16, "sfx"),
    "honk": (WIKI + "8/8c/Car_Horn.wav", ("Jan Ruttner (15HPanska)", "Car Horn", "https://commons.wikimedia.org/wiki/File:Car_Horn.wav"), 0.35, 0.9, -18, "sfx"),
    "whistle": (WIKI + "7/7d/218318_splicesound_referee-whistle-blow-gymnasium.wav", ("SpliceSound", "Referee whistle blow", "https://commons.wikimedia.org/wiki/File:218318_splicesound_referee-whistle-blow-gymnasium.wav"), 0.08, 1.3, -20, "sfx"),
    "caught": (KI + "error_004.ogg", KENNEY_IF, 0, None, -18, "sfx"),
    "bonk": (KM + "impactPunch_medium_000.ogg", KENNEY_IM, 0, None, -16, "sfx"),
    "tick": (KI + "tick_002.ogg", KENNEY_IF, 0, None, -22, "sfx"),
    "order": (OGA + "bell_ding1.wav", ("pwl", "Bell dings/chimes", "https://opengameart.org/content/bell-dingschimes"), 0, 1.0, -22, "sfx"),
    "tray_drop": (KM + "impactGlass_medium_001.ogg", KENNEY_IM, 0, None, -16, "sfx"),
    "hide": (KR + "cloth1.ogg", KENNEY_RPG, 0, None, -22, "sfx"),
    "win": (KJ + "jingles_PIZZI07.ogg", KENNEY_JG, 0, None, -18, "sfx"),
    "lose": (KJ + "jingles_PIZZI11.ogg", KENNEY_JG, 0, None, -18, "sfx"),
    "bark": (MIRROR + "80-CC0-creature-SFX/barking_01.ogg", ("rubberduck", "80 CC0 creature SFX", "https://opengameart.org/content/80-cc0-creature-sfx"), 0, None, -16, "sfx"),
    "sizzle": (WIKI + "4/4e/Frying_fries_going_in_and_out_of_oil.ogg", ("ezwa", "Frying fries going in and out of oil (public domain)", "https://commons.wikimedia.org/wiki/File:Frying_fries_going_in_and_out_of_oil.ogg"), 1.8, 1.6, -20, "sfx"),
    "thunder": (MIRROR + "100-cc0-sfx-2/sfx100v2_thunder_01.ogg", ("rubberduck", "100 CC0 SFX #2", "https://opengameart.org/content/100-cc0-sfx-2"), 0, None, -18, "sfx"),
    "signal": (KI + "maximize_006.ogg", KENNEY_IF, 0, None, -20, "sfx"),
    "golden": (KS + "jingles_STEEL04.ogg", KENNEY_JG, 0, None, -18, "sfx"),
    "coins": (KR + "handleCoins.ogg", KENNEY_RPG, 0, None, -20, "sfx"),
    "call_bell": (WIKI + "c/cf/274316_the-very-real-horst_ghanta-leather-mallet-2015-05-16.wav", ("the_very_Real_Horst", "Ghanta, leather mallet", "https://commons.wikimedia.org/wiki/File:274316_the-very-real-horst_ghanta-leather-mallet-2015-05-16.wav"), 7.8, 1.6, -19, "sfx"),
    # ambience loop (rain days)
    "amb_rain": (OGA + "amb_rain_loop_1.ogg", ("Kresiek the Furry", "AMB Rain Loop 1", "https://opengameart.org/content/amb-rain-loop-1"), 0, None, -26, "loop"),
    # music
    "music_menu": (OGA + "good_morning_saturday.mp3", ("Haruta", "Good morning, Saturday", "https://opengameart.org/content/good-morning-saturday"), 0, None, -20, "music"),
    "music_day": (OGA + "SchoolDaySun.ogg", ("Kiluaboy", "School day (Sun)", "https://opengameart.org/content/school-day-rain-sun-loop"), 0, None, -20, "music"),
    "music_rain": (OGA + "SchoolDayRain.ogg", ("Kiluaboy", "School day (Rain)", "https://opengameart.org/content/school-day-rain-sun-loop"), 0, None, -20, "music"),
    "music_night": (OGA + "asianoriental1_0.ogg", ("Tozan", "Asianoriental1", "https://opengameart.org/content/asianoriental1"), 0, None, -20, "music"),
}


def fetch(url: str) -> str:
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, urllib.parse.quote(url, safe="")[-120:])
    if not os.path.exists(path):
        req = urllib.request.Request(urllib.parse.quote(url, safe=":/%"), headers={"User-Agent": UA})
        with urllib.request.urlopen(req, timeout=120) as r, open(path, "wb") as f:
            f.write(r.read())
    return path


def mean_db(path: str) -> float:
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "volumedetect", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    for line in out.splitlines():
        if "mean_volume" in line:
            return float(line.split(":")[1].split()[0])
    return -20.0


def convert(name: str, spec: tuple) -> None:
    url, _credit, start, dur, target, kind = spec
    src = fetch(url)
    filters = []
    if kind == "sfx":
        filters.append("silenceremove=start_periods=1:start_threshold=-50dB")
        filters.append("afade=t=out:st=%.3f:d=0.06" % max(0.0, (dur or 30) - 0.06) if dur else "anull")
    tmp = os.path.join(CACHE, name + "_trim.wav")
    cmd = ["ffmpeg", "-v", "error", "-y", "-ss", str(start), "-i", src]
    if dur:
        cmd += ["-t", str(dur)]
    cmd += ["-af", ",".join(filters) if filters else "anull", "-ac", "2" if kind != "sfx" else "1", "-ar", "44100", tmp]
    subprocess.run(cmd, check=True)
    gain = target - mean_db(tmp)
    out = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-af", "volume=%.2fdB,alimiter=limit=0.95" % gain,
                    "-c:a", "libvorbis", "-q:a", "5" if kind == "music" else "4", out], check=True)
    print("%-12s %+5.1f dB  <- %s" % (name, gain, url.rsplit("/", 1)[-1]))


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    only = set(sys.argv[1:])
    for name, spec in SOUNDS.items():
        if not only or name in only:
            convert(name, spec)
    rows = ["| Tệp | Nguồn | Tác giả | Giấy phép |", "|---|---|---|---|"]
    for name, spec in SOUNDS.items():
        author, title, page = spec[1]
        lic = "Public domain" if "public domain" in title else "CC0 1.0"
        rows.append("| `%s.ogg` | [%s](%s) | %s | %s |" % (name, title.replace(" (public domain)", ""), page, author, lic))
    with open(os.path.join(OUT, "SOURCES.md"), "w") as f:
        f.write("# Nguồn âm thanh\n\nSinh bởi `game/tools/fetch_audio.py`. Đã cắt và chuẩn hoá âm lượng bằng ffmpeg.\n\n")
        f.write("\n".join(rows) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
