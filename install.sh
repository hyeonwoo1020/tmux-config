#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config="$HOME/.tmux.conf"
plugins="$HOME/.tmux/plugins"

for cmd in git tmux; do
    command -v "$cmd" >/dev/null || {
        echo "먼저 $cmd 명령을 설치하세요." >&2
        exit 1
    }
done

if [[ -d "$config" ]]; then
    echo "$config 경로가 디렉터리입니다." >&2
    exit 1
fi

if [[ -e "$config" || -L "$config" ]]; then
    printf '%s 파일을 덮어쓸까요? [y/N] ' "$config" >&2
    if ! IFS= read -r answer || [[ "$answer" != y ]]; then
        echo "설치를 취소했습니다." >&2
        exit 1
    fi
fi

mkdir -p "$plugins"
# Install GitHub plugins before the first tmux server starts.
while read -r command flag option plugin; do
    [[ "$command $flag $option" == 'set -g @plugin' ]] || continue
    plugin=${plugin//\'/}
    [[ "$plugin" =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || {
        echo "지원하지 않는 플러그인 형식입니다. $plugin" >&2
        exit 1
    }
    dest="$plugins/${plugin##*/}"
    if [[ ! -e "$dest/.git" ]]; then
        git clone --depth 1 "https://github.com/$plugin.git" "$dest"
    fi
done < "$repo/.tmux.conf"

tmp=$(mktemp "$HOME/.tmux.conf.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
cp "$repo/.tmux.conf" "$tmp"
mv -f "$tmp" "$config"
trap - EXIT

echo "설치 완료. 실행 중인 tmux에 적용하려면 tmux source-file ~/.tmux.conf 를 실행하세요."
