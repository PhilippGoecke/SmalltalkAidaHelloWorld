FROM debian:trixie-slim AS build-env

ARG DEBIAN_FRONTEND=noninteractive

RUN apt update \
  && apt upgrade -y \
  && apt install --yes --no-install-recommends --no-install-suggests curl ca-certificates unzip build-essential ca-certificates libuuid1 libssl3t64 libfreetype6 libcairo2 \
  && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives

# Create user
ARG USER=smalltalk
RUN useradd --create-home --shell /bin/bash "${USER}"

ARG HOME="/home/$USER"
WORKDIR ${HOME}
USER ${USER}

# Install the Pharo VM and image.
RUN curl --fail --location --retry 5 --retry-delay 2 https://get.pharo.org/64/stable+vm | bash

RUN ./pharo Pharo.image eval --save " \
    Metacello new \
        baseline: 'Aida'; \
        repository: 'http://www.smalltalkhub.com/mc/Janko/Aida/main/'; \
        load. \
    \
    \"Einfache HelloWorld-Komponente und App erstellen\" \
    Object subclass: #HelloWorld \
        instanceVariableNames: '' \
        classVariableNames: '' \
        package: 'Aida-HelloWorld'. \
    \
    (Smalltalk at: #WebApplication) subclass: #HelloWorldApp \
        instanceVariableNames: '' \
        classVariableNames: '' \
        package: 'Aida-HelloWorld'. \
    \
    (Smalltalk at: #HelloWorldApp) compile: 'viewMain \

        | e | \
        e := WebElement new. \
        e addTextH1: ''Hello World from Aida/Web on Debian Trixie!''. \
        self pageFrameWith: e title: ''Aida Hello World'''. \
    \
    \"App unter der URL /helloworld registrieren\" \
    (Smalltalk at: #AIDASite) default urlResolver \
        defaultURL: '/helloworld' \
        forObject: (Smalltalk at: #HelloWorld) new. \
"

EXPOSE 8888

CMD ["./pharo", "--headless", "Pharo.image", "--no-quit"]
