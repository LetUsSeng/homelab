#!/usr/bin/env bash
set -euo pipefail

# Switch this laptop's home wifi profile between pihole and the router's DNS. NetworkManager
# keeps DNS per connection profile, so other networks (airports, hotels, ...) keep their own
# DHCP DNS.
#   usage: ./scripts/switch-dns.sh <pihole|router|status> [profile]
TARGET="${1:-}"
PROFILE="${2:-Home_Internet}"
PIHOLE_IP="${PIHOLE_IP:-10.0.0.101}"

show_status() {
	nmcli -f ipv4.dns,ipv4.ignore-auto-dns,ipv6.ignore-auto-dns connection show "$PROFILE"
	grep '^nameserver' /etc/resolv.conf || echo "no nameservers in /etc/resolv.conf"
}

# NOTE:
# ipv4.ignore-auto-dns stays "no" for pihole so the router's DHCP DNS (Comcast) is kept after
# it as a fallback. glibc only moves to the next nameserver on a timeout, so pihole answers
# normally. The router's IPv6 RA DNS is ignored: it only got cut by glibc's 3-nameserver
# limit and would otherwise bypass pihole whenever it lands in a slot.
case "$TARGET" in
pihole)
	dns="$PIHOLE_IP"
	ignore_ipv6_dns=yes
	;;
router)
	dns=""
	ignore_ipv6_dns=no
	;;
status) ;;
*)
	echo "usage: $0 <pihole|router|status> [profile]" >&2
	exit 1
	;;
esac

if ! nmcli -t -f NAME connection show | grep -Fxq "$PROFILE"; then
	echo "no NetworkManager profile named '$PROFILE'" >&2
	exit 1
fi

if [[ "$TARGET" == status ]]; then
	show_status
	exit 0
fi

current="$(nmcli -g ipv4.dns,ipv4.ignore-auto-dns,ipv6.ignore-auto-dns connection show "$PROFILE")"
wanted="$(printf '%s\n%s\n%s' "$dns" no "$ignore_ipv6_dns")"

if [[ "$current" == "$wanted" ]]; then
	echo "$PROFILE already uses $TARGET dns, nothing to change"
else
	nmcli connection modify "$PROFILE" \
		ipv4.dns "$dns" \
		ipv4.ignore-auto-dns no \
		ipv6.ignore-auto-dns "$ignore_ipv6_dns"

	# NOTE:
	# Modified settings only take effect on (re)activation, which briefly reconnects wifi.
	# Skip it when the profile isn't active; the settings apply next time it connects.
	if nmcli -t -f NAME connection show --active | grep -Fxq "$PROFILE"; then
		nmcli connection up "$PROFILE"
	fi
fi

show_status
