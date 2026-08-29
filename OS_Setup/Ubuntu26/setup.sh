#!/bin/bash
## Ubuntu 26.04 セットアップスクリプト
## root 権限で実行されていることを確認
USER_ID="y-yoshimoto"
if [ "$EUID" -ne 0 ]; then
  echo "このスクリプトは root 権限で実行する必要があります。"
  exit 1
fi

# apt パッケージリストの更新
apt update && apt upgrade -y 
## 必要なパッケージのインストール
apt install -y zip git jq vim curl wget curl make ca-certificates --no-install-recommends
rm -rf /var/lib/apt/lists/*

## journaldログを永続化し、ログサイズを制限する
MAX_LOG_SIZE="1G"
mkdir -p /var/log/journal
cp -bp /etc/systemd/journald.conf /etc/systemd/journald.conf.org
sed -i -e 's/#Storage=auto/Storage=persistent/' /etc/systemd/journald.conf
sed -i -e "s/#SystemMaxUse=/SystemMaxUse=${MAX_LOG_SIZE}/" /etc/systemd/journald.conf
diff /etc/systemd/journald.conf /etc/systemd/journald.conf.org

## ssh TCP ポートフォワードを有効化する
cp -bp /etc/ssh/sshd_config /etc/ssh/sshd_config.org
sed -i 's/^#AllowTcpForwarding/AllowTcpForwarding/' /etc/ssh/sshd_config
diff /etc/ssh/sshd_config /etc/ssh/sshd_config.org

## vimをデフォルトのエディタ(viに設定する)
cp -bp /etc/vim/vimrc /etc/vim/vimrc.org
echo -e "set number\ncolorscheme desert\nset tabstop=4\nset shiftwidth=4\nset expandtab" >> /etc/vim/vimrc
diff /etc/vim/vimrc /etc/vim/vimrc.org
cp -bp /etc/profile /etc/profile.org
echo "alias vi='vim'" >> /etc/profile
cp -bp /etc/bash.bashrc /etc/bash.bashrc.org
echo "alias vi='vim'" >> /etc/bash.bashrc
diff /etc/profile /etc/profile.org
diff /etc/bash.bashrc /etc/bash.bashrc.org

## ログイン時のメッセージをカスタマイズ
chmod -x /etc/update-motd.d/* 2>/dev/null || true
cat > /etc/update-motd.d/00-custom-motd << 'EOF'
#!/bin/bash
echo "Login $(hostname)"
EOF
chmod +x /etc/update-motd.d/00-custom-motd

echo "basic setup completed."

# Docker関連セットアップ
## Dockerのインストール
snap install docker
## ユーザーをdockerグループに追加
groupadd docker
gpasswd -a $USER_ID docker
echo "alias docker-compose='docker compose'" >> /etc/bash.bashrc
## docker-compose bash completionの有効化（docker composが存在する場合のみ）
# if command -v docker compose &> /dev/null; then
#   COMPOSE_VERSION=$(docker compose version --short 2>/dev/null) || COMPOSE_VERSION="latest"
#   curl -L "https://raw.githubusercontent.com/docker/compose/${COMPOSE_VERSION}/contrib/completion/bash/docker-compose" -o /etc/bash_completion.d/docker-compose 2>/dev/null || true
# fi
echo "docker setup completed."

# GitHub Setup
snap install gh --classic
snap install actionlint
snap install shellcheck

# VSCode Remote Tunnel
curl -Lk 'https://code.visualstudio.com/sha/download?build=stable&os=cli-alpine-x64' --output vscode_cli.tar.gz
tar -xf vscode_cli.tar.gz -C /
chown -R $USER_ID:$USER_ID /code && chmod -R 755 /code
rm -f vscode_cli.tar.gz
cat << EOF > /home/$USER_ID/initVSCodeTunnel.sh
#!/bin/bash
# https://code.visualstudio.com/docs/remote/tunnels
# VSCode Remote Tunnelの起動
/code tunnel service install --accept-server-license-terms
sudo loginctl enable-linger $USER_ID
EOF
chown $USER_ID:$USER_ID /home/$USER_ID/initVSCodeTunnel.sh && chmod 755 /home/$USER_ID/initVSCodeTunnel.sh
echo "VSCode Remote Tunnel setup completed."

# Claude Code Setup
# ## Claude Codeのインストール(ユーザー権限で実行する必要があります)
# curl -fsSL https://claude.ai/install.sh | bash


# セットアップ完了メッセージと30秒後の再起動案内
echo "Setup completed. Please check the above output for any errors."
echo "The system will reboot in 30 seconds to apply changes. Please save your work."
sleep 30
reboot