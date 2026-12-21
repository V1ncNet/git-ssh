FROM --platform=$BUILDPLATFORM golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS lfs
ARG TARGETARCH
WORKDIR /src
COPY tools/go.mod tools/go.sum ./
RUN go mod download
RUN CGO_ENABLED=0 GOARCH=$TARGETARCH go build -trimpath -ldflags=-s -o /out/git-lfs-transfer \
    github.com/charmbracelet/git-lfs-transfer

FROM alpine:3.25.0@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc

RUN apk upgrade --no-cache \
    && apk add --no-cache bash git openssh-server \
    && addgroup -g 1001 git \
    && adduser -D -u 1001 -G git -h /home/git -s /bin/bash git \
    && sed -i 's/^git:!/git:*/' /etc/shadow

COPY --from=lfs /out/git-lfs-transfer /usr/local/libexec/git-lfs-transfer
COPY git-lfs-transfer.sh /usr/local/bin/git-lfs-transfer
COPY sshd_config /etc/ssh/sshd_config
COPY gitconfig /etc/gitconfig
COPY profile.sh /etc/profile.d/no-history.sh

USER 1001
EXPOSE 2222
CMD ["/usr/sbin/sshd", "-D", "-e", "-f", "/etc/ssh/sshd_config"]
