# 2026-12-03 21:14:08 by RouterOS 7.20.7
# software id = <SOFTWARE_ID>
#
# model = RB941-2nD
# serial number = <SERIAL>
/interface bridge
add name=bridge-lan
/interface wireless security-profiles
set [ find default=yes ] supplicant-identity=MikroTik
add authentication-types=wpa2-psk management-protection=allowed mode=\
    dynamic-keys name=LAB-WPA2 supplicant-identity=""
add authentication-types=wpa2-psk mode=dynamic-keys name=HOME \
    supplicant-identity=""
/interface wireless
set [ find default-name=wlan1 ] band=2ghz-b/g/n default-forwarding=no \
    disabled=no frequency=2422 security-profile=HOME ssid=<HOME_SSID>
/ip pool
add name=LAN-POOL ranges=192.168.88.10-192.168.88.100
/ip dhcp-server
add address-pool=LAN-POOL interface=bridge-lan name=DHCP-LAN
/interface bridge port
add bridge=bridge-lan interface=ether2
add bridge=bridge-lan interface=ether3
add bridge=bridge-lan interface=ether4
/interface wireless access-list
add comment="Allow Client" disabled=yes interface=wlan1 mac-address=\
    <CLIENT_MAC>
/ip address
add address=192.168.88.1/24 interface=bridge-lan network=192.168.88.0
/ip dhcp-client
add interface=wlan1
/ip dhcp-server network
add address=192.168.88.0/24 dns-server=192.168.88.1 gateway=192.168.88.1
/ip dns
set allow-remote-requests=yes
/ip firewall filter
add action=accept chain=input connection-state=established,related
add action=drop chain=input in-interface=wlan1
add action=drop chain=input connection-state=invalid
add action=accept chain=forward connection-state=established,related
add action=drop chain=forward connection-state=invalid
add action=drop chain=forward connection-nat-state=!dstnat in-interface=wlan1
/ip firewall nat
add action=masquerade chain=srcnat out-interface=wlan1
/system clock
set time-zone-name=Asia/Makassar
