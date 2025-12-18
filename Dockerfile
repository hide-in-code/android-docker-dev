FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt update && \
    apt install -y \
        openjdk-17-jdk \
        curl \
        wget \
        git \
        unzip \
        zip \
        gnupg \
        ca-certificates \
        sudo \
        && rm -rf /var/lib/apt/lists/*

RUN cd /tmp && \
    wget -q https://gh-proxy.com/https://github.com/gradle/gradle-distributions/releases/download/v8.13.0/gradle-8.13-bin.zip && \
    unzip gradle-8.13-bin.zip && \
    mv gradle-8.13 /opt/gradle && \
    ln -s /opt/gradle/bin/gradle /usr/local/bin/gradle

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=1000

RUN groupadd --gid $USER_GID $USERNAME && \
    useradd --uid $USER_UID --gid $USER_GID -m $USERNAME && \
    echo $USERNAME ALL=\(root\) NOPASSWD:ALL > /etc/sudoers.d/$USERNAME && \
    chmod 0440 /etc/sudoers.d/$USERNAME

RUN rm -rf /tmp/*

USER $USERNAME
WORKDIR /home/$USERNAME

ENV NVM_DIR=/home/$USERNAME/.nvm

RUN curl -o- https://gh-proxy.org/https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | \
    PROFILE=/dev/null bash

RUN export NVM_NODEJS_ORG_MIRROR=https://npmmirror.com/mirrors/node && \
    [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" && \
    nvm install 22.16.0 && \
    nvm use 22.16.0 && \
    npm install -g cordova@latest

RUN echo "export NVM_DIR=$NVM_DIR" >> ~/.bashrc && \
    echo '[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"' >> ~/.bashrc && \
    echo 'nvm use 22.16.0 > /dev/null 2>&1' >> ~/.bashrc

ENV ANDROID_SDK_ROOT=/home/$USERNAME/android-sdk \
    ANDROID_HOME=/home/$USERNAME/android-sdk

RUN mkdir -p ${ANDROID_SDK_ROOT}

RUN cd /tmp && \
    wget -q https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip && \
    unzip commandlinetools-linux-*.zip && \
    mkdir -p ${ANDROID_SDK_ROOT}/cmdline-tools/latest && \
    mv cmdline-tools/* ${ANDROID_SDK_ROOT}/cmdline-tools/latest/ && \
    rmdir cmdline-tools

RUN yes | ${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager --licenses

RUN ${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager \
        "platform-tools" \
        "build-tools;35.0.0" \
        "platforms;android-34" \
        "platforms;android-35"

RUN ls ${ANDROID_SDK_ROOT}/build-tools/

ENV PATH="${PATH}:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools"
RUN echo "export PATH=\$PATH:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools" >> ~/.bashrc

# 打包的时候需要用到这个环境变量，要不然国内会有问题
ENV CORDOVA_ANDROID_GRADLE_DISTRIBUTION_URL=https://gh-proxy.com/https://github.com/gradle/gradle-distributions/releases/download/v8.13.0/gradle-8.13-bin.zip

WORKDIR /workspaces

SHELL ["/bin/bash", "-c"]