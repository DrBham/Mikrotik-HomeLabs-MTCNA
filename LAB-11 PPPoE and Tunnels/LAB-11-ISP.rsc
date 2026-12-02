# 2026-12-03 00:33:19 by RouterOS 7.21.5
#
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/interface list
add name=MGMT
/ip pool
add name=ISP-POOL ranges=192.168.100.10-192.168.100.200
add name=PPPOE-POOL ranges=10.10.10.10-10.10.10.20
/ip dhcp-server
add address-pool=ISP-POOL interface=ether2 name=ISP-DHCP
/ppp profile
add dns-server=192.168.100.1 local-address=10.10.10.1 name=PPPOE-PROFILE \
    remote-address=PPPOE-POOL
/queue simple
add disabled=yes dst=192.168.100.254/32 max-limit=256k/256k name=\
    BRANCH-to-ISP target=192.168.100.253/32
add disabled=yes max-limit=512k/512k name=ALL-CUSTOMERS target=\
    192.168.100.253/32,192.168.100.254/32
add limit-at=128k/128k max-limit=512k/512k name=BRANCH-cir parent=\
    ALL-CUSTOMERS target=192.168.100.253/32
add limit-at=384k/384k max-limit=512k/512k name=HQ-cir parent=ALL-CUSTOMERS \
    target=192.168.100.254/32
/queue type
add kind=pcq name=pcq-up pcq-classifier=src-address pcq-rate=128k
add kind=pcq name=pcq-down pcq-classifier=dst-address pcq-rate=128k
/queue simple
add max-limit=512k/512k name=CUSTOMERS queue=pcq-up/pcq-down target=\
    192.168.100.253/32,192.168.100.254/32
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/interface list member
add interface=ether1 list=MGMT
/interface pppoe-server server
add default-profile=PPPOE-PROFILE disabled=no interface=ether2 \
    one-session-per-host=yes service-name=ISP-PPPOE
/ip address
add address=192.168.100.1/24 interface=ether2 network=192.168.100.0
/ip dhcp-client
add interface=ether1
/ip dhcp-server lease
add address=192.168.100.254 client-id=1:8:0:27:fd:dc:5f comment=\
    "HQ WAN reserved" mac-address=08:00:27:FD:DC:5F server=ISP-DHCP
/ip dhcp-server network
add address=192.168.100.0/24 dns-server=192.168.100.1 gateway=192.168.100.1
/ip dns
set allow-remote-requests=yes
/ip dns static
add address=192.168.100.1 comment="DNS test record" name=isp.lab type=A
/ip route
add comment="To BRANCH LAN" disabled=no dst-address=192.168.20.0/24 gateway=\
    192.168.100.253 routing-table=main
/ip service
set ftp disabled=yes
set ssh address=192.168.56.0/24
set telnet disabled=yes
set www disabled=yes
set winbox address=192.168.56.0/24
set api disabled=yes
set api-ssl disabled=yes
/ppp secret
add name=hq-pppoe profile=PPPOE-PROFILE service=pppoe
/system clock
set time-zone-autodetect=no time-zone-name=Asia/Makassar
/system identity
set name=ISP
/system ntp server
set enabled=yes use-local-clock=yes
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=MGMT
/tool mac-server mac-winbox
set allowed-interface-list=MGMT
