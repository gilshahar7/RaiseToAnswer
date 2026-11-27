#!/bin/sh
# Rings a fake call on the phone over ssh and prints what the tester logged.
# Needs the phone unlocked when it starts: SpringBoard will not open an app over
# the lock screen.
#
#   ring.sh [--build] [delay] [wait]
#
# delay is how long after launching the tester the call rings, wait is how long
# to keep watching after that.
set -e
cd "$(dirname "$0")"

if [ "$1" = "--build" ]; then
    shift
    make package >/dev/null
    DEB=$(ls -t packages/*.deb | head -1)
    scp -q "$DEB" iphone:/var/tmp/tester.deb
    ssh iphone "dpkg -i /var/tmp/tester.deb >/dev/null; rm -f /var/tmp/tester.deb; uicache -p /var/jb/Applications/RTACallTester.app"
fi

DELAY=${1:-2}
WAIT=${2:-6}

ssh iphone "rm -f /var/tmp/rtacalltester.log; killall -9 RTACallTester 2>/dev/null; sleep 1; uiopen --url 'rtatester://ring?delay=$DELAY'"
echo "rings at $(date -v+${DELAY}S +%H:%M:%S)"
sleep $((DELAY + WAIT))

ssh iphone 'cat /var/tmp/rtacalltester.log 2>/dev/null || echo no tester log, app did not launch'
