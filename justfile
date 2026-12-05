export PKG_CONFIG_PATH := "/usr/lib/openssl-3/pkgconfig"
cross_compile := "arm-linux-gnueabihf-"
build_dir := "build"

clean:
    rm -rf {{build_dir}}

config:
    mkdir -p {{build_dir}}
    make O={{build_dir}} ARCH=arm CROSS_COMPILE={{cross_compile}} mx6ull_alientek_emmc_defconfig

menuconfig:
    make O={{build_dir}} ARCH=arm CROSS_COMPILE={{cross_compile}} menuconfig

build:
    bear -- make O={{build_dir}} ARCH=arm CROSS_COMPILE={{cross_compile}} -j{{num_cpus()}}

rebuild: clean config build

# 烧录 u-boot-dtb.imx 到 SD 卡（默认 /dev/sdb，也可传参 just flash /dev/sdX）
flash dev="/dev/sda": build
    #!/usr/bin/env bash
    set -euo pipefail
    img="{{build_dir}}/u-boot-dtb.imx"
    [ -b "{{dev}}" ] || { echo "错误：未找到块设备 {{dev}}"; exit 1; }
    [ -f "$img" ] || { echo "错误：未找到镜像 $img"; exit 1; }
    if lsblk -npo MOUNTPOINTS "{{dev}}" | grep -qxE '/|/home|/boot/efi'; then
        echo "危险：{{dev}} 是系统盘，已禁止写入！"; exit 1
    fi
    lsblk -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS "{{dev}}"
    read -rp "确认将 $img 烧录到 {{dev}} (1KB 偏移处)? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { echo "已取消"; exit 0; }
    for part in $(lsblk -nrpo NAME "{{dev}}" | tail -n +2); do
        sudo umount "$part" 2>/dev/null || true
    done
    sudo dd if="$img" of="{{dev}}" bs=1k seek=1 conv=fsync
    sync
    echo "烧录完成！"
