# Linux 排查清单（第 1 周）

三道高频题的排查顺序，答完练习题后用自己的话补全。

## CPU 100%
1. `top` / `htop`：先分清 us（用户进程）、sy（内核）、wa（等 I/O）、id（空闲）
2. 找吃 CPU 的进程：`ps aux --sort=-%cpu | head`
3. 是单个进程还是系统性等待，再决定查进程还是查磁盘/网络

## 磁盘满 / 写不进日志
1. `df -h` 看容量，`df -i` 看 inode（小文件太多会先爆 inode）
2. `du -sh /* 2>/dev/null | sort -h` 逐层找大目录
3. 删了文件空间没释放：进程还打开着已删除文件，`lsof | grep deleted`，重启进程才释放

## 服务起不来（如 nginx）
1. `systemctl status nginx` 看状态和最近日志
2. `journalctl -u nginx -n 50 --no-pager` 看完整报错
3. 端口被占：`ss -tlnp | grep :80` 找出占用进程
