#!/bin/sh
set -eu
git ls-files --cached --others --exclude-standard -- '*.sh' '.githooks/*' |
while IFS= read -r file; do
  [ -f "$file" ] || continue
  if [ "$(head -n 1 "$file")" != '#!/bin/sh' ]; then
    printf '%s: expected #!/bin/sh\n' "$file" >&2
    exit 1
  fi
done
if ! grep -qx 'set -eux' build.sh; then
  printf '%s\n' 'build.sh must enable e, u, and x' >&2
  exit 1
fi
