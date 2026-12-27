"""Exercise the signed APK on the disposable English API 23 AVD, without a real subscription."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import re
import subprocess
from threading import Event, Thread
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen
import xml.etree.ElementTree as ET

RESULTS = Path("tv6-results")
PACKAGE = "io.github.asukayaka.mallowbox.tv"
PROFILE = b"""proxies:
  - {name: TV6Node, type: http, server: 127.0.0.1, port: 8080}
proxy-groups:
  - {name: TV6Group, type: select, proxies: [DIRECT, TV6Node]}
rules:
  - MATCH,TV6Group
"""


class Subscription(BaseHTTPRequestHandler):
    downloaded = Event()

    def do_GET(self):
        if self.path != "/subscription?token=tv6-fixture":
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", "text/yaml")
        self.send_header("Content-Disposition", 'attachment; filename="MarshmallowTV.yaml"')
        self.send_header("Subscription-Userinfo", "upload=0; download=1048576; total=1073741824")
        self.send_header("Content-Length", str(len(PROFILE)))
        self.end_headers()
        self.wfile.write(PROFILE)
        self.downloaded.set()


def adb(*args):
    return subprocess.check_output(["adb", *args], timeout=40)


def wait_for(step, pattern, package=PACKAGE, timeout=75):
    deadline = time.monotonic() + timeout
    print(f"Waiting for {step}")
    while time.monotonic() < deadline:
        time.sleep(3)
        try:
            adb("shell", "rm", "-f", "/sdcard/tv6.xml")
            adb("shell", "uiautomator", "dump", "/sdcard/tv6.xml")
            xml = adb("exec-out", "cat", "/sdcard/tv6.xml")
            tree = ET.fromstring(xml)
        except (subprocess.SubprocessError, ET.ParseError) as error:
            print(error)
            continue
        (RESULTS / f"{step}.xml").write_bytes(xml)
        labels = []
        for node in tree.iter("node"):
            label = node.get("content-desc") or node.get("text") or node.get("resource-id")
            if not label:
                continue
            labels.append(label[:100])
            if node.get("package") == package and re.search(pattern, label, re.I):
                print(f"{step}: {label[:120]!r} {node.get('bounds')}")
                return node
        print("Visible:", labels[:30])
    raise TimeoutError(step)


def tap(node):
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
    adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def screenshot(name):
    (RESULTS / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))


def check_update():
    """Run against the current published APK and its real signed update feed."""
    tap(wait_for("disclaimer", "^Agree$"))
    tap(wait_for("dashboard", "^More$"))
    update = wait_for("tools", r"Check for Updates")
    screenshot("tools")
    tap(update)
    wait_for("checked", r"Already on the latest version", timeout=120)
    screenshot("checked")
    print("Verified signed release metadata through the TV update UI")


def import_profile():
    tap(wait_for("disclaimer", "^Agree$"))
    tap(wait_for("dashboard", r"^Profiles\b"))
    tap(wait_for("profiles", r"\bAdd Profile\b"))
    tap(wait_for("add", r"^QR Code\b"))
    qr = wait_for("qr", r"http://[0-9.]+:\d+/\d{8}")
    screenshot("qr")
    port, code = re.search(
        r"http://[0-9.]+:(\d+)/(\d{8})", qr.get("content-desc") or qr.get("text")
    ).groups()
    # Simulate the phone using the same LAN import page and JSON form as the QR code.
    forward = adb("forward", "tcp:0", f"tcp:{port}").decode().strip()
    page = f"http://127.0.0.1:{forward}/{code}"
    with urlopen(page, timeout=20) as response:
        html = response.read()
        if b"/api/upload" not in html or b"MallowBox TV" not in html:
            raise RuntimeError("TV import page unavailable")
    # A rejected file must leave the same pairing page ready for retry.
    empty = Request(page + "/api/upload", b'{"type":"file","content":"  "}',
                    {"Content-Type": "application/json"})
    try:
        with urlopen(empty, timeout=20):
            raise RuntimeError("TV accepted an empty profile")
    except HTTPError as error:
        if error.code != 400 or json.load(error).get("success") is not False:
            raise
    with ThreadingHTTPServer(("127.0.0.1", 0), Subscription) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        # 10.0.2.2 is the emulator's alias for the runner's loopback address.
        data = json.dumps({
            "url": f"http://10.0.2.2:{server.server_port}/subscription?token=tv6-fixture",
            "name": "TV6 Kitchen",
        }).encode()
        req = Request(page + "/api/upload", data, {"Content-Type": "application/json"})
        with urlopen(req, timeout=20) as response:
            if json.load(response).get("success") is not True:
                raise RuntimeError("TV rejected the subscription URL")
        if not Subscription.downloaded.wait(60):
            raise RuntimeError("TV did not fetch the subscription")
        wait_for("imported", "TV6 Kitchen", timeout=120)
        screenshot("imported")
        server.shutdown()


def upgrade():
    # Give the baseline app a chance to persist the imported subscription.
    adb("shell", "input", "keyevent", "KEYCODE_HOME")
    time.sleep(10)
    result = subprocess.check_output(["adb", "install", "-r", os.environ["APK"]], timeout=240)
    print(result.decode())
    if b"Success" not in result:
        raise RuntimeError("In-place installation failed")
    package = adb("shell", "dumpsys", "package", PACKAGE)
    (RESULTS / "upgraded-package.txt").write_bytes(package)
    version = re.search(rb"versionCode=(\d+)", package)
    if not version or int(version.group(1)) <= 1:
        raise RuntimeError("Installed version did not advance")
    adb("shell", "am", "start", "-n", PACKAGE + "/com.appshub.bettbox.MainActivity")
    tap(wait_for("upgraded", r"^Profiles\b", timeout=150))
    wait_for("retained", "TV6 Kitchen", timeout=90)
    screenshot("retained")
    print("Universal APK upgraded 1.0.0 and retained its subscription")


def start_vpn():
    tap(wait_for("navigation", r"^Home\b"))
    tap(wait_for("switch", r"^Disabled\b"))
    tap(wait_for("permission", r"^OK$|^android:id/button1$", "com.android.vpndialogs"))
    wait_for("running", r"^Enabled\b", timeout=120)
    time.sleep(8)
    services = adb("shell", "dumpsys", "activity", "services", PACKAGE)
    network = adb("shell", "ip", "addr")
    (RESULTS / "services.txt").write_bytes(services)
    (RESULTS / "network.txt").write_bytes(network)
    screenshot("running")
    if b"BettboxVpnService" not in services or not re.search(rb"\btun\d+:.*\bUP\b", network):
        raise RuntimeError("VPN service or tunnel missing")
    print("Subscription imported and Android VPN tunnel is up")


if __name__ == "__main__":
    if os.environ.get("ANDROID_SERIAL") != "emulator-5554" or os.environ.get("GITHUB_ACTIONS") != "true":
        raise SystemExit("Run only on the disposable CI emulator")
    if os.environ.get("TV6_TEST") == "update":
        check_update()
    else:
        import_profile()
        if os.environ.get("TV6_TEST") == "upgrade":
            upgrade()
        start_vpn()
