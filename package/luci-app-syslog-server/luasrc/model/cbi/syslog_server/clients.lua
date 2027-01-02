local m, s, o

m = Map("syslog_server", translate("客户端专属存储策略（硬盘 / 内存 TMP 轮询）"),
	translate("为指定客户端单独建立独立日志目录，并指定存放在外接硬盘还是内存（/tmp）。选择内存存储时严格限制单客户 ≤5MB 并强制分片轮询覆盖，绝不撑爆路由器内存。"))

s = m:section(TypedSection, "client_rule", translate("客户端独立规则列表"))
s.template = "cbi/tblsection"
s.anonymous = true
s.addremove = true

o = s:option(Flag, "enabled", translate("启用"))
o.default = "1"
o.rmempty = false

o = s:option(Value, "match", translate("匹配客户端（IP/网段或主机名）"))
o.placeholder = "192.168.0.100 或 MI"
o.rmempty = false

o = s:option(Value, "label", translate("独立目录名"))
o.placeholder = "MI_Router"
o.rmempty = false

o = s:option(ListValue, "storage", translate("存储介质"))
o:value("disk", translate("硬盘（按天归档）"))
o:value("tmp", translate("内存 /tmp（≤5MB 轮询）"))
o.default = "tmp"

o = s:option(Value, "tmp_max_mb", translate("内存上限(MB,≤5)"))
o.datatype = "range(1,5)"
o.default = "5"

o = s:option(Value, "tmp_rotations", translate("轮询份数"))
o.datatype = "range(1,8)"
o.default = "3"

function m.on_after_commit(self)
	luci.sys.call("/etc/init.d/syslog_server restart >/dev/null 2>&1 &")
end

return m
