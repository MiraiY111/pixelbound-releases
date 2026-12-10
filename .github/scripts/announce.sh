#!/usr/bin/env bash
# Kirim pengumuman rilis ke Discord. Dipanggil oleh .github/workflows/discord-announce.yml
set -euo pipefail
if [ -z "${DISCORD_WEBHOOK_URL:-}" ]; then
  echo "::warning::Secret DISCORD_WEBHOOK_URL belum diisi, pengumuman dilewati."; exit 0
fi
EV="$GITHUB_EVENT_PATH"
TAG=$(jq -r '.release.tag_name' "$EV")
NAME=$(jq -r '.release.name // empty' "$EV"); [ -n "$NAME" ] || NAME="$TITLE_PREFIX $TAG"
PRE=$(jq -r '.release.prerelease' "$EV")
# Catatan rilis tanpa baris SHA256 (itu hanya untuk verifikasi download)
NOTES=$(jq -r '.release.body // ""' "$EV" | tr -d '\r' | grep -viE '^[[:space:]]*sha-?256' | sed '/^[[:space:]]*$/d' | head -c 3500 || true)
[ -n "$NOTES" ] || NOTES="- Bug fixes and improvements"
LABEL="New update"; [ "$PRE" = "true" ] && LABEL="Test build (pre-release)"
DESC=$(printf '%s\n\n%s' "$NOTES" "$HOWTO")
jq -n --arg u "$BOT_NAME" --arg c "${MENTION:-}" --arg t "$NAME" --arg url "$PAGE_URL" \
      --arg d "$DESC" --arg l "$LABEL" --arg v "${TAG#v}" --argjson col "$COLOR" --arg ts "$(jq -r '.release.published_at' "$EV")" '{
  username: $u, content: (if $c == "" then null else $c end),
  allowed_mentions: {parse: ["roles","everyone"]},
  embeds: [{ title: $t, url: $url, description: $d, color: $col, timestamp: $ts,
    fields: [{name: "Version", value: $v, inline: true}, {name: "Type", value: $l, inline: true}],
    footer: {text: "THROVEXYRA"} }]
}' > payload.json
curl -fsS -H "Content-Type: application/json" -d @payload.json "$DISCORD_WEBHOOK_URL"
echo "Pengumuman terkirim untuk $TAG"
