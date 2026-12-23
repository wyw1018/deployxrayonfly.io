FROM alpine:latest

WORKDIR /root

COPY xray.sh /root/xray.sh

RUN set -ex \
    && apk add --no-cache tzdata openssl ca-certificates wget unzip coreutils gawk \
    && mkdir -p /etc/xray /usr/local/share/xray /var/log/xray \
    && chmod +x /root/xray.sh
EXPOSE 8080

CMD ["/root/xray.sh"]
