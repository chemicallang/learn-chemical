# net & http: Networking

The `net` and `http` modules cover sockets, an HTTP/1.1 server and client, URL helpers and static files. Add them to `chemical.mod`:

```text
import net
import http
```

## Networking (`net`)

The safe API wraps TCP sockets in `TcpListener` and `TcpStream`. Errors are `net::NetError`, a type alias for `std::io::IoError`.

### Listening

```ch
var listener = net::TcpListener.bind("127.0.0.1", 0u)  // 0 = ephemeral port
if(listener.is_ok()) {
    var Ok(l) = listener else return
    var addr = l.local_addr()
    if(addr.is_ok()) {
        var Ok(a) = addr else return
        println(`listening on ${a.to_string()}`)
    }
    l.close()
}
```

`accept()` blocks until a peer connects and returns `Result<TcpStream, NetError>`.

### Connecting

```ch
var stream = net::TcpStream.connect("127.0.0.1", 8080u)
if(stream.is_ok()) {
    var Ok(s) = stream else return
    var msg = std::string("hello")
    var written = s.write_bytes(msg.as_bytes())
    var buf : [256]u8 = zeroed<[256]u8>()
    var read = s.read_bytes(&mut buf)
    println(`written=${written.is_ok()} read=${read.is_ok()}`)
    s.close()
}
```

The lower-level `net::raw` namespace exposes the socket primitives (`listen_addr`, `accept_socket`, `close_socket`, ...) when you need them.

## HTTP Server (`http`)

The server is `server::Server`; routes are registered on its `web::Router`.

### Creating a Server

```ch
func handle(req : http::Request) : http::Response {
    var res = http::Response()
    if(req.path.equals_view(&std::string_view("/"))) {
        res.text("Welcome to Chemical!")
    } else {
        res.status = 404u
        res.text("Not Found")
    }
    return res
}

public func main() {
    var cfg = server::ServerConfig()
    cfg.addr = std::string("127.0.0.1:0")
    cfg.worker_count = 2u

    var bound = server::Server.bind(cfg)   // fails early when the port is taken
    if(bound.is_ok()) {
        var Ok(srv) = bound else return
        srv.router.add("GET", "/", ||(req) => handle(req))
        // srv.serve()   // blocks; call it when you want to serve
    }
}
```

Handlers take an owned `http::Request` and return an `http::Response`. `bind` resolves the address immediately; `local_addr()` reports the ephemeral port when you bound port `0`. `serve_async()` runs the accept loop on a `std::concurrent::Thread`.

### Response API

- `status`: The numeric status code.
- `set_header_view(name, value)` / `set_header(name, value)`: Set a header.
- `text(view)`, `html(view)`, `bytes(&[u8])`: Set the body and content type.
- `headers`: The `HeaderMap`.
- `response_text(status, view)`, `response_json_text(status, view)`: Ready-made responses.

Request helpers: `req.path`, `req.method`, `req.query_param(name)`, `req.header(name)`, `req.param(name)` and `req.body_text()`.

### Static Files

`http::create_file_server(root)` returns a `FileServer` that answers a request with a file from `root`, including MIME type and ETag handling:

```ch
var files = http::create_file_server("/var/www")
var req = http::request("GET", "/index.html")
var res = files.serve_http(&req)
```

## URL Utilities

```ch
var raw_url = std::string_view("q=chemical+lang%21")
var decoded = http::url_decode(&raw_url)
// "q=chemical lang!"

var queries = http::parse_query(&raw_url)
// vector of (key, value) pairs
```

## HTTP Client

`http::Client` makes outbound requests. This example needs a reachable network service:

```ch
var client = http::Client()
var resp = client.get("http://127.0.0.1:8080/")
if(resp.is_ok()) {
    var Ok(r) = resp else return
    println(`status=${r.status}`)
}
```

It also provides `post`, `put`, `patch`, `delete` and `head`, plus `RequestBuilder` for headers, query parameters, bodies, basic auth and timeouts.

> [!NOTE]
> All networking calls are blocking. A server's accept loop runs on the serving thread and hands each accepted connection to its worker pool; use a `ThreadPool` when a client must overlap several requests.
