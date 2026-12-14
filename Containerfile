FROM debian:trixie-slim AS build-env

ARG DEBIAN_FRONTEND=noninteractive

RUN apt update \
  && apt upgrade -y \
  && apt install --yes --no-install-recommends --no-install-suggests curl ca-certificates unzip build-essential \
  && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives

# Create user
ARG USER=smalltalk
RUN useradd --create-home --shell /bin/bash "${USER}"

ARG HOME="/home/$USER"
WORKDIR ${HOME}
USER ${USER}

# Install the Pharo VM and image.
RUN curl --fail --location --retry 5 --retry-delay 2 https://get.pharo.org/64/stable+vm | bash

# Install Aida/Web
RUN $HOME/pharo Pharo.image eval --save "$(cat <<'PHARO'
Metacello new
  baseline: 'Aida';
  repository: 'github://AidaWeb/Aida:master/source';
  load.
PHARO
)" || { test -f PharoDebug.log && cat PharoDebug.log; exit 1; }

# Create Aida site and Hello World app
RUN $HOME/pharo Pharo.image eval --save "
RUN $HOME/pharo Pharo.image eval --save "$(cat <<'PHARO'
| site app |

AIDARootApp := Object subclass: #AIDARootApp
  instanceVariableNames: ''
  classVariableNames: ''
  package: 'Aida-HelloWorld'.

AIDARootApp compile: 'main
  ^ WebElement new
      addTextH1: ''Hello World from Aida!'';
      yourself'.

site := AIDASite new.
site name: 'demo'.
AIDASite default: site.

app := AIDAApplication new.
app
  name: 'hello';
  rootClass: AIDARootApp.

site addApplication: app.
AIDASite default developmentMode: false.
PHARO
)" || { test -f PharoDebug.log && cat PharoDebug.log; exit 1; }

EXPOSE 8080

HEALTHCHECK --interval=35s --timeout=4s --start-period=30s --retries=3 \
  CMD curl --fail --silent --show-error http://127.0.0.1:8080/hello/ || exit 1

# Start Aida on port 8080.  The first form supports older Aida releases.
CMD ["./pharo", "Pharo.image", "eval", "--no-quit", "[ AIDASite default startOn: 8080 ] on: Error do: [ :firstError | [ AIDASite default startOnPort: 8080 ] on: Error do: [ :secondError | AIDASite default start ] ]"]
