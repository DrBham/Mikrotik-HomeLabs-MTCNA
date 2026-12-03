# 2026-12-03 15:22:05 by RouterOS 7.21.5
#
/interface bridge
add arp=reply-only comment="HQ LAN" name=bridge-lan
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/interface pppoe-client
add add-default-route=yes disabled=no interface=ether3 name=pppoe-out1 \
    service-name=ISP-PPPOE use-peer-dns=yes user=hq-pppoe
/interface list
add name=MGMT
add name=LAN
add name=WAN
/ip pool
add name=LAN-POOL ranges=192.168.10.10-192.168.10.100
add name=VPN-POOL ranges=10.20.20.10-10.20.20.20
/ppp profile
add local-address=10.20.20.1 name=VPN-PROFILE remote-address=VPN-POOL
/snmp community
set [ find default=yes ] addresses=192.168.56.0/24
/system logging action
add disk-file-name=lab12-log name=disklog target=disk
/user group
add name=noc policy="ssh,read,test,winbox,!local,!telnet,!ftp,!reboot,!write,!\
    policy,!password,!web,!sniff,!sensitive,!api,!romon,!rest-api"
/interface bridge port
add bridge=bridge-lan interface=ether2
add bridge=bridge-lan interface=ether4
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/interface l2tp-server server
set enabled=yes use-ipsec=required
/interface list member
add interface=ether1 list=MGMT
add interface=bridge-lan list=LAN
add interface=ether3 list=WAN
add comment=out1 interface=pppoe-out1 list=WAN
/ip address
add address=192.168.10.1/24 comment=LAN interface=bridge-lan network=\
    192.168.10.0
/ip dhcp-client
add interface=ether1
add add-default-route=no interface=ether3
/ip dhcp-server
add add-arp=yes address-pool=LAN-POOL interface=bridge-lan name=DHCP-LAN
/ip dhcp-server network
add address=192.168.10.0/24 dns-server=192.168.10.1 gateway=192.168.10.1
/ip dns
set allow-remote-requests=yes
/ip firewall address-list
add address=192.168.56.0/24 list=MGMT-HOST
/ip firewall filter
add action=drop chain=input connection-state=invalid
add action=drop chain=forward connection-state=invalid
add action=accept chain=input connection-state=established,related
add action=fasttrack-connection chain=forward comment=FastTrack \
    connection-state=established,related disabled=yes
add action=accept chain=forward comment="Accept established forward" \
    connection-state=established,related
add action=drop chain=forward comment="Drop blocked hosts" src-address-list=\
    BLOCKED
add action=accept chain=forward comment="LAN to WAN" connection-state=new \
    in-interface-list=LAN out-interface-list=WAN
add action=accept chain=forward comment=LAB06-Allow-Branch-to-HQ \
    connection-state=new dst-address=192.168.10.0/24 src-address=\
    192.168.20.0/24
add action=accept chain=forward comment="Allow dst-nat" connection-nat-state=\
    dstnat connection-state=new in-interface-list=WAN
add action=accept chain=forward comment="VPN to LAN" connection-state=new \
    dst-address=192.168.10.0/24 src-address=10.20.20.0/24
add action=drop chain=forward comment="Drop other new forward" \
    connection-state=new
add action=accept chain=input comment=Management connection-state=new \
    src-address-list=MGMT-HOST
add action=accept chain=input protocol=icmp src-address=192.168.10.0/24
add action=accept chain=input comment="Allow LAN DNS (udp)" dst-port=53 \
    in-interface-list=LAN protocol=udp
add action=accept chain=input comment="Allow LAN DNS (tcp)" dst-port=53 \
    in-interface-list=LAN protocol=tcp
add action=drop chain=input comment="Drop other new input" connection-state=\
    new log=yes log-prefix=DROP-IN
/ip firewall nat
add action=accept chain=srcnat comment=LAB06-No-NAT-HQ-to-Branch dst-address=\
    192.168.20.0/24 src-address=192.168.10.0/24
add action=masquerade chain=srcnat out-interface-list=WAN
add action=src-nat chain=srcnat comment="src-nat test" disabled=yes \
    out-interface-list=WAN to-addresses=192.168.100.254
add action=dst-nat chain=dstnat comment="dst-nat test to PC1" disabled=yes \
    dst-address=192.168.100.254 in-interface-list=WAN protocol=icmp \
    to-addresses=192.168.10.100
add action=redirect chain=dstnat comment="Force LAN DNS" dst-port=53 \
    in-interface-list=LAN protocol=udp to-ports=53
/ip route
add disabled=no dst-address=192.168.20.0/24 gateway=192.168.100.253 \
    routing-table=main
add comment="Backup via ISP" disabled=yes distance=10 dst-address=\
    192.168.20.0/24 gateway=192.168.100.1 routing-table=main scope=30 \
    target-scope=10
add comment="Host route to PC2" disabled=yes dst-address=192.168.20.100/32 \
    gateway=192.168.100.1 routing-table=main
/ip service
set ftp disabled=yes
set ssh address=192.168.56.0/24
set telnet disabled=yes
set www address=192.168.56.0/24 disabled=yes
set winbox address=192.168.56.0/24
set api disabled=yes
set api-ssl disabled=yes
/ppp secret
add name=laptop profile=VPN-PROFILE service=l2tp
/snmp
set contact="Lab admin" enabled=yes location="GNS3 HQ"
/system clock
set time-zone-autodetect=no time-zone-name=Asia/Makassar
/system identity
set name=HQ
/system logging
add action=disklog topics=firewall
/system ntp client
set enabled=yes
/system ntp client servers
add address=192.168.100.1
/system scheduler
add interval=1d name=daily-backup on-event=backup-script policy=\
    ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon \
    start-date=2026-11-30 start-time=02:00:00
/system script
add dont-require-permissions=no name=backup-script owner=admin policy=\
    ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon source=\
    "/system backup save name=auto-backup\
    \n/export file=auto-export"
/tool bandwidth-server
set enabled=no
/tool graphing interface
add allow-address=192.168.56.0/24 interface=ether3
/tool mac-server
set allowed-interface-list=MGMT
/tool mac-server mac-winbox
set allowed-interface-list=MGMT
/tool netwatch
add comment="BRANCH LAN" disabled=no down-script=\
    ":log warning \"NETWATCH: BRANCH 192.168.20.1 down\"" host=192.168.20.1 \
    interval=10s test-script="" type=simple up-script=\
    ":log info \"NETWATCH: BRANCH 192.168.20.1 up\""
/tool sniffer
set file-name=lab12 filter-interface=ether3 filter-ip-protocol=icmp
