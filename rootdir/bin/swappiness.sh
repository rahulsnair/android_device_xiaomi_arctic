#!/vendor/bin/sh
# SPDX-FileCopyrightText: 2016-2023 Unisoc (Shanghai) Technologies Co., Ltd
# SPDX-License-Identifier: LicenseRef-Unisoc-General-1.0

for ra in /sys/block/dm-*/queue/read_ahead_kb; do
        [ -w "$ra" ] || continue
        if [ "$(cat "$ra")" = "1024" ]; then
                echo 128 > "$ra"
        fi
done

init_value=$(eval "cat /proc/sys/vm/swappiness")

while :
do
        swaptotal=$(eval "cat /proc/meminfo | grep SwapTotal | awk '{print \$2}' ")
        if [ $swaptotal -ne 0 ]; then
                echo 180 > /proc/sys/vm/swappiness
                break
        else
                sleep 2
        fi
done

while :
do
        time=`uptime | awk '{print $3}'`
        if [ $time -lt 6 ]; then
                sleep 10
        else
                echo $init_value > /proc/sys/vm/swappiness
                break
        fi
done

