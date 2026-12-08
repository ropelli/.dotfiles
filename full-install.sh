#!/bin/bash

dnf_or_apt() {
    if [ $PKG_MNGR = dnf ]; then
        sudo dnf "$@"
    elif [ $PKG_MNGR = apt-get ]; then
        sudo apt-get "$@"
    elif [ $PKG_MNGR = pacman ]; then
        changed_args=()
        for arg in "$@"; do
            if [ "$arg" = "-y" ]; then
                changed_args+=("--noconfirm")
            elif [ "$arg" = "install" ]; then
                changed_args+=("-S")
            else
                changed_args+=("$arg")
            fi
        done
        sudo pacman "${changed_args[@]}"
    else
        echo "Unsupported package manager" >&2
        return 1
    fi
}

setup_local_bin() {
    mkdir -p $HOME/.local/bin
    export PATH="$HOME/.local/bin:$PATH"
}

install_homebrew() {
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/708c94ee69fafa67c1e475783d3ed36706062743/install.sh)"
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
}

install_fzf() {
    brew install fzf -y
}

install_ripgrep() {
    brew install ripgrep -y
}

install_tpm() {
    rm -fr ~/.tmux/plugins/tpm
    git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
}

install_ruby() {
    if [ $PKG_MNGR = dnf ] || [ $PKG_MNGR = pacman ]; then
        dnf_or_apt install -y ruby
    elif [ $PKG_MNGR = apt-get ]; then
        dnf_or_apt install -y ruby-full
    else
        echo "Unsupported package manager" >&2
        return 1
    fi
}

install_tmux() {
    dnf_or_apt install -y tmux
    install_tpm
    sudo gem install tmuxinator
}

install_fd() {
    if [ "$PKG_MNGR" = pacman ]; then
        dnf_or_apt install -y fd
    else
        dnf_or_apt install -y fd-find
    fi
}

install_compilers() {
    if [ $PKG_MNGR = dnf ]; then
        dnf_or_apt install -y make automake gcc gcc-c++ kernel-devel
    elif [ $PKG_MNGR = apt-get ]; then
        dnf_or_apt install -y build-essential
    elif [ $PKG_MNGR = pacman ]; then
        dnf_or_apt install -y base-devel
    else
        echo "Unsupported package manager" >&2
        return 1
    fi
}

install_networking_tools() {
    dnf_or_apt install -y net-tools
}

install_go() {
    sudo rm -rf /usr/local/go
    wget https://go.dev/dl/go1.26.0.linux-amd64.tar.gz -O /tmp/go.tar.gz
    sudo tar -C /usr/local -xzf /tmp/go.tar.gz
    export PATH="$HOME/go/bin:/usr/local/go/bin:$PATH"
    go install -v golang.org/x/tools/gopls@latest
    go version
}

install_git() {
    dnf_or_apt install -y git git-lfs
    go install github.com/jesseduffield/lazygit@latest
    lazygit --version
    wget https://github.com/nektos/act/releases/download/v0.2.84/act_Linux_x86_64.tar.gz -O /tmp/act.tar.gz
    tar -C ~/.local/bin -xzf /tmp/act.tar.gz
    act --version
    brew install gh git-delta -y
}

install_subversion() {
    dnf_or_apt install -y subversion
    go install github.com/YoshihideShirai/tuisvn@latest
}

install_go_tools() {
    go install github.com/air-verse/air@latest
    air -v
}

install_podman() {
    dnf_or_apt -y install podman -y
    # TODO: check installation is fine even in container
    # podman version
}

install_k8s_tools() {
    go install sigs.k8s.io/kind@v0.31.0
    kind version
    go install github.com/derailed/k9s@v0.51.0
    k9s version
    wget https://github.com/helmfile/helmfile/releases/download/v1.4.0/helmfile_1.4.0_linux_amd64.tar.gz -O /tmp/helmfile.tar.gz
    tar -C ~/.local/bin -xzf /tmp/helmfile.tar.gz
    helmfile version
}

install_docker() {

    if [ $PKG_MNGR = dnf ]; then
        sudo dnf install -y dnf-plugins-core
        sudo dnf-3 config-manager --add-repo https://download.docker.com/linux/fedora/docker-ce.repo
        sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        sudo systemctl enable --now docker
        sudo docker run --rm hello-world
    elif [ $PKG_MNGR = apt-get ]; then
        # Add Docker's official GPG key:
        sudo apt-get update
        sudo apt-get install ca-certificates curl
        sudo install -m 0755 -d /etc/apt/keyrings
        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
        sudo chmod a+r /etc/apt/keyrings/docker.asc
 
        # Add the repository to Apt sources:
        echo \
            "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
            $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
            sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
        sudo apt-get update

        # Install latest
        sudo apt-get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y
        sudo docker run --rm hello-world
    elif [ $PKG_MNGR = pacman ]; then
        sudo pacman -Syu --noconfirm docker
        sudo systemctl enable --now docker
        sudo docker run --rm hello-world
    else
        echo "Unsupported package manager" >&2
        return 1
    fi
    # Add user to docker group
    sudo groupadd docker -f
    sudo usermod -aG docker "$USER"
    mkdir -p "$HOME"/.docker
    sudo chown "$USER":"$USER" "$HOME"/.docker -R
    sudo chmod g+rwx "$HOME/.docker" -R
    bash -c "docker run --rm hello-world"
}

install_nodejs() {
    brew install node@24 -y
    node -v
    npm -v
}

install_yazi() {
    dnf_or_apt install imagemagick -y || dnf_or_apt install ImageMagick -y
    brew install yazi
}

install_ai() {
    brew install anomalyco/tap/opencode-v2 -y
}

install_wsl_tools() {
    if ! [ -z $WSL_DISTRO_NAME ]; then
        sudo apt install wslu -y || true
    fi
}

install_markup_tools() {
    dnf_or_apt install -y yq jq
    yq --version
    jq --version
}

install_rust() {
    if [ -x "$(command -v rustc)" ]; then
        echo "Rust is already installed"
        rustup update
        return 0
    fi
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    source "$HOME/.cargo/env"
    rustc --version
}

install_nvim() {
    cargo install --locked tree-sitter-cli
    rm -fr "$HOME/.local/share/nvim"
    pushd "$HOME"
    wget https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
    mkdir -p "$HOME/nvim"
    popd
    pushd "$HOME/nvim"
    tar -xzf "$HOME/nvim-linux-x86_64.tar.gz"
    rm -f "$HOME/nvim-linux-x86_64.tar.gz"
    sudo rm -f "/usr/local/bin/nvim"
    sudo ln -s "$HOME/nvim/nvim-linux-x86_64/bin/nvim" "/usr/local/bin/nvim"
    popd
}

install_bat() {
    brew install bat -y
}

install_basics() {
    dnf_or_apt install sudo wget curl wl-clipboard tar ripgrep fzf stow tmux -y
}

install_all() {
    if [ "$PKG_MNGR" = apt-get ]; then
        sudo apt-get update
    fi
    install_basics
    ./install "$@"
    install_compilers
    setup_local_bin
    install_networking_tools
    install_rust
    install_nvim
    install_bat
    install_homebrew
    install_yazi
    install_fzf
    install_ripgrep
    install_fd
    install_ruby # needed for tmuxinator
    install_tmux
    install_go
    install_git
    install_go_tools
    install_k8s_tools
    if ps aux | grep systemd | grep -v grep; then
        install_docker
    fi
    install_podman
    install_nodejs
    install_wsl_tools
    install_markup_tools
    install_subversion
    install_ai
}

set -x

if command -v dnf >/dev/null; then
    PKG_MNGR=dnf
elif command -v apt-get >/dev/null; then
    PKG_MNGR=apt-get
elif command -v pacman >/dev/null; then
    PKG_MNGR=pacman
else
    PKG_MNGR=unsupported
    echo "Unsupported package manager" >&2
fi
export OUR_DISTRO


if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    set -e
    if [ $PKG_MNGR = unsupported ]; then
        exit 1
    fi
    install_all
fi
