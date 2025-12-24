#!/system/bin/sh

# === USB MODULE FIX ===
# Replace broken g_android.ko in ramdisk with working one from /system
# This fixes USB freeze issue caused by module version mismatch
busybox cp /system/lib/modules/g_android.ko /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko
# === END USB MODULE FIX ===


flush()
{
  # flush all rules('filter' table)
  iptables -F
  iptables -X
  iptables -Z
  # reset default chain policy('filter' table)
  iptables -P INPUT   ACCEPT
  iptables -P FORWARD ACCEPT
  iptables -P OUTPUT  ACCEPT

#  # flush all rules('mangle' table)
#  iptables -t mangle -F
#  iptables -t mangle -X
#  iptables -t mangle -Z
#  # reset default chain policy('mangle' table)
#  iptables -t mangle -P PREROUTING  ACCEPT
#  iptables -t mangle -P INPUT       ACCEPT
#  iptables -t mangle -P FORWARD     ACCEPT
#  iptables -t mangle -P OUTPUT      ACCEPT
#  iptables -t mangle -P POSTROUTING ACCEPT
}



build()
{
  # default policy
  flush
  iptables -P INPUT   DROP
  iptables -P FORWARD DROP
  iptables -P OUTPUT  DROP

  # logging table
  iptables -N log
  iptables -A log -j LOG

  # loopback table
  iptables -N loopback
  iptables -A loopback -s localhost -d localhost -j ACCEPT
  iptables -A INPUT  -i lo -j loopback
  iptables -A OUTPUT -o lo -j loopback

  # stateful inspection
  iptables -A INPUT -m state --state RELATED,ESTABLISHED -j ACCEPT
  iptables -A INPUT -j log

  # accept application protocol
  iptables -A OUTPUT -j ACCEPT
  iptables -A OUTPUT -j log


#  # disable TCP ECN for Wi-Fi
#  iptables -t mangle -A OUTPUT -o wlan+ -p tcp -j ECN --ecn-tcp-remove
}



disable_log()
{
  iptables -F log
}



enable_log()
{
  disable_log
  iptables -A log -j LOG
}




case "$1" in
-f)
  flush
  ;;

-l)
  disable_log
  ;;

-L)
  enable_log
  ;;

*)
  build 2>/dev/null
  ;;
esac
