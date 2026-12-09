## The one place the game talks to the internet. Callers get a plain answer, never a hang: every request has the same
## timeout, a failed one is retried a couple of times with a growing wait, and after several failures in a row the
## network is treated as down for a while, so the game falls back to its local rules at once instead of making the
## player wait for every question. A proxy that says it has no key ("Server not configured", a 503) is not retried and
## counts as down at once: waiting won't change that answer. `waiting_ms` tells the screen how long a question has been out.
##   var r = await Network.post_json("https://…/api/jev", {"state": …})
##   if r.ok: use(r.json) else: fall_back(r.error)
extends RefCounted

const TIMEOUT_S := 2.0 # a question is cut off here: Jev answers in 0.2-1 s, and the game's local rules stand in for a slower one
const RETRIES := 1 # after the first try, only for 429 / 5xx / a connection that failed: the longest a question is out is about 4.5 s
const BACKOFF_S := 0.4 # doubles each retry
const GIVE_UP_AFTER := 3 # failures in a row before the network is called down...
const DOWN_FOR_S := 30.0 # ...for this long

const NOT_CONFIGURED := "not configured" # what the proxy's 503 says when it has no key

const RESULT_NAMES := {
	1: "chunked body size mismatch", 2: "can't connect", 3: "can't resolve the host", 4: "connection error",
	5: "TLS handshake failed", 6: "no response", 7: "body too large", 8: "can't decompress the body", 9: "request failed",
	12: "too many redirects",
}

## Tests set this to stand in for the internet: (url, payload, headers, timeout_s) -> what `_send` returns, awaited.
static var transport := Callable()

static var _failures := 0
static var _down_until := 0.0 # seconds on the engine clock
static var _flights := {} # id -> {at: the engine's msec when that question went out, what: what it asks}, for the ones still waiting
static var _next_flight := 0


## True while the network is considered down (callers can skip straight to their fallback).
static func is_down() -> bool:
	return _now() < _down_until


## Forget past failures (a settings change, a new run).
static func reset() -> void:
	_failures = 0
	_down_until = 0.0


## How long the longest-waiting question has been out, in ms; 0 when nothing is waiting (the screen shows "thinking").
static func waiting_ms() -> int:
	if _flights.is_empty():
		return 0
	return Time.get_ticks_msec() - _oldest().at


## What the longest-waiting question asks ("WILL IT ACCEPT MERCY?"), for the screen; "" when nothing is waiting or it has no label.
static func waiting_what() -> String:
	return "" if _flights.is_empty() else str(_oldest().what)


static func _oldest() -> Dictionary:
	var out: Dictionary = {}
	for f in _flights.values():
		if out.is_empty() or f.at < out.at:
			out = f
	return out


## POST `body` as JSON. Returns {"ok": bool, "status": int, "json": Variant, "text": String, "error": String, "ms": int}.
## `what` says what the question asks, for the screen while it waits (`waiting_what`).
static func post_json(url: String, body: Dictionary, headers := {}, timeout_s := TIMEOUT_S, what := "") -> Dictionary:
	if is_down():
		return _fail("network is down, skipping %s" % url, 0, Time.get_ticks_msec())
	print("network: -> %s asking %s" % [url, ", ".join(body.get("questions", {}).keys())])
	_next_flight += 1
	var id := _next_flight
	_flights[id] = {"at": Time.get_ticks_msec(), "what": what}
	var result := await _post(url, body, headers, timeout_s)
	_flights.erase(id)
	return result


static func _post(url: String, body: Dictionary, headers: Dictionary, timeout_s: float) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var payload := JSON.stringify(body, "", false, true) # insertion order: the order of the questions is part of what is asked
	var attempt := 0
	while true:
		var res: Dictionary
		if transport.is_valid():
			res = await transport.call(url, payload, headers, timeout_s)
		else:
			res = await _send(url, payload, headers, timeout_s)
		if res.get("status", 0) == 503 and str(res.get("text", "")).to_lower().contains(NOT_CONFIGURED):
			push_warning("network: %s has no key (503 %s), not retrying" % [url, NOT_CONFIGURED])
			_failures = GIVE_UP_AFTER - 1 # the answer will not change in a few seconds: this one takes it over the line
			return _failed_for_good("status 503: %s" % str(res.text).left(200), 503, t0)
		var why: String = res.error if res.has("error") else ("status %d" % res.status if res.status == 429 or res.status >= 500 else "")
		if why != "" and attempt < RETRIES:
			var wait := BACKOFF_S * (1 << attempt)
			print_verbose("network: %s, retrying in %.1f s" % [why, wait])
			await Engine.get_main_loop().create_timer(wait).timeout
			attempt += 1
			continue
		if res.has("error"):
			return _failed_for_good(res.error, 0, t0)
		if res.status < 200 or res.status >= 300:
			return _failed_for_good("status %d: %s" % [res.status, str(res.text).left(200)], res.status, t0)
		var parsed := JSON.new() # not parse_string: that prints an engine error for text that isn't JSON
		if parsed.parse(res.text) != OK:
			return _failed_for_good("the reply was not JSON", res.status, t0)
		_failures = 0
		var ms := Time.get_ticks_msec() - t0
		# the proxy's own clock (server-timing): what of the wait was the model's front door, and what was the way there
		var timing: String = res.get("timing", "")
		print("network: %s -> %d in %d ms%s: %s" % [url, res.status, ms, " (server %s)" % timing if timing != "" else "", str(res.text).left(300)])
		return {"ok": true, "status": res.status, "json": parsed.data, "text": res.text, "error": "", "ms": ms}
	return {}


static func _send(url: String, payload: String, headers: Dictionary, timeout_s: float) -> Dictionary:
	if OS.has_feature("web") or not url.begins_with("http"):
		return await _send_node(url, payload, headers, timeout_s) # the browser keeps its own connections open
	return await _send_kept(url, payload, headers, timeout_s)


## One request through an HTTPRequest node: a new connection (and a new TLS handshake) for each.
static func _send_node(url: String, payload: String, headers: Dictionary, timeout_s: float) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var req := HTTPRequest.new()
	req.timeout = timeout_s
	tree.root.add_child(req)
	var list := PackedStringArray(["content-type: application/json"])
	for k in headers:
		list.append("%s: %s" % [k, headers[k]])
	var err := req.request(url, list, HTTPClient.METHOD_POST, payload)
	if err != OK:
		req.queue_free()
		return {"error": "request failed to start (%s)" % error_string(err)}
	var done: Array = await req.request_completed # [result, code, headers, body]
	req.queue_free()
	if int(done[0]) == HTTPRequest.RESULT_TIMEOUT:
		return {"error": "timed out after %.0f s" % timeout_s}
	if int(done[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"error": "%s (result %d)" % [RESULT_NAMES.get(int(done[0]), "request failed"), int(done[0])]}
	var timing := ""
	for h in done[2] as PackedStringArray:
		if h.to_lower().begins_with("server-timing:"):
			timing = h.substr(h.find(":") + 1).strip_edges()
	return {"status": int(done[1]), "text": (done[3] as PackedByteArray).get_string_from_utf8(), "timing": timing}


static func _failed_for_good(error: String, status: int, t0: int) -> Dictionary:
	_failures += 1
	if _failures >= GIVE_UP_AFTER:
		_down_until = _now() + DOWN_FOR_S
		push_warning("network: %d failures in a row, offline for %.0f s" % [_failures, DOWN_FOR_S])
	return _fail(error, status, t0)


static func _fail(error: String, status: int, t0: int) -> Dictionary:
	push_warning("network: %s" % error)
	return {"ok": false, "status": status, "json": null, "text": "", "error": error, "ms": Time.get_ticks_msec() - t0}


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Connections kept open between questions (not in a browser, which does that itself): a question used to open its own, with
## a DNS lookup and a TLS handshake that were a third of its time. [{client, host, port}], newest last.
static var _idle: Array = []
static var _opened := 0 # how many connections were opened, for the checks and the log
static var _reused := 0
const IDLE_MAX := 2 # more would only be a connection the server closes unused


static func _send_kept(url: String, payload: String, headers: Dictionary, timeout_s: float) -> Dictionary:
	var where := _split(url)
	if where.is_empty():
		return {"error": "not a url: %s" % url.left(80)}
	var list := PackedStringArray(["content-type: application/json"])
	for k in headers:
		list.append("%s: %s" % [k, headers[k]])
	for attempt in 2:
		var client: HTTPClient = null
		var reused := false
		if attempt == 0:
			for i in range(_idle.size() - 1, -1, -1):
				var c: Dictionary = _idle[i]
				if c.host == where.host and c.port == where.port and c.tls == where.tls and (c.client as HTTPClient).get_status() == HTTPClient.STATUS_CONNECTED:
					client = c.client
					reused = true
					_idle.remove_at(i)
					break
		if client == null:
			client = HTTPClient.new()
		var res := await _exchange(client, where, list, payload, timeout_s, reused)
		if res.get("stale", false):
			client.close()
			continue # a connection the server closed while it sat idle: once more, on a new one
		if res.has("error"):
			client.close()
			return res
		if client.get_status() == HTTPClient.STATUS_CONNECTED: # the server keeps it open
			_idle.append({"client": client, "host": where.host, "port": where.port, "tls": where.tls})
			while _idle.size() > IDLE_MAX:
				(_idle.pop_front().client as HTTPClient).close()
		else:
			client.close()
		return res
	return {"error": "could not connect"}


## `{host, port, tls, path}` of an http(s) url, or {}.
static func _split(url: String) -> Dictionary:
	var tls := url.begins_with("https://")
	var rest := url.substr(8 if tls else 7)
	var slash := rest.find("/")
	var hostport := rest if slash < 0 else rest.left(slash)
	var path := "/" if slash < 0 else rest.substr(slash)
	var colon := hostport.rfind(":")
	var host := hostport if colon < 0 else hostport.left(colon)
	var port := (443 if tls else 80) if colon < 0 else int(hostport.substr(colon + 1))
	return {} if host == "" else {"host": host, "port": port, "tls": tls, "path": path}


## One request and its whole answer over `client` (connecting first when it is not): {status, text, timing}, or {error} and
## `stale` when a reused connection died before any answer came, which is the server's doing and worth one more try.
static func _exchange(client: HTTPClient, where: Dictionary, list: PackedStringArray, payload: String, timeout_s: float, reused: bool) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var until := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	if client.get_status() != HTTPClient.STATUS_CONNECTED:
		var err := client.connect_to_host(where.host, where.port, TLSOptions.client() if where.tls else null)
		if err != OK:
			return {"error": "can't connect (%s)" % error_string(err)}
		_opened += 1
		while true:
			client.poll()
			var status := client.get_status()
			if status == HTTPClient.STATUS_CONNECTED:
				break
			if status != HTTPClient.STATUS_CONNECTING and status != HTTPClient.STATUS_RESOLVING:
				return {"error": "can't connect (status %d)" % status}
			if Time.get_ticks_msec() > until:
				return {"error": "timed out after %.0f s" % timeout_s}
			await tree.process_frame
	else:
		_reused += 1
	var err := client.request(HTTPClient.METHOD_POST, where.path, list, payload)
	if err != OK:
		return {"error": "request failed to start (%s)" % error_string(err), "stale": reused}
	while client.get_status() == HTTPClient.STATUS_REQUESTING:
		client.poll()
		if Time.get_ticks_msec() > until:
			return {"error": "timed out after %.0f s" % timeout_s}
		await tree.process_frame
	if client.get_status() != HTTPClient.STATUS_BODY and client.get_status() != HTTPClient.STATUS_CONNECTED or not client.has_response():
		return {"error": "no response (status %d)" % client.get_status(), "stale": reused}
	var code := client.get_response_code()
	var timing := ""
	var received := client.get_response_headers_as_dictionary()
	for k in received:
		if str(k).to_lower() == "server-timing":
			timing = str(received[k]).strip_edges()
	var body := PackedByteArray()
	while client.get_status() == HTTPClient.STATUS_BODY:
		client.poll()
		var chunk := client.read_response_body_chunk()
		if chunk.size() > 0:
			body.append_array(chunk)
		elif Time.get_ticks_msec() > until:
			return {"error": "timed out after %.0f s" % timeout_s}
		else:
			await tree.process_frame
	return {"status": code, "text": body.get_string_from_utf8(), "timing": timing}
