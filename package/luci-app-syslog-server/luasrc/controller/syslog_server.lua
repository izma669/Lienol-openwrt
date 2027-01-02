module("luci.controller.syslog_server", package.seeall)

function index()
	if not nixio.fs.access("/etc/config/syslog_server") then
		return
	end

	entry({"admin", "services", "syslog_server"}, alias("admin", "services", "syslog_server", "basic"), _("日志服务器"), 65).dependent = true
	entry({"admin", "services", "syslog_server", "basic"}, cbi("syslog_server/basic"), _("服务端与防刷设置"), 10).leaf = true
	entry({"admin", "services", "syslog_server", "clients"}, cbi("syslog_server/clients"), _("客户端存储策略"), 15).leaf = true
	entry({"admin", "services", "syslog_server", "filter"}, cbi("syslog_server/filter"), _("过滤规则"), 20).leaf = true
	entry({"admin", "services", "syslog_server", "forward"}, cbi("syslog_server/forward"), _("日志客户端外发"), 25).leaf = true
	entry({"admin", "services", "syslog_server", "logs"}, template("syslog_server/logs"), _("客户端日志查看"), 30).leaf = true

	entry({"admin", "services", "syslog_server", "api_status"}, call("act_status")).leaf = true
	entry({"admin", "services", "syslog_server", "api_clients"}, call("act_clients")).leaf = true
	entry({"admin", "services", "syslog_server", "api_read"}, call("act_read")).leaf = true
	entry({"admin", "services", "syslog_server", "api_clear"}, call("act_clear")).leaf = true
	entry({"admin", "services", "syslog_server", "api_test_forward"}, call("act_test_forward")).leaf = true
end

local function get_dirs()
	local uci = require "luci.model.uci".cursor()
	local disk_dir = uci:get("syslog_server", "main", "log_dir") or "/mnt/sda1/syslog"
	local tmp_dir = uci:get("syslog_server", "main", "tmp_dir") or "/tmp/syslog_mem"
	if disk_dir == "" then disk_dir = "/tmp/syslog_mem" end
	if tmp_dir == "" then tmp_dir = "/tmp/syslog_mem" end
	return disk_dir, tmp_dir
end

local function get_client_cfg(uci)
	local has_cli = uci:get("syslog_server", "client") ~= nil
	local en, host, port, proto
	if has_cli then
		en = uci:get("syslog_server", "client", "enabled") == "1"
		host = uci:get("syslog_server", "client", "host") or ""
		port = uci:get("syslog_server", "client", "port") or "514"
		proto = uci:get("syslog_server", "client", "proto") or "udp"
	else
		en = uci:get("syslog_server", "main", "forward_enabled") == "1"
		host = uci:get("syslog_server", "main", "forward_host") or ""
		port = uci:get("syslog_server", "main", "forward_port") or "514"
		proto = uci:get("syslog_server", "main", "forward_proto") or "udp"
	end
	local proto_label = "UDP"
	if proto == "tcp" then proto_label = "TCP"
	elseif proto == "syslog_udp" then proto_label = "RFC5424-UDP"
	elseif proto == "syslog_tcp" then proto_label = "RFC5424-TCP"
	end
	return en, host, port, proto_label
end

function act_status()
	local sys = require "luci.sys"
	local http = require "luci.http"
	local uci = require "luci.model.uci".cursor()

	local running = (sys.call("pidof syslog-ng >/dev/null 2>&1") == 0)
	local disk_dir, tmp_dir = get_dirs()
	local disk_used = (sys.exec("du -sh '" .. disk_dir:gsub("'", "") .. "' 2>/dev/null | awk '{print $1}'") or ""):gsub("%s+", "")
	local tmp_used = (sys.exec("du -sh '" .. tmp_dir:gsub("'", "") .. "' 2>/dev/null | awk '{print $1}'") or ""):gsub("%s+", "")
	if disk_used == "" then disk_used = "0" end
	if tmp_used == "" then tmp_used = "0" end

	local srv_en = uci:get("syslog_server", "main", "enabled") == "1"
	local udp_on = srv_en and (uci:get("syslog_server", "main", "udp_enabled") == "1")
	local udp_port = uci:get("syslog_server", "main", "udp_port") or "514"
	local tcp_on = srv_en and (uci:get("syslog_server", "main", "tcp_enabled") == "1")
	local tcp_port = uci:get("syslog_server", "main", "tcp_port") or "5514"

	local fwd_on, fwd_host, fwd_port, fwd_proto = get_client_cfg(uci)

	http.prepare_content("application/json")
	http.write_json({
		running = running,
		server_enabled = srv_en,
		disk_dir = disk_dir,
		disk_used = disk_used,
		tmp_dir = tmp_dir,
		tmp_used = tmp_used,
		udp = udp_on and udp_port or "",
		tcp = tcp_on and tcp_port or "",
		forward = (fwd_on and fwd_host ~= "") and (fwd_proto .. " -> " .. fwd_host .. ":" .. fwd_port) or ""
	})
end

function act_test_forward()
	local http = require "luci.http"
	local sys = require "luci.sys"
	local uci = require "luci.model.uci".cursor()

	local fwd_on, fwd_host, fwd_port, fwd_proto = get_client_cfg(uci)
	http.prepare_content("application/json")
	if not fwd_on or fwd_host == "" then
		http.write_json({ ok = false, error = "请先勾选「启用日志客户端外发」、填写目标地址，并点击底部「保存&应用」。" })
		return
	end
	if sys.call("pidof syslog-ng >/dev/null 2>&1") ~= 0 then
		http.write_json({ ok = false, error = "syslog-ng 当前未运行，请先点击底部「保存&应用」启动服务。" })
		return
	end

	local msg = http.formvalue("msg") or "Syslog 客户端连通性测试消息"
	msg = msg:gsub("[\r\n'`$\\\"]", " "):sub(1, 200)
	local ts = os.date("%Y-%m-%d %H:%M:%S")
	sys.call("logger -p user.notice -t 'SyslogClientTest' '" .. msg .. " [" .. ts .. "]'")

	http.write_json({
		ok = true,
		message = "已发送测试日志到 " .. fwd_proto .. "://" .. fwd_host .. ":" .. fwd_port .. "（" .. ts .. "）"
	})
end

local function scan_storage_dir(base_dir, storage_type, out)
	local fs = require "nixio.fs"
	local sys = require "luci.sys"
	local iter = fs.dir(base_dir)
	if not iter then return end
	for name in iter do
		if name ~= "." and name ~= ".." then
			local p = base_dir .. "/" .. name
			local st = fs.stat(p)
			if st and st.type == "dir" then
				local files = {}
				local fiter = fs.dir(p)
				if fiter then
					for fname in fiter do
						if fname:match("%.log$") then
							files[#files + 1] = fname
						end
					end
				end
				table.sort(files, function(a, b)
					if a == "current.log" then return true end
					if b == "current.log" then return false end
					return a > b
				end)
				local used = (sys.exec("du -sh '" .. p:gsub("'", "") .. "' 2>/dev/null | awk '{print $1}'") or ""):gsub("%s+", "")
				out[#out + 1] = {
					storage = storage_type,
					name = name,
					used = used ~= "" and used or "0",
					files = files
				}
			end
		end
	end
end

function act_clients()
	local http = require "luci.http"
	local disk_dir, tmp_dir = get_dirs()
	local clients = {}

	scan_storage_dir(tmp_dir, "tmp", clients)
	if disk_dir ~= tmp_dir then
		scan_storage_dir(disk_dir, "disk", clients)
	end

	table.sort(clients, function(a, b)
		if a.storage ~= b.storage then return a.storage < b.storage end
		return a.name:lower() < b.name:lower()
	end)

	http.prepare_content("application/json")
	http.write_json({ ok = true, disk_dir = disk_dir, tmp_dir = tmp_dir, clients = clients })
end

local function is_safe_seg(s)
	if not s or s == "" then return false end
	if s:find("/", 1, true) or s:find("\\", 1, true) or s:find("..", 1, true) or s:find("'", 1, true) then
		return false
	end
	return true
end

local function resolve_log_file(storage, client, file)
	if not is_safe_seg(client) or not is_safe_seg(file) then return nil end
	local disk_dir, tmp_dir = get_dirs()
	local base = (storage == "tmp") and tmp_dir or disk_dir
	return base .. "/" .. client .. "/" .. file
end

function act_read()
	local http = require "luci.http"
	local sys = require "luci.sys"
	local fs = require "nixio.fs"

	local storage = http.formvalue("storage") or "disk"
	local client = http.formvalue("client") or ""
	local file = http.formvalue("file") or ""
	local lines = tonumber(http.formvalue("lines") or "200") or 200
	if lines < 20 then lines = 20 end
	if lines > 2000 then lines = 2000 end

	local full = resolve_log_file(storage, client, file)
	if not full or not fs.access(full) then
		http.prepare_content("application/json")
		http.write_json({ ok = false, error = "日志文件不存在" })
		return
	end

	local st = fs.stat(full)
	local file_bytes = (st and st.size) or 0
	local cdir = full:match("^(.+)/[^/]+$") or ""
	local dir_raw = sys.exec("du -sk '" .. cdir:gsub("'", "") .. "' 2>/dev/null | awk '{print $1}'") or ""
	local dir_num_str = dir_raw:match("(%d+)") or "0"
	local dir_kb = tonumber(dir_num_str) or 0

	local content = sys.exec("tail -n " .. tostring(lines) .. " '" .. full .. "' 2>/dev/null")
	http.prepare_content("application/json")
	http.write_json({
		ok = true,
		content = content or "",
		file_bytes = file_bytes,
		dir_bytes = dir_kb * 1024
	})
end

function act_clear()
	local http = require "luci.http"
	local fs = require "nixio.fs"

	local storage = http.formvalue("storage") or "disk"
	local client = http.formvalue("client") or ""
	local file = http.formvalue("file") or ""
	local full = resolve_log_file(storage, client, file)
	if full and fs.access(full) then
		local f = io.open(full, "w")
		if f then f:close() end
	end
	http.prepare_content("application/json")
	http.write_json({ ok = true })
end
