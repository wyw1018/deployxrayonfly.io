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

wget -O ${DOWNLOAD_PATH}/xray.zip https://github.com/XTLS/Xray-core/releases/download/${TAG}/${XRAY_FILE} >/dev/null 2>&1
wget -O ${DOWNLOAD_PATH}/xray.zip.dgst https://github.com/XTLS/Xray-core/releases/download/${TAG}/${DGST_FILE} >/dev/null 2>&1

if [ $? -ne 0 ]; then
    echo "Error: Failed to download binary file: ${XRAY_FILE} ${DGST_FILE}" && exit 1
fi

echo "Download binary file: ${XRAY_FILE} ${DGST_FILE} completed"

# Check SHA512

LOCAL=$(sha512sum Xray-linux-64.zip | awk '{print $1}')

STR=$(grep 'SHA512' Xray-linux-64.zip.dgst | awk '{print $NF}')

echo "Local SHA512: $LOCAL"
echo "Official SHA512: $STR"

if [ -n "$STR" ] && [ "$LOCAL" = "$STR" ]; then
    echo "SHA512 verification passed."
    rm -f Xray-linux-64.zip.dgst
else
    echo "Error: SHA512 verification failed."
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
            "port": 443,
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
        }
    ]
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

# Run Xray
/usr/bin/xray run -c /etc/xray/config.json
