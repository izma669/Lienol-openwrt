local uci = require "luci.model.uci".cursor()
if not uci:get("syslog_server", "client") then
	uci:section("syslog_server", "syslog_client", "client", {
		enabled = uci:get("syslog_server", "main", "forward_enabled") or "0",
		host = uci:get("syslog_server", "main", "forward_host") or "",
		port = uci:get("syslog_server", "main", "forward_port") or "514",
		proto = uci:get("syslog_server", "main", "forward_proto") or "udp",
		scope = uci:get("syslog_server", "main", "forward_scope") or "local",
		min_level = "info",
		custom_host = "",
		local_file = "",
		throttle = "0",
		fifo_size = "1000",
		time_reopen = "10",
		exclude_kw = ""
	})
	uci:commit("syslog_server")
end

local m, s, o

m = Map("syslog_server", translate("日志客户端外发设置"),
	translate("将本机路由器系统日志实时发送到外部 Syslog 日志服务器（支持 UDP/TCP、RFC3164/RFC5424、日志级别过滤、关键词排除、断网缓存重连与一键测试）。"))

m:section(SimpleSection).template = "syslog_server/status"

s = m:section(NamedSection, "client", "syslog_client", translate("目标服务器与发送规则"))
s.anonymous = true
s.addremove = false

o = s:option(Flag, "enabled", translate("启用日志客户端外发"))
o.description = translate("开启后由 syslog-ng 自动接管并外发本机日志，可与服务端同时运行，也可关闭服务端后作为纯日志客户端运行。")
o.default = "0"
o.rmempty = false

o = s:option(Value, "host", translate("目标日志服务器地址（IP 或域名）"))
o.placeholder = "例如：192.168.0.254 或 huangdi98.x3322.net"
o.description = translate("接收本机日志的远程日志服务器 IP 或 DDNS 域名。")

o = s:option(Value, "port", translate("目标服务器端口"))
o.datatype = "port"
o.default = "514"
o.description = translate("局域网 UDP 常用 514，公网 TCP 常用 5514（请与远端服务器监听端口一致）。")

o = s:option(ListValue, "proto", translate("传输协议与报文格式"))
o:value("udp", translate("UDP（RFC 3164 标准格式，低开销，推荐局域网）"))
o:value("tcp", translate("TCP（RFC 3164 标准格式，可靠防丢包，推荐公网）"))
o:value("syslog_udp", translate("UDP（RFC 5424 新标准格式）"))
o:value("syslog_tcp", translate("TCP（RFC 5424 新标准格式）"))
o.default = "udp"

o = s:option(ListValue, "scope", translate("外发日志来源范围"))
o:value("local", translate("本机全部系统日志（内核 + 系统服务 + 进程，推荐）"))
o:value("system", translate("仅本机系统进程日志（不含内核刷屏）"))
o:value("kernel", translate("仅本机内核日志（kernel / dmesg）"))
o:value("both", translate("级联中继：本机全部日志 + 本机收到的远端设备日志"))
o.default = "local"

o = s:option(ListValue, "min_level", translate("最低发送日志等级"))
o:value("debug", translate("调试 Debug（发送全部日志）"))
o:value("info", translate("信息 Info 及以上（推荐）"))
o:value("notice", translate("通知 Notice 及以上"))
o:value("warning", translate("警告 Warning 及以上"))
o:value("err", translate("错误 Error 及以上"))
o:value("crit", translate("严重 Crit 及以上"))
o.default = "info"
o.description = translate("低于所选等级的日志不向外发送，等同于原版系统的「日志记录等级」。")

o = s:option(Value, "custom_host", translate("自定义本机设备标识名（Hostname）"))
o.placeholder = "留空则使用路由器当前系统主机名"
o.description = translate("填写后（如 R619AC_Home 或 WG3526_Office），远端日志服务器将按此名称识别并归类本机日志。")

o = s:option(Value, "local_file", translate("同时写入本机日志文件（可选）"))
o.placeholder = "例如：/tmp/system.log（留空不额外写入）"
o.description = translate("与原版 OpenWrt「将系统日志写入文件」一致，可额外镜像一份到本地指定路径。")

o = s:option(Value, "throttle", translate("外发速率限制（条/秒，0 = 不限）"))
o.datatype = "uinteger"
o.default = "0"
o.description = translate("限制本机每秒最多外发多少条日志，防止异常报错刷屏占满带宽或刷爆远端日志服务器。")

o = s:option(Value, "fifo_size", translate("断网缓存队列条数"))
o.datatype = "range(100,20000)"
o.default = "1000"
o.description = translate("网络波动或远端服务器重启期间，在内存中暂存待发日志的最大条数。")

o = s:option(Value, "time_reopen", translate("断网重连间隔（秒）"))
o.datatype = "range(1,300)"
o.default = "10"
o.description = translate("远端服务器不可达或 TCP 断开后，自动尝试重连的间隔时间。")

o = s:option(TextValue, "exclude_kw", translate("排除关键词黑名单（不外发，每行一个）"))
o.rows = 4
o.description = translate("包含以下任意关键词的日志将被过滤不外发（忽略大小写），例如 cron.info、dropbear、udhcpc。")

m:section(SimpleSection).template = "syslog_server/client_test"

function m.on_after_commit(self)
	luci.sys.call("/etc/init.d/syslog_server restart >/dev/null 2>&1 &")
end

return m
