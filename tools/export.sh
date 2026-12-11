#!/bin/bash
# Builds the package to upload to the Connect IQ Store: bin/MinimalismFaceLite.iq (Lite), or
# bin/MinimalismFacePro.iq with --pro. The two are separate store entries.
#
# Usage: tools/export.sh [--pro] [developer-key]
#   --pro          build Minimalism Face Pro instead of Lite
#   developer-key  path to your developer key; by default developer_key in the
#                  folder that contains this project
#
# The SDK is the one in $CONNECTIQ_SDK, or else the one selected in the SDK Manager.

JUNGLE="monkey.jungle;common.jungle"
APP=MinimalismFaceLite
if [ "$1" = "--pro" ]; then
    JUNGLE="pro.jungle;common.jungle"
    APP=MinimalismFacePro
    shift
fi
KEY="$1"

# A key path you give is relative to the folder you ran this from
case "$KEY" in
    "" | /*) ;;
    *) KEY="$PWD/$KEY" ;;
esac

cd "$(dirname "$0")/.." || exit 1
if [ -z "$KEY" ]; then
    KEY="../developer_key"
fi
if [ ! -f "$KEY" ]; then
    echo "Can't find the developer key $KEY. Pass its path as an argument." >&2
    exit 1
fi

SDK="$CONNECTIQ_SDK"
if [ -z "$SDK" ]; then
    SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" 2>/dev/null)"
fi
SDK="${SDK%/}"
if [ ! -x "$SDK/bin/monkeyc" ]; then
    echo "Can't find the Connect IQ SDK. Install one with the SDK Manager, or set CONNECTIQ_SDK to its folder." >&2
    exit 1
fi

# Pro's store package must not be in KiezelPay's test mode (free test purchases, 30-second trial)
if [ "$APP" = MinimalismFacePro ] && grep -q '"TEST_MODE" => true' source-pro/kpay_config.mc; then
    echo "KiezelPay is in test mode: set \"TEST_MODE\" => false in source-pro/kpay_config.mc first." >&2
    exit 1
fi

"$SDK/bin/monkeyc" -e -r -f "$JUNGLE" -o "bin/$APP.iq" -y "$KEY" -w
