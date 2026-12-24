# New Imm-Rax3000m

云编译 **ImmortalWrt / OpenWrt** 固件，目标设备 **RAX3000M**（MT7981B）。
基于 GitHub Actions 免费编译，无需本地搭建编译环境。

## 一键使用

1. **Fork** 本仓库到你的 GitHub 账号
2. 打开 **Actions** → **云编译 ImmortalWrt (RAX3000M)** → **Run workflow**
3. 参数按需填写（默认即可直接跑）：

   | 参数 | 默认 | 说明 |
   |---|---|---|
   | `source` | `official-24.10` | 固件源码。`official-24.10` = 官方 ImmortalWrt 24.10；`imm237-6.6` = mt798x 6.6 内核；`cudy` = Cudy 机型 |
   | `config_file` | 留空 | 留空自动选择（official/imm237 用 `configs/rax3000m.config`，cudy 用 `configs/cudy.config`） |
   | `lan_ip` | 留空 | 留空 = `192.168.1.23`，填你家网段的 IP 即可 |
   | `notify` | `true` | 是否通过 Bark 推送编译进度到手机 |

4. 等待 1~2.5 小时，在 Actions 运行页的 **Artifacts** 里下载固件刷机

## 目录结构

```
├── .github/
│   ├── actions/bark-notify/    # Bark 推送通知（composite action）
│   └── workflows/build.yml     # 云编译主流程（参数化，一份顶三份）
├── configs/
│   ├── rax3000m.config         # RAX3000M 编译配置（official / imm237 使用）
│   └── cudy.config             # Cudy 编译配置
├── scripts/
│   └── diy2.sh                 # 定制脚本：LAN IP / 第三方源 / 首次开机 WiFi & BBR
├── LICENSE
└── README.md
```

## 自定义

### 改 WiFi 名称 / 密码
编辑 `scripts/diy2.sh` 顶部的 `WIFI_KEY`、`SSID_2G`、`SSID_5G` 三个变量。

### 改编译配置（插件、驱动）
改 `configs/rax3000m.config`。建议在本地 `make menuconfig` 调好后整份替换，不要手改大文件。

### 加自定义文件
在仓库根目录建 `files/` 文件夹，内容会原样注入固件根文件系统（OpenWrt 标准 `files/` 机制）。

### Bark 手机通知
默认 key 可用。若要用自己的，去 **Settings → Secrets and variables → Actions** 添加
`BARK_KEY`（值 = Bark App 里的设备 Key），添加后自动生效，无需改代码。

## 相比旧版的改动

- 删除了全部无关残留：ophub 电视盒子打包链（`make-openwrt/`、`make`、`action.yml`、`imm_patch/` 等）、Docker/ImageBuilder 方案、6 份互不一致的历史 `.config` —— 仓库从 6.3MB 精简到约 0.8MB
- 3 个复制粘贴的 workflow 合并为 1 个参数化 workflow（`source` 选择源码，默认官方 24.10）
- 修复 cudy 流程引用错配置的问题（现在按源码自动选 config）
- 修复「耗时」永远为空的 bug（旧版用了不存在的 `github.run_duration`）
- 进度通知只在前序步骤成功时推送，不再「失败了还报 25% 源码拉取完成」
- Bark key 支持 Secret 覆盖；`diy2.sh` 的 LAN IP 注释与实际行为统一并支持传参
