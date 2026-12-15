#!/bin/bash
# wifi-lab.sh start|stop|signal AP DBM|hide AP|show AP|deauth AP: simulated Wi-Fi radios (mac80211_hwsim) for tests/wifi.sh. Root, in a dev VM.
# wlan0 belongs to the desktop. The access points run in the network namespace "ap":
#   Sputnik Lab (WPA2, password "correct horse"), Sputnik Lab 3 (WPA3), Cafe Orbit (open)
D=/run/wifi-lab
case $1 in
start)
    for p in hostapd dnsmasq iw; do command -v $p >/dev/null || { echo "needs: pacman -S hostapd dnsmasq iw"; exit 2; }; done
    mkdir -p $D; modprobe mac80211_hwsim radios=4 || exit 1; sleep 1
    ip netns add ap; ip -n ap link set lo up
    i=0; for w in $(ls /sys/class/net | grep -E '^wlan[0-9]+$' | sort -V); do
        [ $i = 0 ] && { echo $w > $D/client; i=1; continue; }
        phy=$(cat /sys/class/net/$w/phy80211/name); nmcli -w 2 device set $w managed no 2>/dev/null; iw phy $phy set netns name ap; echo "$w $phy" > $D/ap$i; i=$((i+1)); done
    conf() { read -r w phy < $D/ap$1; { printf 'interface=%s\nssid=%s\nhw_mode=g\nchannel=%s\nieee80211n=1\nctrl_interface=%s/ctl%s\n' "$w" "$2" "$3" $D $1; cat; } > $D/h$1.conf
        ip -n ap addr add 10.77.$1.1/24 dev $w; ip netns exec ap hostapd -B -P $D/h$1.pid -t -f $D/h$1.log $D/h$1.conf >/dev/null || echo "hostapd $1 failed"
        ip netns exec ap dnsmasq -i $w --bind-interfaces --except-interface=lo -p 0 --dhcp-range=10.77.$1.10,10.77.$1.90,1h -x $D/d$1.pid -l $D/l$1; }
    printf 'wpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nwpa_passphrase=correct horse\n' | conf 1 "Sputnik Lab" 1
    printf 'wpa=2\nwpa_key_mgmt=SAE\nrsn_pairwise=CCMP\nieee80211w=2\nsae_password=correct horse\n' | conf 2 "Sputnik Lab 3" 6
    printf '' | conf 3 "Cafe Orbit" 11
    nmcli radio wifi on; sleep 2; nmcli -f SSID,SECURITY,SIGNAL device wifi list ifname "$(cat $D/client)" --rescan yes ;;
signal) read -r _ phy < $D/ap$2; printf %u $(($3 - 20)) > /sys/kernel/debug/ieee80211/$phy/hwsim/rx_rssi ;;       # received strength of one network in dBm, for example: signal 1 -70
hide) read -r w _ < $D/ap${2:-1}; kill "$(cat $D/h${2:-1}.pid)" ;;
show) ip netns exec ap hostapd -B -P $D/h${2:-1}.pid -t -f $D/h${2:-1}.log $D/h${2:-1}.conf >/dev/null ;;
deauth) ip netns exec ap hostapd_cli -p $D/ctl${2:-1} deauthenticate ff:ff:ff:ff:ff:ff ;;
stop) for p in $D/*.pid; do kill "$(cat $p)" 2>/dev/null; done; sleep 1; ip netns del ap; modprobe -r mac80211_hwsim; rm -rf $D ;;
*) sed -n 2,4p "$0"; exit 2 ;;
esac
