import os
import re
import subprocess

DBUS_MONITOR = os.environ["DBUS_MONITOR"]
GDBUS = os.environ["GDBUS"]

CALL_HEADER = re.compile(
    r"^method call .*sender=(\S+) -> .*serial=(\d+) .*member=Notify\s*$"
)
RETURN_HEADER = re.compile(
    r"^method return .*destination=(\S+) serial=\d+ reply_serial=(\d+)\s*$"
)
ARGS = re.compile(
    r'^   string "(.*?)"\n   uint32 \d+\n   string "(.*?)"\n'
    r'   string "(.*?)"\n   string "(.*)"$',
    re.DOTALL,
)
ICON_MAPPING = {"reddit": "web-reddit"}


def rewrite(summary, body):
    first = body.split("\n", 1)[0]
    m = re.search(r">[^.]*\.([^.]*)", first)
    appname = m.group(1) if m else ""
    body = "\n".join(body.split("\n")[2:]).rstrip("\n")

    icon = ICON_MAPPING.get(appname, appname.lower())

    if body == "This site has been updated in the background.":
        return None
    if appname == "instagram" and body == "You have unseen notifications.":
        return None
    if appname == "whatsapp" and body == "Sincronizzazione dei messaggi in background in corso…":
        return None

    if appname == "slack":
        if summary.startswith("New message from"):
            summary = summary.removeprefix("New message from ")
        if summary.startswith("New message in"):
            sender = body.split("\n", 1)[0].split(":", 1)[0]
            lines = [
                line.split(":", 1)[-1].lstrip(" ") for line in body.split("\n")
            ]
            group = summary.removeprefix("New message in ")
            summary = f"{sender} @ {group}"
            body = "\n".join(lines)

    return (appname.capitalize() or "Chrome", icon, summary, body)


def quote(value):
    escaped = value.replace("\\", "\\\\").replace("'", "\\'").replace("\n", "\\n")
    return f"'{escaped}'"


def call(method, *args):
    subprocess.run(
        [
            GDBUS, "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", f"org.freedesktop.Notifications.{method}",
            *args,
        ],
        check=False,
        stdout=subprocess.DEVNULL,
    )


def replace(notification_id, result):
    if result is None:
        call("CloseNotification", f"uint32 {notification_id}")
        return
    app, icon, summary, body = result
    call(
        "Notify",
        quote(app),
        f"uint32 {notification_id}",
        "''",
        quote(summary),
        quote(body),
        "@as ['default','Activate']",
        f"@a{{sv}} {{'image-path': <{quote(icon)}>}}",
        "int32 -1",
    )


def handle(buf):
    m = ARGS.match("\n".join(buf))
    if not m or m.group(1) != "Google Chrome":
        return None
    return ("chrome", rewrite(m.group(3), m.group(4)))


def main():
    proc = subprocess.Popen(
        [
            DBUS_MONITOR,
            "--session",
            "type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
            "type='method_return',sender='org.freedesktop.Notifications'",
        ],
        stdout=subprocess.PIPE,
        text=True,
        bufsize=1,
    )
    buf = None
    pending = {}
    reply = None
    for raw in proc.stdout:
        line = raw.rstrip("\n")
        call_header = CALL_HEADER.match(line)
        return_header = RETURN_HEADER.match(line)
        if call_header:
            buf = []
            key = (call_header.group(1), call_header.group(2))
            reply = None
        elif return_header:
            buf = None
            reply = (return_header.group(1), return_header.group(2))
        elif reply is not None:
            id_match = re.match(r"^   uint32 (\d+)$", line)
            if id_match and reply in pending:
                replace(int(id_match.group(1)), pending.pop(reply))
            reply = None
        elif buf is not None and re.match(r"^   array \[", line):
            handled = handle(buf)
            if handled:
                pending[key] = handled[1]
            buf = None
        elif buf is not None:
            buf.append(line)


if __name__ == "__main__":
    main()
