#!/bin/sh
# Publish hqterm.sh: site/ plus the two installers. Each HTML page carries the
# shared Profullstack footer (refreshed in the browser from the published
# template) and, last in <body>, the clearnet network line from
# pit.world/snippets/footer.html?site=hqterm.sh, baked in at deploy time.
#
#   scripts/deploy-site.sh            build dist/site and rsync it to dev2
#   scripts/deploy-site.sh --build    build dist/site only
#
# hqterm.sh is plain files behind nginx (no server code); its pages include a
# server-rendered fallback and load the shared template in the browser. If
# pit.world is slow (3 s) or down, pages ship without the network line rather
# than failing the deploy; redeploy after a footer template change.
set -eu
cd "$(dirname "$0")/.."

OUT=dist/site
DEST=${DEST:-anthony@dev2.profullstack.com:/var/www/hqterm.sh/}
PIT_URL='https://pit.world/snippets/footer.html?site=hqterm.sh'
rm -rf "$OUT"
mkdir -p "$OUT"
cp -R site/. "$OUT/"
cp install.sh install.ps1 "$OUT/"

PIT=$(curl -fsS -m 3 "$PIT_URL" 2>/dev/null || true)
case "$PIT" in
  *data-pit-footer*)
    export PIT
    for f in "$OUT"/*.html; do
      # Before the LAST </body> only.
      perl -0pi -e 's{</body>(?![\s\S]*</body>)}{$ENV{PIT}\n</body>}' "$f"
    done
    echo "network footer baked into $(ls "$OUT"/*.html | wc -l) page(s)"
    ;;
  *) echo "network footer unavailable; publishing without it" >&2 ;;
esac

[ "${1:-}" = "--build" ] && exit 0
# Explicit modes: a restrictive local umask (007) would otherwise publish
# 0770/0660 files that nginx cannot read, and every page 500s.
rsync -a --chmod=D755,F644 "$OUT/" "$DEST"
echo "published to $DEST"
