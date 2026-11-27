#!/bin/sh
# Queued 25 Nov 2026. int-res.com returned HTTP 429 with Retry-After: 3600 at roughly 15:05.
# Honour it rather than hammer, and do not block the day's work on a rate limit.
OUT="results/a2_3_apprill_fetch.txt"
sleep 3700
{
  echo "attempted: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  for U in "https://www.int-res.com/abstracts/ame/v75/n2/p129-137/" \
           "https://www.int-res.com/articles/ame_oa/a075p129.pdf"; do
    echo "--- $U"
    curl -sIL --max-time 60 -A "Mozilla/5.0" "$U" | grep -iE "^HTTP/|^content-type|^content-length"
  done
  echo "--- body of the PDF URL, first 400 bytes if it is a PDF"
  curl -sL --max-time 90 -A "Mozilla/5.0" "https://www.int-res.com/articles/ame_oa/a075p129.pdf" -o results/a2_3_apprill.pdf
  file -b results/a2_3_apprill.pdf
  wc -c < results/a2_3_apprill.pdf
} > "$OUT" 2>&1
