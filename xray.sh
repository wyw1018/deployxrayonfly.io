#!/bin/sh


# Set ARG
ARCH="64"
DOWNLOAD_PATH="/tmp/xray"

mkdir -p ${DOWNLOAD_PATH}
cd ${DOWNLOAD_PATH} || exit

# Get latest Xray release tag
TAG=$(wget -qO- https://api.github.com/repos/XTLS/Xray-core/releases/latest | grep 'tag_name' | cut -d\" -f4)

if [ -z "${TAG}" ]; then
    echo "Error: Get Xray latest version failed" && exit 1
fi

echo "The Xray latest version: ${TAG}"

# Download files
XRAY_FILE="Xray-linux-${ARCH}.zip"
DGST_FILE="Xray-linux-${ARCH}.zip.dgst"

echo "Downloading binary file: ${XRAY_FILE}"
echo "Downloading binary file: ${DGST_FILE}"

if ! wget -O "${DOWNLOAD_PATH}/xray.zip" \
    "https://github.com/XTLS/Xray-core/releases/download/${TAG}/${XRAY_FILE}"; then
    echo "Error: Failed to download ${XRAY_FILE}"
    exit 1
fi

if ! wget -O "${DOWNLOAD_PATH}/xray.zip.dgst" \
    "https://github.com/XTLS/Xray-core/releases/download/${TAG}/${DGST_FILE}"; then
    echo "Error: Failed to download ${DGST_FILE}"
    exit 1
fi

echo "Both files downloaded successfully."

# Check SHA512
LOCAL=$(sha512sum "${DOWNLOAD_PATH}/xray.zip" | awk '{print $1}')

STR=$(grep 'SHA2-512=' "${DOWNLOAD_PATH}/xray.zip.dgst" | cut -d'=' -f2 | tr -d '[:space:]')

echo "Local SHA512: $LOCAL"
echo "Official SHA512: $STR"

if [ -n "$STR" ] && [ "$LOCAL" = "$STR" ]; then
    echo "SHA512 verification passed."
    rm -f "${DOWNLOAD_PATH}/xray.zip.dgst"
else
    echo "Error: SHA512 verification failed."
    echo "Checksum file contents:"
    cat "${DOWNLOAD_PATH}/xray.zip.dgst"
    exit 1
fi

# Prepare
echo "Prepare to use"

unzip xray.zip && chmod +x xray

mv xray /usr/bin/

mkdir -p /usr/local/share/xray
mv geosite.dat geoip.dat /usr/local/share/xray/

# Set config file
mkdir -p /etc/xray

cat <<EOF >/etc/xray/config.json
{
    "log": {
        "loglevel": "warning"
    },
    "inbounds": [
        {
            "listen": "0.0.0.0",
            "port": 8080,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "$UUID"
                    }
                ],
                "decryption": "none"
            },
            "streamSettings": {
                "network": "xhttp",
                "xhttpSettings": {
                    "path": "/xray"
                },
                "security": "none"
            }
        }
    ],
    "outbounds": [
        {
            "protocol": "freedom"
        },
        {
         "tag": "wireguard",
         "protocol": "wireguard",
         "settings": {
           "secretKey": "oP1xWgYMAFsanma5nzlCdtDVKI03xc2dC/3u6RjBU0I=",
           "address": ["2a11:6c7:f09:536::2/64"],
           "peers": [
             {
               "endpoint": "148.59.165.6:21346",
               "publicKey": "+9LiU+fejT+KzvuOzYlY848Y9iwXuKxcU65PPHwaCnM=",
               "allowedIPs": ["0.0.0.0/0", "::/0"]
             }
           ],
           "noKernelTun": false,
           "mtu": 1420,
           "reserved": [0, 0, 0]
         }
       },
       {
        "tag": "warp-masque",
        "protocol": "masque",
        "settings": {
          "address": "162.159.198.2",
          "port": 443
         },
         "streamSettings": {
           "method": "masque",
           "masqueSettings": {
             "warp": {
               "privateKey": "MHcCAQEEIOefTDN0zSjSl59YjQv1TbURKTJZ1vyhG2R117nCPW+MoAoGCCqGSM49AwEHoUQDQgAEPylpyo7CNb+cZy2OtoxCg/FBhw4BJhJ1THkM6CefQDt1MWG9vK2thGWYxP3FeHErcZTJN2VuTKCcDNvFsm8NzA==",
               "publicKey": "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEIaU7MToJm9NKp8YfGxR6r+/h4mcG7SxI8tsW8OR1A5tv/zCzVbCRRh2t87/kxnP6lAy0lkr7qYwu+ox+k3dr6w==",
               "address": [
                 "172.16.0.2/32",
                 "2606:4700:110:8bf0:2931:477f:811:f7e8/128"
               ]
             }
          },
          "security": "tls",
          "tlsSettings": {
            "serverName": "speed.cloudflare.com",
            "alpn": [
              "h2"
            ]
          }
        }
      }
    ],
    "routing": {
      "domainStrategy": "AsIs",
      "type": "field",
      "rules": [
        {
         "domain": ["geosite:anthropic", "geosite:openai", "geosite:google-gemini", "geosite:category-ai-!cn"],
         "outboundTag": "wireguard"
         },
        {
         "domain": [
            "geosite:netflix",
            "geosite:disney+",
            "geosite:prime vedio",
            "geosite:hulu",
            "geosite:apple tv+",
            "geosite:paramount+",
            "geosite:Peacock",
            "geosite:max"
         ],
         "outboundTag": "warp-masque"
         }
       ]
    }
}
EOF

# Clean
cd ~ || exit
rm -rf ${DOWNLOAD_PATH:?}/*

echo "Install done"

echo "--------------------------------"
echo "Fly App Name: ${FLY_APP_NAME}"
echo "Fly App Region: ${FLY_REGION}"
echo "Xray UUID: ${UUID}"
echo "--------------------------------"

# Start WARP daemon
#warp-svc >/var/log/warp-svc.log 2>&1 &

#sleep 5

# Register WARP (first startup only)
#warp-cli --accept-tos registration new

# Configure local proxy mode
#warp-cli --accept-tos mode proxy

# Set local proxy port
#warp-cli --accept-tos proxy port 40000

# Connect
#warp-cli --accept-tos connect

#sleep 5

# Verify WARP
#warp-cli --accept-tos status

# Verify local listener
#ss -lntp | grep 40000

# Run Xray
/usr/bin/xray run -c /etc/xray/config.json
