FROM ubuntu:22.04

ARG DEV_USER=dev
ARG DEV_PASSWORD=""
ARG SSH_PUBLIC_KEY=""
ARG AUTH_METHOD=key

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    openssh-server \
    curl \
    git \
    ripgrep \
    sudo \
    vim \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Tạo user
RUN useradd -m -s /bin/bash ${DEV_USER} && \
    usermod -aG sudo ${DEV_USER} && \
    echo "${DEV_USER} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Cấu hình SSH
RUN mkdir /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/UsePAM yes/UsePAM no/' /etc/ssh/sshd_config && \
    echo 'PubkeyAcceptedKeyTypes +ssh-rsa' >> /etc/ssh/sshd_config && \
    echo 'PubkeyAcceptedAlgorithms +ssh-rsa' >> /etc/ssh/sshd_config

# Cấu hình xác thực theo AUTH_METHOD
RUN if [ "${AUTH_METHOD}" = "password" ]; then \
        echo "${DEV_USER}:${DEV_PASSWORD}" | chpasswd && \
        sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
        echo "PubkeyAuthentication no" >> /etc/ssh/sshd_config; \
    else \
        mkdir -p /home/${DEV_USER}/.ssh && \
        echo "${SSH_PUBLIC_KEY}" > /home/${DEV_USER}/.ssh/authorized_keys && \
        chmod 700 /home/${DEV_USER}/.ssh && \
        chmod 600 /home/${DEV_USER}/.ssh/authorized_keys && \
        chown -R ${DEV_USER}:${DEV_USER} /home/${DEV_USER}/.ssh && \
        passwd -d ${DEV_USER} && \
        sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config && \
        echo "PubkeyAuthentication yes" >> /etc/ssh/sshd_config; \
    fi

# Cài Claude Code
USER ${DEV_USER}
WORKDIR /home/${DEV_USER}
RUN curl -fsSL https://claude.ai/install.sh | bash && \
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc

# Tạo thư mục projects với đúng ownership
RUN mkdir -p /home/${DEV_USER}/projects

USER root
EXPOSE 22
CMD ["/usr/sbin/sshd", "-D"]
