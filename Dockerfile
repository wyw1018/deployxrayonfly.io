#FROM debian:bookworm-slim

#ENV DEBIAN_FRONTEND=noninteractive
FROM alpine:latest
WORKDIR /root

# Install Xray dependencies and Cloudflare WARP prerequisites
#RUN set -eux && \
    #apt-get update && \
    #apt-get install -y --no-install-recommends \
RUN set -ex \
    && apk add --no-cache tzdata openssl ca-certificates \
        #bash \
        #ca-certificates \
        #curl \
        #gawk \
        #gnupg \
        #iproute2 \
        #openssl \
        #procps \
        #tzdata \
        #unzip \
        #wget && \
    #mkdir -p /usr/share/keyrings && \
    #curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg | \
        #gpg --yes --dearmor \
        #-o /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg && \
    #echo "deb [arch=amd64 signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ bookworm main" \
        #> /etc/apt/sources.list.d/cloudflare-client.list && \
    #apt-get update && \
    #apt-get install -y --no-install-recommends cloudflare-warp && \
    mkdir -p \
        /etc/xray \
        /usr/local/share/xray \
        /var/log/xray && \
        #/var/lib/cloudflare-warp && \
    #apt-get clean && \
    #rm -rf /var/lib/apt/lists/*

# Copy Xray startup script
COPY xray.sh /root/xray.sh

RUN chmod +x /root/xray.sh

# Xray inbound port
EXPOSE 8080

CMD ["/root/xray.sh"]
