#!/bin/sh
# Run after `jaspr build`, with the `web` service from compose.yaml up:
#   sh apps/public_web/tool/check_pages.sh
cd "$(dirname "$0")/../build/jaspr" || exit 1
site="${SITE_URL:-http://localhost:8084}"
failed=0

fail() {
  echo "$1"
  failed=1
}

contains() {
  grep -q "$2" "$1" || fail "$1: missing $2"
}

status() {
  answer=$(curl -s -o /dev/null -w '%{http_code}' "$site$1")
  [ "$answer" = "$2" ] || fail "$1: status $answer instead of $2"
}

pages=$(find . -name index.html)
for page in $pages; do
  contains "$page" '<html lang="sr-Latn"'
  contains "$page" '<title>[^<]'
  contains "$page" '<meta name="description" content="[^"]'
  headings=$(grep -o '<h1[ >]' "$page" | wc -l)
  [ "$headings" -eq 1 ] || fail "$page: $headings first-level headings instead of 1"

  address=${page#.}
  case $address in
    /404/*) ;;
    *) status "${address%index.html}" 200 ;;
  esac
done

for page in usluge/index.html usluge/*/index.html pansion/index.html; do
  contains "$page" '[0-9] din\. po '
done
contains index.html 'Radno vreme'
for page in privatnost/index.html brisanje-naloga/index.html; do
  contains "$page" 'href="mailto:'
  contains index.html "href=\"/${page%/index.html}\""
done

status /usluge 200
status /usluge/nema-me 404
status /nema-me 404
curl -s "$site/usluge/nema-me" | grep -q 'Stranica nije pronađena' || fail '/usluge/nema-me: not our page'

[ "$failed" -eq 0 ] && echo "Pages checked: $(echo "$pages" | wc -l). All of them are complete and a missing address answers 404."
exit "$failed"
