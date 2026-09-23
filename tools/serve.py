"""Local preview for Logos, serving deploy/ with the same headers Cloudflare will.

    py tools\\serve.py           # http://localhost:8123

Plain `py -m http.server` does not read _headers, so a Content-Security-Policy
mistake would only surface once the site was live. This parses _headers and
sends the `/*` block with every response, so the preview fails the same way
production would. It also sends no-cache, because the old preview kept handing
back a stale index.html after an edit.
"""
import http.server
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "deploy")
# A port on the command line wins; otherwise $PORT, so a tool that picks a free
# port can hand one over; otherwise the documented 8123.
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else int(os.environ.get("PORT") or 8123)


def load_headers():
    """Read the `/*` block out of deploy/_headers."""
    path = os.path.join(ROOT, "_headers")
    out, in_block = [], False
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if not line.strip():
                continue
            if not line[0].isspace():
                in_block = line.strip() == "/*"
                continue
            if in_block and ":" in line:
                name, _, value = line.strip().partition(":")
                out.append((name.strip(), value.strip()))
    return out


HEADERS = load_headers()


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=ROOT, **kw)

    def end_headers(self):
        for name, value in HEADERS:
            self.send_header(name, value)
        self.send_header("Cache-Control", "no-store, must-revalidate")
        super().end_headers()

    def log_message(self, fmt, *args):
        sys.stderr.write("  %s\n" % (fmt % args))


if __name__ == "__main__":
    print("Logos preview  ->  http://localhost:%d" % PORT)
    print("Serving        :  %s" % ROOT)
    for name, value in HEADERS:
        print("  %s: %s" % (name, value[:88] + ("..." if len(value) > 88 else "")))
    print("")
    http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
