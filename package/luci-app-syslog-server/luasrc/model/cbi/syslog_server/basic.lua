local m, s, o

m = Map("syslog_server", translate("多设备日志服务器（Syslog-NG）"),
	translate("为局域网及公网设备提供专用 Syslog 日志接收服务，支持自定义端口、每个客户独立指定存硬盘或存内存（/tmp 严格≤5MB 轮询）、防重复刷屏与限流；如需将本机日志外发，请切换到「日志客户端外发」页签。"))

m:section(SimpleSection).template = "syslog_server/status"

s = m:section(NamedSection, "main", "syslog_server", translate("服务端配置"))
s.anonymous = true
s.addremove = false

s:tab("listen", translate("监听与默认存储"))
s:tab("protect", translate("防刷爆与硬盘清理"))

-- Tab 1: 监听与默认存储
o = s:taboption("listen", Flag, "enabled", translate("启用日志服务端（接收远端日志）"))
o.description = translate("关闭后不再监听接收远端日志；如仅需作为客户端外发本机日志，可在「日志客户端外发」页签单独开启。")
o.rmempty = false

o = s:taboption("listen", Flag, "udp_enabled", translate("开启 UDP 接收"))
o.default = "1"
o.rmempty = false

o = s:taboption("listen", Value, "udp_port", translate("UDP 监听端口"))
o.datatype = "port"
o.default = "514"
o:depends("udp_enabled", "1")

o = s:taboption("listen", Flag, "tcp_enabled", translate("开启 TCP 接收"))
o.default = "1"
o.rmempty = false

o = s:taboption("listen", Value, "tcp_port", translate("TCP 监听端口"))
o.datatype = "port"
o.default = "5514"
o:depends("tcp_enabled", "1")

o = s:taboption("listen", Flag, "wan_access", translate("允许外网（WAN）访问监听端口"))
o.description = translate("勾选后自动在防火墙放行上述已开启的 UDP/TCP 端口。")
o.default = "0"
o.rmempty = false

o = s:taboption("listen", ListValue, "default_storage", translate("未单独配置客户端的默认存储位置"))
o:value("disk", translate("硬盘目录（长期归档，按天分文件）"))
o:value("tmp", translate("内存目录 /tmp（严格限制 ≤5MB 自动轮询滚动，不写硬盘）"))
o.default = "disk"
o.description = translate("可在「客户端存储策略」页签为任意客户端单独指定存硬盘还是存内存。")

o = s:taboption("listen", Value, "log_dir", translate("硬盘日志存放路径"))
o.default = "/mnt/sda1/syslog"
o.description = translate("选择「硬盘」模式的客户端存放根目录（如 /mnt/sda1/syslog）。")

o = s:taboption("listen", Value, "tmp_dir", translate("内存（TMP）日志存放路径"))
o.default = "/tmp/syslog_mem"
o.description = translate("选择「内存」模式的客户端存放目录（位于 tmpfs 内存盘，重启后自动清空）。")

o = s:taboption("listen", Value, "tmp_max_mb", translate("内存日志单客户最大容量（MB，硬封顶 5MB）"))
o.datatype = "range(1,5)"
o.default = "5"
o.description = translate("严格限制在 1~5 MB，每分钟自动轮询检查，超出立即滚动覆盖最旧分片，绝不撑爆内存。")

o = s:taboption("listen", Value, "tmp_rotations", translate("内存日志轮询份数"))
o.datatype = "range(1,8)"
o.default = "3"
o.description = translate("例如上限 5MB、轮询 3 份：每份约 1.25MB（current.log + current.1~3.log），写满自动滚动覆盖最旧一份。")

o = s:taboption("listen", ListValue, "split_mode", translate("默认客户独立分目录方式"))
o:value("host_ip", translate("按「设备主机名_IP」分别建文件夹（推荐）"))
o:value("host", translate("按「设备主机名」分别建文件夹"))
o:value("ip", translate("按「客户端 IP」分别建文件夹"))
o.default = "host_ip"

o = s:taboption("listen", Flag, "log_local", translate("同时保存本机路由器系统日志到硬盘"))
o.default = "1"
o.rmempty = false

-- Tab 2: 防刷爆与硬盘清理
o = s:taboption("protect", Value, "suppress_sec", translate("短时间相同内容去重拦截（秒）"))
o.datatype = "uinteger"
o.default = "30"
o.description = translate("在此秒数内连续刷入完全相同的日志内容自动合并拦截，不重复写盘（填 0 关闭）。")

o = s:taboption("protect", Value, "rate_limit", translate("单客户端每秒最大写入条数"))
o.datatype = "uinteger"
o.default = "2"
o.description = translate("syslog-ng 原生令牌桶限流：单个 IP 每秒超过该条数的突发刷屏日志直接丢弃（填 0 不限）。")

o = s:taboption("protect", Value, "max_connections", translate("TCP 最大并发连接数"))
o.datatype = "range(5,500)"
o.default = "50"

o = s:taboption("protect", Value, "retain_days", translate("硬盘日志保留天数"))
o.datatype = "uinteger"
o.default = "30"
o.description = translate("超过该天数的历史硬盘日志自动删除（填 0 不按天清理）。")

o = s:taboption("protect", Value, "max_dir_mb", translate("硬盘日志总容量上限（MB）"))
o.datatype = "uinteger"
o.default = "500"
o.description = translate("超过总上限自动删除最旧硬盘日志文件防爆盘（填 0 不限）。")

function m.on_after_commit(self)
	luci.sys.call("/etc/init.d/syslog_server restart >/dev/null 2>&1 &")
end

return m
