# ============================================================
# Zeno Configuration
# ============================================================
export ZENO_HOME=~/.config/zeno
export ZENO_GIT_CAT="bat --color=always"

if [[ -n $ZENO_LOADED ]]; then
    # zsh-autosuggestions が未確定の履歴予測を消さずに
    # zeno-auto-snippet-and-accept-line を実行してしまい、
    # 実行内容は正しいまま画面表示だけ予測込みに見えるのを防ぐ
    typeset -ga ZSH_AUTOSUGGEST_CLEAR_WIDGETS
    ZSH_AUTOSUGGEST_CLEAR_WIDGETS+=(zeno-auto-snippet-and-accept-line)

    # 通常の空白入力では Zeno サーバーの応答を待たない
    bindkey ' ' self-insert

    # 通常の実行では Zeno サーバーの応答を待たない
    bindkey '^m' accept-line

    bindkey '^xx' zeno-insert-snippet

    bindkey '^x ' zeno-auto-snippet
    bindkey '^x^m' zeno-auto-snippet-and-accept-line
    bindkey '^x^z' zeno-toggle-auto-snippet

    bindkey '^xp' zeno-preprompt
    bindkey '^xs' zeno-preprompt-snippet

    bindkey '^r' zeno-smart-history-selection

    # zeno-client は応答を `cat` で無期限に待つため、サーバーが無応答だと
    # chpwd/precmd フックでシェルが固まる。2秒でタイムアウトさせる。
    zmodload zsh/system zsh/net/socket 2>/dev/null
    function zeno-client() {
        local REPLY buf
        local -i fd
        local -a args
        zsocket ${ZENO_SOCK} >/dev/null 2>&1 || return 1
        fd=$REPLY
        args=( "${@//\\/\\\\}" )
        args=( "${(@)args//$'\n'/\\n}" )
        args=( "${(@)args//\"/\\\"}" )
        args=( "\"${(@)^args}\"" )
        printf '{"args":[%s]}' "${(j:,:)args}" >&$fd
        local -i rc
        while true; do
            sysread -t 2 -i $fd buf
            rc=$?
            (( rc == 0 )) || break
            printf '%s' "$buf"
        done
        exec {fd}>&-
        (( rc == 5 ))  # 5=EOF 正常終了 / 4=タイムアウト
    }

    # tmux セッション名を保持したまま ghq-cd する
    function _zeno_ghq_cd_preserve_session() {
        local session_name
        [[ -n "$TMUX" ]] && session_name=$(tmux display-message -p '#S')
        zle zeno-ghq-cd
        local ret=$?
        [[ -n "$TMUX" && -n "$session_name" ]] && tmux rename-session -- "$session_name"
        return $ret
    }
    zle -N _zeno_ghq_cd_preserve_session
    bindkey '^g' _zeno_ghq_cd_preserve_session

    # deno cache をバックグラウンドで実行し、シェル起動をブロックしない
    # （ZENO_DISABLE_EXECUTE_CACHE_COMMAND=1 で同期実行を無効化した分の代替）
    if (( $+commands[deno] )) && [[ -n $ZENO_ROOT ]]; then
        ( command deno cache --unstable-byonm --no-lock --no-check -- "${ZENO_ROOT}/src/cli.ts" &>/dev/null & ) &!
    fi
fi

