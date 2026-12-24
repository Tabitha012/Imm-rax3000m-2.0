#!/bin/bash
# ============================================================
# RAX3000M (ImmortalWrt) 定制脚本
# 用法: bash diy2.sh [LAN_IP]
#   LAN_IP 默认 192.168.1.23，也可由 workflow 输入覆盖
#
# 功能:
#   1. 修改默认 LAN IP
#   2. 添加第三方软件源 (kenzok8 / small)
#   3. 拉取额外插件 (luci-app-taskplan)
#   4. 首次开机自动配置: WiFi 分频/加密/功率、BBR 加速
# ============================================================

set -e

LAN_IP="${1:-192.168.1.23}"
WIFI_KEY="12345678"          # ← WiFi 密码，刷机后请自行修改
SSID_2G="immortalwrt2.4"
SSID_5G="immortalwrt5.0"

echo "=========================================="
echo " LAN IP : ${LAN_IP}"
echo " WiFi   : ${SSID_2G} / ${SSID_5G}"
echo "=========================================="

# ---------- 1. 修改默认 LAN IP ----------
sed -i "s/192.168\.[0-9]\{1,3\}\.[0-9]\{1,3\}/${LAN_IP}/g" package/base-files/files/bin/config_generate
echo "✅ 默认 LAN IP 已改为 ${LAN_IP}"

# ---------- 2. 添加第三方软件源 ----------
echo "正在添加第三方插件源..."
if ! grep -q "kenzo" feeds.conf.default; then
    echo 'src-git kenzo https://github.com/kenzok8/openwrt-packages' >> feeds.conf.default
    echo "✅ 已添加 kenzo 源"
else
    echo "⚠️ kenzo 源已存在，跳过"
fi

if ! grep -q "small" feeds.conf.default; then
    echo 'src-git small https://github.com/kenzok8/small' >> feeds.conf.default
    echo "✅ 已添加 small 源"
else
    echo "⚠️ small 源已存在，跳过"
fi

# ---------- 3. 更新 feeds ----------
echo "正在更新 feeds..."
./scripts/feeds update -a
./scripts/feeds install -a
echo "✅ feeds 更新完成"

# ---------- 4. 拉取额外插件 ----------
git clone --depth=1 https://github.com/sirpdboy/luci-app-taskplan.git package/luci-app-taskplan \
    || echo "⚠️ luci-app-taskplan 拉取失败，跳过"

# ---------- 5. 首次开机初始化脚本 ----------
mkdir -p package/base-files/files/etc/uci-defaults
cat << EOF > package/base-files/files/etc/uci-defaults/99-custom-settings
#!/bin/sh

# 1. Dnsmasq 恢复默认端口
uci set dhcp.@dnsmasq[0].port='53'
uci commit dhcp

# 2. WiFi 基础配置（功率、频宽、国家码）
uci set wireless.radio0.disabled='0'
uci set wireless.radio0.country='AU'
uci set wireless.radio0.htmode='HE40'
uci set wireless.radio0.txpower='27'

uci set wireless.radio1.disabled='0'
uci set wireless.radio1.country='AU'
uci set wireless.radio1.htmode='HE160'
uci set wireless.radio1.txpower='22'

# 3. 重建 2.4G / 5G 接口（SSID 明确分开、强制加密）
uci delete wireless.@wifi-iface[0] 2>/dev/null
uci delete wireless.@wifi-iface[1] 2>/dev/null

uci add wireless wifi-iface
uci set wireless.@wifi-iface[-1].device='radio0'
uci set wireless.@wifi-iface[-1].mode='ap'
uci set wireless.@wifi-iface[-1].ssid='${SSID_2G}'
uci set wireless.@wifi-iface[-1].encryption='psk2'
uci set wireless.@wifi-iface[-1].key='${WIFI_KEY}'
uci set wireless.@wifi-iface[-1].network='lan'
uci set wireless.@wifi-iface[-1].isolate='0'

uci add wireless wifi-iface
uci set wireless.@wifi-iface[-1].device='radio1'
uci set wireless.@wifi-iface[-1].mode='ap'
uci set wireless.@wifi-iface[-1].ssid='${SSID_5G}'
uci set wireless.@wifi-iface[-1].encryption='psk2'
uci set wireless.@wifi-iface[-1].key='${WIFI_KEY}'
uci set wireless.@wifi-iface[-1].network='lan'
uci set wireless.@wifi-iface[-1].isolate='0'

# 4. 无线稳定性增强
uci set wireless.radio0.rssi_threshold='-85'
uci set wireless.radio1.rssi_threshold='-85'
uci set wireless.radio0.disassoc_low_ack='0'
uci set wireless.radio1.disassoc_low_ack='0'
uci set wireless.radio0.powersave='0'
uci set wireless.radio1.powersave='0'
uci set wireless.radio0.basic_rate=''
uci set wireless.radio1.basic_rate=''
uci set wireless.radio0.supported_rates=''
uci set wireless.radio1.supported_rates=''

uci commit wireless

# 5. BBR 加速
echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
sysctl -p

# 6. 自毁
rm -f /etc/uci-defaults/99-custom-settings
exit 0
EOF

echo "=========================================="
echo "   diy2.sh 执行完毕！"
echo "=========================================="
