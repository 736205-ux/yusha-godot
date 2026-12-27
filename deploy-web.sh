#!/bin/bash
# Deploy build/ to gh-pages with cache-busting versioned filenames.
# Chen's phone cached index.pck (GitHub Pages max-age=600 + fixed filename),
# so every deploy renames game files to game-v<timestamp>.* and the HTML
# shell references only those. Give Chen the ?v=<timestamp> link.
set -euo pipefail
cd "$(dirname "$0")"
V="${1:-$(TZ=Asia/Taipei date +%Y%m%d%H%M)}"
BASE="game-v$V"
WT=/tmp/ghpages
git worktree list | grep -q "$WT" || git worktree add "$WT" gh-pages
cd "$WT" && git pull --ff-only origin gh-pages || true
cd - >/dev/null
for f in index.html index.js index.pck index.wasm index.audio.worklet.js \
         index.icon.png index.apple-touch-icon.png index.png; do
  cp "build/$f" "$WT/${f/index/$BASE}"
done
python3 - "$WT" "$BASE" "$V" <<'PY'
import sys
wt, base, v = sys.argv[1], sys.argv[2], sys.argv[3]
p = f"{wt}/{base}.html"
s = open(p, encoding="utf-8").read()
s = s.replace('"executable":"index"', f'"executable":"{base}"')
s = s.replace('"index.pck"', f'"{base}.pck"').replace('"index.wasm"', f'"{base}.wasm"')
s = s.replace('src="index.js"', f'src="{base}.js"')
s = s.replace('href="index.icon.png"', f'href="{base}.icon.png"')
s = s.replace('href="index.apple-touch-icon.png"', f'href="{base}.apple-touch-icon.png"')
s = s.replace('src="index.png"', f'src="{base}.png"')
meta = ('\t\t<meta http-equiv="Cache-Control" content="no-cache, no-store, must-revalidate">\n'
        '\t\t<meta http-equiv="Pragma" content="no-cache">\n'
        '\t\t<meta http-equiv="Expires" content="0">\n'
        f'\t\t<meta name="game-version" content="{v}">\n')
s = s.replace('<meta charset="utf-8">', '<meta charset="utf-8">\n' + meta, 1)
s = s.replace('<title>Yusha Legend Godot</title>', f'<title>勇者傳說 v{v}</title>')
assert 'index.pck' not in s and base in s
open(p, "w", encoding="utf-8").write(s)
open(f"{wt}/index.html", "w", encoding="utf-8").write(s)
PY
cd "$WT"
git add -A
git commit -m "Deploy v$V (cache-busting versioned filenames)"
git push origin gh-pages
echo "New link: https://736205-ux.github.io/yusha-godot/?v=$V"
