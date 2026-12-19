#!/usr/bin/env bash
# disk-alert.sh — 检查各挂载点使用率，超过阈值就告警
# 用法: ./disk-alert.sh [阈值百分比，默认80]
set -euo pipefail

THRESHOLD="${1:-80}"
alert=0

while read -r filesystem size used avail capacity mount; do
  [ -d "$mount" ] || continue  # 跳过 /etc/hosts 这类单文件挂载，避免误报
  pct="${capacity%\%}"
  if [ "$pct" -ge "$THRESHOLD" ]; then
    echo "[ALERT] $mount ($filesystem) 使用率 ${pct}% >= ${THRESHOLD}%  已用 $used / 共 $size"
    alert=1
  else
    echo "[ OK  ] $mount ($filesystem) 使用率 ${pct}%"
  fi
done < <(df -hP | awk 'NR>1 && $2 ~ /^[0-9]/')

# 容易漏掉的第二处：inode 用满也会"写不进文件"
while read -r filesystem inodes iused ifree capacity mount; do
  pct="${capacity%\%}"
  case "$pct" in ''|*[!0-9]*) continue;; esac
  if [ "$pct" -ge "$THRESHOLD" ]; then
    echo "[ALERT] $mount inode 使用率 ${pct}% >= ${THRESHOLD}%"
    alert=1
  fi
done < <(df -iP | awk 'NR>1')

# Linux 内存使用率：用 MemAvailable 将可回收内存计入可用量
if [ -r /proc/meminfo ]; then
  read -r mem_total mem_available < <(awk '
    /^MemTotal:/ { total = $2 }
    /^MemAvailable:/ { available = $2 }
    END { if (total > 0 && available >= 0) print total, available }
  ' /proc/meminfo) || true
  if [ -n "${mem_total:-}" ] && [ -n "${mem_available:-}" ]; then
    mem_used=$((mem_total - mem_available))
    mem_pct=$((mem_used * 100 / mem_total))
    if [ "$mem_pct" -ge "$THRESHOLD" ]; then
      echo "[ALERT] memory 使用率 ${mem_pct}% >= ${THRESHOLD}%  已用 ${mem_used}kB / 共 ${mem_total}kB"
      alert=1
    else
      echo "[ OK  ] memory 使用率 ${mem_pct}%"
    fi
  else
    echo "[WARN ] 无法从 /proc/meminfo 读取内存总量和可用量" >&2
    alert=1
  fi
else
  echo "[WARN ] /proc/meminfo 不可读，跳过内存检查" >&2
  alert=1
fi

exit "$alert"
