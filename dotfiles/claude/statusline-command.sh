#!/bin/sh
# Status line modelled on the zsh prompt (~/.zshrc -> prompt.zsh):
# <dir> <git branch + counts>  (trailing prompt character removed)
input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -z "$cwd" ] && cwd=$(pwd)

case "$cwd" in
"$HOME") disp="~" ;;
"$HOME"/*) disp="~${cwd#"$HOME"}" ;;
*) disp="$cwd" ;;
esac

# Directory in bold 256-colour 39, as in the zsh prompt.
printf '\033[1;38;5;39m%s\033[0m' "$disp"

branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short -q HEAD 2>/dev/null)
[ -z "$branch" ] && branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
if [ -n "$branch" ]; then
    st=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
    staged=$(printf '%s\n' "$st" | grep -c '^[MADRC]')
    unstaged=$(printf '%s\n' "$st" | grep -c '^.[MD]')
    untracked=$(printf '%s\n' "$st" | grep -c '^??')
    printf ' \033[38;5;76m%s\033[0m' "$branch"
    [ "$staged" -gt 0 ] && printf ' \033[38;5;178m+%s\033[0m' "$staged"
    [ "$unstaged" -gt 0 ] && printf ' \033[38;5;178m!%s\033[0m' "$unstaged"
    [ "$untracked" -gt 0 ] && printf ' \033[38;5;39m?%s\033[0m' "$untracked"
fi

# Session name (the address for SendMessage `to`) and short session id.
sname=$(echo "$input" | jq -r '.session_name // empty')
sid=$(echo "$input" | jq -r '.session_id // empty')
[ -n "$sname" ] && printf ' \033[38;5;213m@%s\033[0m' "$sname"
[ -n "$sid" ] && printf ' \033[2m[%s]\033[0m' "$(printf '%s' "$sid" | cut -c1-8)"
