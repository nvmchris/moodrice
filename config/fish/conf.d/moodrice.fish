# Part of moodrice. Your own settings belong in config.fish.
if status is-interactive
    if not contains -- $HOME/.local/bin $PATH
        set -gx PATH $HOME/.local/bin $PATH
    end

    command -q git; and abbr --add gs git status
    command -q btop; and abbr --add top btop
    command -q fastfetch; and abbr --add ff fastfetch
end
