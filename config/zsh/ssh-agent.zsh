# One ssh-agent per boot on a fixed socket, shared by every shell and what it
# starts. git signs through it (gpg.ssh.program = git-ssh-sign).
export SSH_AUTH_SOCK=$HOME/.ssh/agent.sock

ssh-add -l > /dev/null 2>&1
if [[ $? -eq 2 ]]; then
    rm -f -- "$SSH_AUTH_SOCK"
    ssh-agent -a "$SSH_AUTH_SOCK" > /dev/null
fi

# The key git signs with, whatever its file is named: user.signingkey, set in
# ~/.gitconfig.local by the git module. Its passphrase is typed once per boot
# and never stored. A key without passphrase (an agent VM, which signs with
# nobody around) loads by itself: -P "" reads it only if it is not encrypted,
# and never prompts.
() {
    local pub key
    pub=$(git config --global --includes --get user.signingkey 2> /dev/null)
    pub=${pub/#\~/$HOME}
    key=${pub%.pub}
    [[ $pub == *.pub && -f $pub && -f $key ]] || return 0
    ssh-add -T "$pub" > /dev/null 2>&1 && return 0
    if ssh-keygen -y -P "" -f "$key" > /dev/null 2>&1; then
        ssh-add -q "$key" 2> /dev/null
    elif [[ -o interactive ]]; then
        print -P "%F{yellow}git: signing key not loaded, run ssh-add ${key/#$HOME/~}%f"
    fi
}
