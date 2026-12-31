#!/bin/bash
set -e

if [[ $EUID != 0 || $# != 1 || $1 != restart ]]; then
    echo "用法: sudo ./control.sh restart" >&2
    exit 1
fi

cd -P -- "$(dirname -- "$0")"
bin="$PWD/nagamemofan"
log=/var/log/nagamemofan.log
[[ -x "$bin" && -r fan.cfg && -r sensors.cfg ]] || { echo "请检查程序和配置文件" >&2; exit 1; }
: >> "$log"

# 重新编译后，旧进程的可执行文件可能带有 (deleted) 后缀。
for pid in $(pgrep -u root -x nagamemofan); do
    exe=$(readlink "/proc/$pid/exe") || continue
    [[ "$exe" == "$bin" || "$exe" == "$bin (deleted)" ]] || continue
    kill "$pid"
    for i in {1..50}; do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    if kill -0 "$pid" 2>/dev/null; then
        echo "旧进程 $pid 未退出，取消启动" >&2
        exit 1
    fi
done

nohup "$bin" </dev/null >> "$log" 2>&1 &
pid=$!
sleep 1
if ! kill -0 "$pid" 2>/dev/null; then
    echo "启动失败，请查看 $log" >&2
    exit 1
fi
echo "nagamemofan 已启动，PID $pid"
