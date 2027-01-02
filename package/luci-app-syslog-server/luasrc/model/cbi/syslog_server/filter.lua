local m, s, o

m = Map("syslog_server", translate("日志接收过滤规则"),
	translate("在写入硬盘前对远程客户端发来的日志进行过滤，减少无效日志和垃圾刷屏。保存应用后立即生效。"))

s = m:section(NamedSection, "main", "syslog_server", translate("常用过滤条件"))
s.anonymous = true
s.addremove = false

o = s:option(ListValue, "min_level", translate("最低日志级别"))
o:value("all", translate("全部级别（Debug ~ Emerg）"))
o:value("notice", translate("仅 Notice 及以上（过滤 Debug/Info）"))
o:value("warning", translate("仅 Warning 及以上（仅告警与错误）"))
o:value("err", translate("仅 Error 及以上（仅严重错误）"))
o.default = "all"

o = s:option(TextValue, "ip_whitelist", translate("客户端 IP 白名单（可选）"))
o.rows = 4
o.description = translate("每行一个 IP 或网段（如 192.168.0.0/24 或 192.168.0.100），留空表示允许所有客户端写入。")

o = s:option(TextValue, "kw_whitelist", translate("关键词白名单（可选）"))
o.rows = 5
o.description = translate("每行一个关键词（不区分大小写）。留空表示不启用白名单；填写后，仅接收消息中包含任意一个白名单词的日志。")

o = s:option(TextValue, "kw_blacklist", translate("关键词黑名单（可选）"))
o.rows = 5
o.description = translate("每行一个关键词（不区分大小写）。消息中命中任意一个黑名单词将直接丢弃不落盘（例如 heartbeat、debug）。")

function m.on_after_commit(self)
	luci.sys.call("/etc/init.d/syslog_server restart >/dev/null 2>&1 &")
end

return m
