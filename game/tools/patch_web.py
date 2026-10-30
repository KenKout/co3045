#!/usr/bin/env python3
"""Patches the Godot Web export so opening index.html directly (file://) shows a friendly
Vietnamese explanation instead of the browser's "Failed to fetch", because browsers block
fetching the .wasm/.pck over file://. Called by tools/export.sh after the Web export.
"""
import re
import sys

path = sys.argv[1]
html = open(path, encoding="utf-8").read()

CHECK = """<script>
/* Opening over file:// cannot work: browsers block fetching the wasm/pck without a server. */
if (location.protocol === 'file:') {
  document.title = 'GÁNH! — cần chạy qua web server';
  document.body.innerHTML = [
    '<div style="font-family:system-ui,Segoe UI,Arial;line-height:1.5;color:#2b1d14;background:#fff4e0;min-height:100vh;margin:0;padding:32px 16px;box-sizing:border-box">',
    '<div style="max-width:680px;margin:8vh auto 0;border:3px solid #c8553d;border-radius:18px;background:#fffdf6;padding:28px 32px;box-shadow:0 8px 24px rgba(43,29,20,.25)">',
    '<h1 style="margin:0 0 8px;font-size:28px">Đừng bấm đúp file này!</h1>',
    '<p style="margin:0 0 16px;font-size:18px">Trình duyệt chặn tải game khi mở <code>index.html</code> trực tiếp',
    '(lỗi <i>Failed to fetch</i>). Cần phục vụ thư mục này bằng một web server nhỏ, rồi mở bằng địa chỉ <b>http://</b>:</p>',
    '<ol style="font-size:18px">',
    '<li><b>Windows:</b> bấm đúp <b>Chay-Web.bat</b> trong thư mục này (cài <a href="https://www.python.org/downloads/">Python</a> trước).</li>',
    '<li><b>macOS / Linux:</b> mở Terminal trong thư mục này và chạy <code>./chay-web.sh</code>.</li>',
    '<li><b>Thủ công:</b> <code>python -m http.server 8080</code></li>',
    '</ol>',
    '<p style="font-size:18px;margin:16px 0 0">Rồi mở <a href="http://localhost:8080">http://localhost:8080</a>. Chi tiết trong <b>CACH-CHAY-WEB.txt</b>.</p>',
    '<p style="font-size:14px;color:#5a4232;margin:14px 0 0">Browsers block fetching the game data from file:// — serve this folder over http and open http://localhost:8080.</p>',
    '</div></div>'
  ].join('');
  throw new Error('GÁNH! web build must be served over http://, not opened via file://');
}
</script>
"""

if "file:')" in html and "CACH-CHAY-WEB" in html:
    print("web/index.html already patched")
    sys.exit(0)
# right after the opening <body> tag, before the engine loader runs
patched, n = re.subn(r"(<body[^>]*>)", r"\1\n" + CHECK.replace("\\", "\\\\"), html, count=1)
if n != 1:
    print("could not find <body> in index.html", file=sys.stderr)
    sys.exit(1)
open(path, "w", encoding="utf-8").write(patched)
print("patched web/index.html with a file:// explanation")
