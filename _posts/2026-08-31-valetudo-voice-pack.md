---
title: 在Valetudo上使用米家原厂语音包
date: 2026-08-31 20:25:00 +0200
categories: [经验分享, 智能家居]
tags: [smart-home, home-assistant, valetudo, robot-vacuum, roborock, xiaomi, voice-pack, firmware, mqtt]
image:
  path: assets/images/2026-08-31-roborock-s5.jpg
---

本篇涵盖了从安装到折腾的全过程记录，如只需语音包文件可直接跳转到相应标题。

## 安装Valetudo

暑期即将结束（悲。。。），今天想着在重新忙碌起来之前梳理一下家里[Home Assistant](https://www.home-assistant.io)的配置，无意中发现了[Valetudo](https://valetudo.cloud)这个项目。简单来讲，这个项目针对许多品牌的扫地机器人提供了修改版的固件镜像，在保留正常清洁/地图功能的情况下切断与厂商云端的连接，并以一套完全本地化的操作接口（Web管理界面、MQTT）代替。好巧不巧——家里服役了无数年的，背靠米家生态的[石头扫地机器人S5](https://valetudo.cloud/pages/general/supported-robots/#roborock-s5)竟然有这个项目的支持，而且属于非常容易安装Valetudo的型号。

安装过程因型号而异，此处不再赘述。石头S5的Valetudo安装流程大致如下：

- 在[DustBuilder](https://builder.dontvacuum.me)上请求自己扫地机器人的修改版固件，等待大约十分钟，固件和SSH密钥（如选择让DustBuilder生成密钥对而非自己提供公钥）将通过邮件发送。镜像上已经预装好了Valetudo。
- 在充电时操作：按住回充键的同时，按一下WiFi重置键，将扫地机器人重置为彻底出厂状态。注意，这个状态比普通WiFi重置更深度，除数据擦除之外还会恢复到最初的出厂固件版本。石头S5的参考来源于[Dustcloud提供的重置指引](https://github.com/dgiese/dustcloud/wiki/Xiaomi-Vacuum-Robots-Factory-Reset)。
- 使用[valetudo-helper-miioota](https://github.com/Hypfer/valetudo-helper-miioota)，连接扫地机器人的初始化WiFi热点，利用其本地OTA渠道上传修改过的固件镜像并等待安装
- 机器人重启后，热点会再次开启，这次可以访问`192.168.8.1`进入Valetudo的设置界面配置WiFi。输入WiFi SSID和密码过后，机器人将连接到WiFi，后续可通过局域网地址连接并进行下一步配置。MQTT的具体配置可参考其他资料，本文将省略。通过MQTT连接后，Valetudo会向Home Assistant发送元数据，自动配置实体。

## 初体验

![Valetudo初始界面](../assets/images/2026-08-31-welcome-to-valetudo.jpeg)

![Valetudo MQTT配置界面](../assets/images/2026-08-31-valetudo-mqtt.jpeg)

![Home Assistant中的Valetudo显示](../assets/images/2026-08-31-home-assistant-valetudo.jpeg)

进入Valetudo后，可以配置MQTT连接Home Assistant，官方也提供了一个[Lovelace卡片](https://github.com/Hypfer/lovelace-valetudo-map-card)供查看地图。Valetudo基本暴露了所有之前米家App可以操控的功能，全部都可以从Home Assistant直接访问，也侧面证明了机器人已经内置足够的资源来本地处理地图生成等貌似需要云端依赖的任务。之前使用米家App时常被两个问题困扰：第一是因为国行锁区，购买的石头S5只能绑定大陆地区米家使用，在海外虽然可以连接，但是界面操作延迟极高且不稳定。第二则是原厂固件的地图只能从米家云端API提取（使用[Xiaomi Cloud Map Extractor](https://github.com/PiotrMachowski/home-Assistant-custom-components-Xiaomi-Cloud-Map-Extractor)），而米家并没有官方授权第三方访问，导致登录由于种种原因时常失效，地图拉取失败。这次剔除所有的云端依赖后，这两个问题得到了根本上的解决。

需要注意的是，Valetudo的项目立场非常鲜明，将自身定义为一个纯粹，开源且不将就的小众项目，可以前往官网参考项目作者的见解。也正是因为其追求纯粹的哲学，配置好Valetudo后，将无法再连接依赖云端的米家App。如需恢复，需要重复重置步骤，恢复原厂固件并抹除Valetudo的更改版固件并重新配对。

但是！

之前使用米家App时有一点还是比较怀念的，就是可以给机器人选择趣味语音包，在它工作时增添几分温度。Valetudo界面虽开放了此选项，但是并不提供语音包的自动下载，米家当然也没有公开语音包文件的下载链接，只能通过App操作。经过一番折腾后，获取到了语音包文件和所需的配置。

## 获取过程

如果你想自行抓取数据，可以参考以下步骤，也可以直接继续向下，直接下载语音包和配置参数。

![HTTP Toolkit抓包示例](../assets/images/2026-08-31-http-toolkit-intercept.jpeg)

1. 准备一台root过的安卓机和一个抓包工具。我没有深度探索其他方案，根据HTTP Toolkit的一片[自荐文章](https://httptoolkit.com/blog/android-14-install-system-ca-certificate/)选择了这个工具。或许亦可以使用[mitmproxy](https://www.mitmproxy.org)并手动安装系统证书。
2. 给扫地机器人恢复原厂固件，重新在米家App中绑定并导航至语音包配置界面。全程观察抓包日志，锁定类似`https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/info.en?time=1788198895673`的请求URL。该请求会返回一个JSON，里面包含了所有可用语音包文件（文件名扩展为pkg）的下载链接。
3. 为快速下载所有语音包的pkg文件，我编写了以下Python脚本：

```python
import httpx

url = "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/info.en?time=1788198895673"

resp = httpx.get(url)

print(resp.text)

for voice in resp.json()["voice_list"]:
    try:
        voice_pkg_url: str = voice["voice_pkg_url"]
        voice_md5_hash = voice["voice_pkg_md5"]
        resp = httpx.get(voice_pkg_url, timeout=45)
        filename = voice_pkg_url.split("/")[-1]
        with open(filename, "wb") as voice_file:
            voice_file.write(resp.read())
        print(f"Downloaded {voice["voice_title"]} as {filename}")
    except KeyError:
        print(f"{voice["voice_title"]} is not downloadable, skipping")
```

如后续API有变更，URL发生改变，直接修改该脚本即可。脚本将自动将所有可下载的语音包下载到工作目录。


<details>
<summary>示例输出</summary>
<pre>
<code>
{
    "voice_pkg_version": 135,
    "voice_push_pic":"https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/banner.png",
    "voice_list": [
        {
            "voice_id":1,
            "version":1,
            "applicable":["prc", "tw", "us", "de"],
            "lang":"prc",
            "default":"prc",
            "voice_pri": 1,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/biaozhun.png",
            "voice_title": "标准普通话版",
            "voice_sub_title": "经典女声",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_dalu.wav"
        },
        {
            "voice_id":2,
            "version":1,
            "applicable":["tw", "prc", "us", "de"],
            "lang":"tw",
            "default":"tw",
            "voice_pri": 2,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/tw.png",
            "voice_title": "臺灣普通話版",
            "voice_sub_title": "臺灣甜美女聲",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_tw.wav"
        },
        {
            "voice_id":3,
            "version":1,
            "applicable":["prc", "tw", "us", "de", "kr", "ru", "jp"],
            "lang":"en",
            "default":"en",
            "voice_pri": 3,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/en.png",
            "voice_title": "English",
            "voice_sub_title": "female voice",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_eng.wav"
        },
        {
            "voice_id":101,
            "version":5,
            "applicable":["kr"],
            "lang":"ko",
            "voice_pri": 101,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/ko.jpg",
            "voice_title": "한국어 버전",
            "voice_sub_title": "여자 목소리",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/ko.pkg",
            "voice_pkg_md5": "085d5e136df5828cfbd2c913db348769",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_ko.wav"
        },
        {
            "voice_id":102,
            "version":5,
            "applicable":["ru"],
            "lang":"ru",
            "voice_pri": 102,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/ru.png",
            "voice_title": "Pусский язык",
            "voice_sub_title": "Pусский язык",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/ru.pkg",
            "voice_pkg_md5": "12bd0720b3d15345cf903d0c47fdb143",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_ru.wav"
        },
        {
            "voice_id":103,
            "version":5,
            "applicable":["de"],
            "lang":"de",
            "voice_pri": 103,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/de.jpg",
            "voice_title": "Deutsch",
            "voice_sub_title": "Deutsch",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/de.pkg",
            "voice_pkg_md5": "fc7f97660d9b2f317fffcd82a24f119b",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_de.wav"
        },
        {
            "voice_id":104,
            "version":5,
            "applicable":["de"],
            "lang":"es",
            "voice_pri": 104,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/es.jpg",
            "voice_title": "Español",
            "voice_sub_title": "Español",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/es.pkg",
            "voice_pkg_md5": "221400db0324d8282ec0f885800ddade",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_es.wav"
        },
        {
            "voice_id":105,
            "version":5,
            "applicable":["de"],
            "lang":"fr",
            "voice_pri": 105,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/fr.jpg",
            "voice_title": "Français",
            "voice_sub_title": "Français",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/fr.pkg",
            "voice_pkg_md5": "396096a7307dce54eb30ee39d936f79b",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_fr.wav"
        },
        {
            "voice_id":106,
            "version":5,
            "applicable":["de"],
            "lang":"it",
            "voice_pri": 106,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/it.jpg",
            "voice_title": "Italiano",
            "voice_sub_title": "Italiano",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/it.pkg",
            "voice_pkg_md5": "accf29c3ba034232863e8c41d322617f",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_it.wav"
        },
        {
            "voice_id":107,
            "version":5,
            "applicable":[""],
            "applicable_bom":["A.03.0029"],
            "lang":"zhit",
            "voice_pri": 2000,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/milan.jpg",
            "voice_title": "国际米兰版",
            "voice_sub_title": "国际米兰球星语音",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/zhit.pkg",
            "voice_pkg_md5": "a57e2f8864e7009a7f286d7d64aaaf2d",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_milan.wav"
        },
        {
            "voice_id":108,
            "version":5,
            "applicable":["jp"],
            "lang":"ja",
            "voice_pri": 108,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/ja.png",
            "voice_title": "日本語",
            "voice_sub_title": "標準女子の声",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/ja.pkg",
            "voice_pkg_md5": "3d5d874f6f8777658b812fe194aa042c",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_ja.wav"
        },
        {
            "voice_id":109,
            "version":1,
            "applicable":["ru"],
            "lang":"uk",
            "voice_pri": 109,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/uk.png",
            "voice_title": "УКРАЇНА",
            "voice_sub_title": "Українська",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/uk.pkg",
            "voice_pkg_md5": "f488bb28fc29938e4cfdf5644572e06a",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_uk.wav"
        },
        {
            "voice_id":1011,
            "version":5,
            "applicable":["prc"],
            "voice_pri": 1011,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/feichuan.png",
            "voice_title": "宇宙战舰版",
            "voice_sub_title": "绝尘战舰，万无一失",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/feichuan.pkg",
            "voice_pkg_md5": "9aadb21dbaf2afcc2d5a0b905358d240",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_feichuan.wav"
        },
        {
            "voice_id":1010,
            "version":5,
            "applicable":["prc"],
            "voice_pri": 1010,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/war.png",
            "voice_title": "特种兵版",
            "voice_sub_title": "你的清洁特种兵已到位！",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/war.pkg",
            "voice_pkg_md5": "b4164cd9e5a40e0d632c9e0bf8a22a0e",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_war.wav"
        },
        {
            "voice_id":1009,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1009,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/xiaoyu.png",
            "voice_title": "僵小鱼版",
            "voice_sub_title": "懵懂呆萌的僵小鱼来啦",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/xiaoyu.pkg",
            "voice_pkg_md5": "60387dc29dbe6045d30c3d937a6cc4de",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_xiaoyu.wav"
        },
        {
            "voice_id":1008,
            "version":5,
            "applicable":["prc"],
            "voice_pri": 1008,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/minnan.png",
            "voice_title": "闽南语版",
            "voice_sub_title": "闽南语",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/minnan.pkg",
            "voice_pkg_md5": "72e29814f4259fa722064f48e35566ee",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_minnan.wav"
        },
        {
            "voice_id":1007,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1007,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/daji.png",
            "voice_title": "妲己版",
            "voice_sub_title": "来和妲己玩耍吧",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/daji.pkg",
            "voice_pkg_md5": "7b3c14975cbf1da8901c54d5002197f8",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_daji.wav"
        },
        {
            "voice_id":1006,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1006,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/mengmei.png",
            "voice_title": "萌妹子版",
            "voice_sub_title": "宝宝开始清扫喽~",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/cutegirl.pkg",
            "voice_pkg_md5": "e05cf98b58839c18df54303b0fd227cc",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_mengmei.wav"
        },
        {
            "voice_id":1005,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1005,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/transformer.png",
            "voice_title": "机器人版",
            "voice_sub_title": "重金属音",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/transformer.pkg",
            "voice_pkg_md5": "87e9dc522e0bc60d29913302b23cac37",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/transformer_pre_listen.wav"
        },
        {
            "voice_id":1004,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1004,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/ertong.png",
            "voice_title": "动漫儿童版",
            "voice_sub_title": "吼吼吼，我要开始扫地喽~",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/labixiaoxin.pkg",
            "voice_pkg_md5": "a89b5c839098745a7e7444b7e3c78b70",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_xiaoxin.wav"
        },
        {
            "voice_id":1003,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1003,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/pinifei.png",
            "voice_title": "后宫嫔妃版",
            "voice_sub_title": "本宫例行巡视时间到~",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/concubine.pkg",
            "voice_pkg_md5": "ce27c633b994d99ba9cef2b2632bb6e9",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_hougong.wav"
        },
        {
            "voice_id":1002,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1002,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/boyinyuan.png",
            "voice_title": "播音员版",
            "voice_sub_title": "标准男声",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/coolman.pkg",
            "voice_pkg_md5": "003360648a8ec7b3542ede16f779b154",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_boyinyuan.wav"
        },
        {
            "voice_id":1001,
            "version":5,
            "applicable":["prc", "tw", "us", "de"],
            "voice_pri": 1001,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/yueyu.png",
            "voice_title": "粤语版",
            "voice_sub_title": "你今日扫佐地未呀？",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/cantonese.pkg",
            "voice_pkg_md5": "b8538275df9b43a942a32ed7468630d2",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_llisten_yueyu.wav"
        },
        {
            "voice_id":1000,
            "version":5,
            "applicable":["tw"],
            "voice_pri": 1000,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/tw_tw.png",
            "voice_title": "臺灣臺語版",
            "voice_sub_title": "臺語嘛也通",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package3/taiwanese.pkg",
            "voice_pkg_md5": "72e29814f4259fa722064f48e35566ee",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_taiwanese.wav"
        },
        {
            "voice_id":3001,
            "version":1,
            "applicable":["prc"],
            "voice_pri": 0,
            "bg_pic": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pic/xiaozhan.png",
            "voice_title": "肖战语音包精华版",
            "voice_sub_title": "每一步都全力以赴",
            "voice_pkg_url": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/package/rubys_xiaozhan.pkg",
            "voice_pkg_md5": "39a45001b89c4e3b4616b610d3e48348",
            "voice_pre_listen": "https://cnbj2.fds.api.xiaomi.com/rubys/app/voice-pkg/pre_listen/pre_listen_xiaozhan.wav"
        }
    ]
}

标准普通话版 is not downloadable, skipping
臺灣普通話版 is not downloadable, skipping
English is not downloadable, skipping
Downloaded 한국어 버전 as ko.pkg
Downloaded Pусский язык as ru.pkg
Downloaded Deutsch as de.pkg
Downloaded Español as es.pkg
Downloaded Français as fr.pkg
Downloaded Italiano as it.pkg
Downloaded 国际米兰版 as zhit.pkg
Downloaded 日本語 as ja.pkg
Downloaded УКРАЇНА as uk.pkg
Downloaded 宇宙战舰版 as feichuan.pkg
Downloaded 特种兵版 as war.pkg
Downloaded 僵小鱼版 as xiaoyu.pkg
Downloaded 闽南语版 as minnan.pkg
Downloaded 妲己版 as daji.pkg
Downloaded 萌妹子版 as cutegirl.pkg
Downloaded 机器人版 as transformer.pkg
Downloaded 动漫儿童版 as labixiaoxin.pkg
Downloaded 后宫嫔妃版 as concubine.pkg
Downloaded 播音员版 as coolman.pkg
Downloaded 粤语版 as cantonese.pkg
Downloaded 臺灣臺語版 as taiwanese.pkg
Downloaded 肖战语音包精华版 as rubys_xiaozhan.pkg
</code>
</pre>
</details>

## 语音包下载

以下文件为示例输出中pkg文件链接的一比一镜像，未做任何改变。

| 语音包名称 | 下载链接 | MD5哈希值 |
| ---------- | -------- | --------- ||
| 한국어 버전      | <https://files.catbox.moe/ta5jel.pkg> | `085d5e136df5828cfbd2c913db348769` |
| Pусский язык     | <https://files.catbox.moe/gbh8t5.pkg> | `12bd0720b3d15345cf903d0c47fdb143` |
| Deutsch          | <https://files.catbox.moe/309mir.pkg> | `fc7f97660d9b2f317fffcd82a24f119b` |
| Español          | <https://files.catbox.moe/9e0lpg.pkg> | `221400db0324d8282ec0f885800ddade` |
| Français         | <https://files.catbox.moe/511pna.pkg> | `396096a7307dce54eb30ee39d936f79b` |
| Italiano         | <https://files.catbox.moe/s3hql1.pkg> | `accf29c3ba034232863e8c41d322617f` |
| 国际米兰版       | <https://files.catbox.moe/5th8tc.pkg> | `a57e2f8864e7009a7f286d7d64aaaf2d` |
| 日本語           | <https://files.catbox.moe/khrnmu.pkg> | `3d5d874f6f8777658b812fe194aa042c` |
| УКРАЇНА          | <https://files.catbox.moe/jfahen.pkg> | `f488bb28fc29938e4cfdf5644572e06a` |
| 宇宙战舰版       | <https://files.catbox.moe/w4m8kb.pkg> | `9aadb21dbaf2afcc2d5a0b905358d240` |
| 特种兵版         | <https://files.catbox.moe/8fwepm.pkg> | `b4164cd9e5a40e0d632c9e0bf8a22a0e` |
| 僵小鱼版         | <https://files.catbox.moe/hxu1q7.pkg> | `60387dc29dbe6045d30c3d937a6cc4de` |
| 闽南语版         | <https://files.catbox.moe/3a97g3.pkg> | `72e29814f4259fa722064f48e35566ee` |
| 妲己版           | <https://files.catbox.moe/mvs0gl.pkg> | `7b3c14975cbf1da8901c54d5002197f8` |
| 萌妹子版         | <https://files.catbox.moe/uaib8l.pkg> | `e05cf98b58839c18df54303b0fd227cc` |
| 机器人版         | <https://files.catbox.moe/esomcs.pkg> | `87e9dc522e0bc60d29913302b23cac37` |
| 动漫儿童版       | <https://files.catbox.moe/x6nc1w.pkg> | `a89b5c839098745a7e7444b7e3c78b70` |
| 后宫嫔妃版       | <https://files.catbox.moe/bbuv32.pkg> | `ce27c633b994d99ba9cef2b2632bb6e9` |
| 播音员版         | <https://files.catbox.moe/l9fpy2.pkg> | `003360648a8ec7b3542ede16f779b154` |
| 粤语版           | <https://files.catbox.moe/7kym1j.pkg> | `b8538275df9b43a942a32ed7468630d2` |
| 臺灣臺語版       | <https://files.catbox.moe/3a97g3.pkg> | `72e29814f4259fa722064f48e35566ee` |
| 肖战语音包精华版 | <https://files.catbox.moe/22osly.pkg> | `39a45001b89c4e3b4616b610d3e48348` |

Catbox的文件貌似改成了两年后过期。如链接失效，欢迎邮箱联系。

## 安装语音包

打开侧边栏，前往`Options → Robot → Misc → System Options`可找到语音包管理界面。

![System Options位置](../assets/images/2026-08-31-options-robot-misc-system.jpeg)
*System Options藏的还是有点深的。。。*

直接将Catbox的链接粘贴进Valetudo可能无法安装，自定义固件上貌似并没有完整的HTTPS（CA证书）支持。目前可行的方案是先行在本地电脑上下载pkg文件，随后启动临时HTTP服务器，并通过局域网IP链接下载。启动HTTP服务器有很多种方式，可以使用VSCode上的[Live Server](https://marketplace.visualstudio.com/items?itemName=ritwickdey.LiveServer)扩展，或如果安装了Python，也可以直接运行`python3 -m http.server`快速调用内置的HTTP服务器共享工作目录。对于自定义语音包，`Language Code`栏保留`VA`或留空即可。

![语音包上传示例](../assets/images/2026-08-31-voice-pack.jpg)

**注意**：在Valetudo 2026.02.0的版本下，更改语音包后，需通过其他工具（例如[python-miio](https://python-miio.readthedocs.io/en/latest/device_docs/vacuum.html)）恢复除英文外的出厂语音包。在[相关源码文件](https://github.com/Hypfer/Valetudo/blob/master/backend/lib/robots/roborock/capabilities/RoborockVoicePackManagementCapability.js#L48)中，作者轻描淡写留下了这样一段：

```javascript
    async downloadVoicePack(options) {
        const payload = {};

        //There are more default packs, but who needs anything apart from the english language?
        if (options.language === "en") {
            payload.sid = 3;
            payload.default = "en";
        } else {
            payload.url = options.url;
            payload.md5 = options.hash; //Roborock doesn't validate this if it's missing
            payload.sid = 10000; //We'll define this id as the one custom slot voicepack id
        }

        await this.robot.sendCommand("dnld_install_sound", payload);
    }
```

其实也由此可见，Valetudo是一个非常不寻常的项目。软件的质量无可厚非——这是9.6k人用一个个星标证明的事实。如果你能接受作者的偏执，不妨择日下载一试。😛
