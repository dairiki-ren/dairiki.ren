---
title: Bose SoundTouch实现跨VLAN使用AirPlay
date: 2026-11-14 23:30:00 +0100
categories: [经验分享, 智能家居]
tags: [smart-home, home-assistant, networking, home-networking, vlan, airplay, bose, soundtouch, audio]
image:
  path: assets/images/2026-11-14-soundtouch.jpg
---

最近曝出的CVE越来越多，如同雨后春笋一样，每周都有大新闻。为了让拥有许多智能家居设备的自己踏实一点... 呃，为了解决自己闲得慌的问题，今天重构了一下家庭网络，给家里的两台小米AX3000T刷上了OpenWrt，也终于给IoT设备划出了一个独立的VLAN和WiFi ESS。在把家里的Bose SoundTouch连接到IoT网络时，发现了一个问题：手机在主网段，音响在IoT网段，手机上AirPlay根本搜不到音响。

于是。。。研究了一个夜晚，总结出了一些血与泪的教训。。。

## 环境条件

本文部分方法可能适用别的品牌，但主要针对Bose SoundTouch的固件和该固件的特殊性提供一些思路。使用的音响为Bose SoundTouch 20，目前官方已经停止对该音响的软件维护和服务支持，但是有一个社区项目正在研究替代方案，稍后详述。两个网段由不同的WiFi ESS接入：

- 连接`WiFi_Main`接入主网段`192.168.0.1/24`
- 连接`WiFi_IoT`接入IoT网段`192.168.1.1/24`

目标是在阻断IoT网段公网访问的前提下，保证在主网段的手机可以正常将音乐通过AirPlay投送到IoT网段的SoundTouch。

以下假定：

- 手机的IP地址为`192.168.0.2`
- SoundTouch的IP地址为`192.168.1.2`
- 路由器IP地址为`192.168.0.1`和`192.168.1.1`
- 防火墙放行`主网段→IoT网段`的连接（IoT网段不需要主动连接主网段的权限，无需配置反方向规则，见[第四小节](#4-允许airplay端口连接主网段)）

## 解决步骤

### 1. 获取音响的SSH访问权限（可选）

这一步严格来讲并不需要，但是稍后更改音响防火墙的前置条件。开启SSH的方法比较多，可浏览下方的参考文献。本人这里直接使用了[SoundTouch Reborn](https://st-reborn.de)的内置SSH开启功能，也就是前文提到的社区替代方案。这个和[Valetudo]({% post_url 2026-08-31-valetudo-voice-pack %})有一些异曲同工之妙，都是在官方固件的基础上运行附加服务，实现更多功能。这个项目是专门针对SoundTouch系列开发的，力图于在产品周期结束后恢复尽可能多的在线体验。

![](assets/images/2026-11-14-st-reborn-ssh-enable.jpg)
*SoundTouch Reborn的设置界面*

根据官网和安装程序的指引安装好程序之后，前往`Speaker Settings→Status & Info`启用SSH。连接时使用的SSH命令可能需要增加一个选项，确认使用较旧的加密模式：

```shell
ssh -oHostKeyAlgorithms=+ssh-rsa root@192.168.1.2
```

root账户没有密码，如果一切正常，则会正常进入shell：

```
eth0      Link encap:Ethernet  HWaddr xx:xx:xx:xx:xx:xx  
lo        Link encap:Local Loopback  
          inet addr:127.0.0.1  Mask:255.0.0.0
usb0      Link encap:Ethernet  HWaddr xx:xx:xx:xx:xx:xx  
          inet addr:203.0.113.1  Bcast:0.0.0.0  Mask:255.255.255.252
wlan0     Link encap:Ethernet  HWaddr xx:xx:xx:xx:xx:xx  
          inet addr:192.168.1.2  Bcast:192.168.1.255  Mask:255.255.255.0
wlan1     Link encap:Ethernet  HWaddr xx:xx:xx:xx:xx:xx  

Sun Nov 15 00:13:33 CET 2026

Device name: "sound touch 20"
Country GB, Region GB
root@spotty:~# 
```

参考：

- <https://github.com/bosefirmware/SoundTouch-libshelbourne/blob/main/docs/remote_access.md>
- <https://dere.la/posts/bose-soundtouch-cross-vlan/>

### 2. 更改音响防火墙规则（可选）

默认情况下，音响会在防火墙的`INPUT`链阻断所有不是来自当前网段的连接。如果不想过多更改固件，可以跳过本步骤并在路由器上部署相应的`srcnat`规则，让路由器使用其在IoT网段的IP（`192.168.1.1`）访问音响。为了保证IoT网段防火墙尽可能保证干净的配置，下面介绍另一种方法。

登录SSH，经过一番研究后发现，位于`/etc/init.d/Firewalls/update_iptables`的脚本负责防火墙规则的管理。脚本中包含这一段代码：

```shell
# Until this point all we've specified are packets to explicitly
# allow through (-j ACCEPT). The final step is to drop packets
# which don't match the accept criteria.
#                   
# We must be careful however, since we only drop packets on the
# inbound interfaces given on the command line. This meanns we
# must explicitly drop thse packets, while setting the default
# policy to allow packets (-P INPUT ACCEPT).
echo -A INPUT -i $IFACE -j DROP
```

由于根分区默认为只读挂载，想要更改文件，需要先将根目录以读写方式挂载：

```shell
mount -o remount,rw /
```

之后使用`vi`打开文件，输入`/DROP`查找DROP相关字样。找到这段后，将这行注释掉：

```shell
# Until this point all we've specified are packets to explicitly
# allow through (-j ACCEPT). The final step is to drop packets
# which don't match the accept criteria.
#                   
# We must be careful however, since we only drop packets on the
# inbound interfaces given on the command line. This meanns we
# must explicitly drop thse packets, while setting the default
# policy to allow packets (-P INPUT ACCEPT).
# echo -A INPUT -i $IFACE -j DROP
```

随后`:wq`保存文件，并通过SoundTouch Reborn的安装程序重启音响。重启后，测试能否从主网段直接ping通音响的IP地址。如果得到正常回复，则表明变更成功。未更改固件的SoundTouch是无法从别的网段被ping的。

呃，如果实在不想折腾，可以参考该条MikroTik防火墙规则：

```
;;; smartnet: srcnat
chain=srcnat action=src-nat to-addresses=192.168.1.1 dst-address=192.168.1.2 out-interface=smartnet-bridge log=no log-prefix=""
```

### 3. 配置mDNS转发

该步骤各个路由器的配置方法不一，需自行查阅资料。本人使用MikroTik路由器，需在`IP→DNS`中将两个VLAN的桥接接口添加到`mDNS Repeater Interfaces`列表中，如图：

![Mikrotik配置页面截图](assets/images/2026-11-14-mikrotik-mdns.jpg)

### 4. 允许AirPlay端口连接主网段

> 2026-12-11注：本小节的操作可能并非必须。经过简单测试后，发现貌似并不需要允许IoT网段到主网段的连接，也可以正常使用AirPlay。建议经过测试后再斟酌实现本小节的配置。
{:.prompt-info}

AirPlay协议的部分连接是由音响发起，连接到手机的。本人路由器配置了IoT网段默认无法连接主网段设备，所以需要为此调整防火墙规则。苹果的官方文档记录了所有AirPlay理论上会用到的端口，但是实测下来，基本上只需要允许从IoT网段到主网段目标端口为`3689/TCP`的连接，即可让AirPlay正常工作。为了加强隔离，也可以只对音响匹配这台规则。以下为本人MikroTik配置，供参考：

;;; smartnet: allow airplay
chain=forward action=accept protocol=tcp src-address=192.168.1.2 dst-address=192.168.0.0/24 in-interface=smartnet-bridge dst-port=3689 log=no log-prefix=""

参考：

- <https://support.apple.com/en-us/103229>（页面上搜索`AirPlay`字样）

## 总结

唯一的美中不足，同一个音响可能会在AirPlay列表中出现两次，而且貌似只有其中一个可以用：

![AirPlay输出选择列表中，音响名出现了两次](assets/images/2026-11-14-airplay-outputs-duplicate.jpg)

手机上并没有这个问题，也可能是笔记本临时出bug了。。。本人再观察一段时间，看看有没有办法解决，也欢迎读者分享经验。

没什么好总结的了，配置好了，用音响放首喜欢听的音乐，早点睡吧... 同情天下折腾人喵...
