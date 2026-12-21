namespace transfer_webdav;

import std;
import net;

struct Header { name: u8[..63] = "", value: u8[..511] = "" }
struct Headers { items: Header[32] = [Header { .. }; 32], n: i64 = 0 }
inline fn lower(c: u8) -> u8 { return if c >= 'A' && c <= 'Z' { c + 32 } else { c }; }
fn lookup(h: Headers&, name: const u8[:]) -> i64 {
    for i in h.n { if h.items[i].name.len != name.len { continue; }
        var match_name = true; for j in name.len { if lower(name[j]) != lower(h.items[i].name[j]) { match_name = false; } }
        if match_name { return i; } } return -1;
}
fn set_header(h: Headers&, name: const u8[:], v: const u8[:]) -> bool {
    if name.len == 0 || name.len > 63 || v.len > 511 { return false; }
    for c in name { if !((c >= 48 && c <= 57) || (lower(c) >= 97 && lower(c) <= 122) || contains("!#$%&'*+-.^_|~", c) || c == 96) { return false; } }
    for c in v { if (c < 32 && c != 9) || c == 127 { return false; } }
    var id = lookup(h, name); if id < 0 { if h.n >= 32 { return false; } id = h.n; h.n += 1; }
    h.items[id] = Header { name, trim(v) }; return true;
}

struct Message { line: u8[..511] = "", headers: Headers = Headers { .. }, offset: i64 = 0, end: i64 = 0 }
fn parse_message(s: const u8[:], limit: i64, m: Message&) -> bool {
    let h = find(s, "\r\n\r\n"); if h < 0 || h > 16384 { return false; }
    var next = Message { .. }; var pos = 0; var size = 0;
    while pos < h {
        let line, rest, ok = split_once(s[pos..], "\r\n"); if !ok { return false; }
        if pos == 0 {
            if line.len > 511 || (!ends_with(line, " HTTP/1.1") && !starts_with(line, "HTTP/1.1 ")) { return false; }
            for c in line { if c < 32 || c > 126 { return false; } } next.line = line;
        } else {
            let name, v, found = split_once(line, ':');
            if !found || lookup(next.headers, name) >= 0 || !set_header(next.headers, name, v) { return false; } }
        pos += line.len + 2; }
    if lookup(next.headers, "Transfer-Encoding") >= 0 { return false; }
    let id = lookup(next.headers, "Content-Length");
    if id >= 0 { let value = next.headers.items[id].value[..]; if value.len == 0 || value.len > 18 { return false; }
        for c in value { if c < '0' || c > '9' { return false; } size = size * 10 + (c as i64) - 48; } }
    if size > limit || size > s.len - h - 4 { return false; }
    next.offset = h + 4; next.end = next.offset + size; m = next; return true;
}

inline fn safe_field(s: const u8[:]) -> bool {
    if s.len == 0 { return false; } for c in s { if c < 33 || c >= 127 { return false; } } return true;
}
fn request(sock: i64, method: const u8[:], host: const u8[:], path: const u8[:], headers: const u8[:], data: const u8[:], status: i64, out: u8[>..]&) -> bool {
    if !safe_field(host) || !safe_field(path) || !starts_with(path, "/") { return false; }
    let req = str(method, " ", path, " HTTP/1.1\r\nHost: ", host, "\r\nUser-Agent: kense\r\n", headers, "Content-Length: ", data.len, "\r\nConnection: close\r\n\r\n", data);
    if net::write(sock, req) != req.len { return false; }
    var buf: u8[>..] = []; var message = Message { .. };
    while buf.len < 1064964 {
        if net::read(sock, buf, 4096) <= 0 { return false; }
        if parse_message(buf, 1048576, message) {
            let want = str("HTTP/1.1 ", status, " ");
            if !starts_with(message.line[..], want) || message.end != buf.len || lookup(message.headers, "content-length") < 0 { return false; }
            out.append(buf[message.offset..]); return true; } }
    return false;
}

fn hrefs(s: const u8[:], limit: i64, out: u8[>..]&) -> bool {
    if find(s, "<D:multistatus") < 0 || !ends_with(trim(s), "</D:multistatus>") { return false; }
    var b = str(""); var pos = 0; var n = 0;
    loop { let j = find(s[pos..], "<D:href>"); if j < 0 { break; }
        pos += j + 8; let k = find(s[pos..], "</D:href>"); if k <= 0 { return false; }
        let href = s[pos..pos + k]; n += 1; if n > limit || !safe_field(href) || contains(href, 60) { return false; }
        format(b, href, "\n"); pos += k + 9; }
    out.append(b); return true;
}
inline fn list_resources(sock: i64, host: const u8[:], path: const u8[:], limit: i64, out: u8[>..]&) -> bool {
    var b: u8[>..] = []; return request(sock, "PROPFIND", host, path, "Depth: 1\r\n", "", 207, b) && hrefs(b, limit, out);
}
