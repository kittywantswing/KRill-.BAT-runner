#!/usr/bin/env bash
# DESC: Shares idle Linux CPU/GPU/RAM specs and optional bounded CPU benchmark with trusted friends over TLS (krill-share-v2-tls).
# DESC: Encrypted config (openssl AES-256-CBC/PBKDF2), TLS cert SHA-256 pinning, friend codes KRF1, 1h borrow credit, safe randomization, startup warning, Settings menu on start; Tkinter GUI with CLI fallback.

# KRiLL launches tools with sudo by default, but this tool stores per-user config/keys/certs in HOME.
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    REAL_HOME="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)"
    if [ -n "$REAL_HOME" ] && command -v runuser >/dev/null 2>&1; then
        exec runuser -u "$SUDO_USER" -- env HOME="$REAL_HOME" DISPLAY="${DISPLAY:-:0}" bash "$0" "$@"
    fi
    echo "[WARNING] Running as root uses /root config. Uncheck 'Run as Admin' in KRiLL for user config."
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "[ERROR] Python 3 is required. Install it with: sudo apt install python3"
    exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
    echo "[ERROR] openssl is required. Install it with: sudo apt install openssl"
    exit 1
fi

umask 077
PY_FILE="$(mktemp "${TMPDIR:-/tmp}/krill_share_specs.XXXXXX.py")" || exit 1
trap 'rm -f "$PY_FILE"' EXIT HUP INT TERM
cat > "$PY_FILE" <<'PYTHON_EOF'
import base64
import hashlib
import json
import math
import os
import platform
import random
import re
import secrets
import shutil
import socket
import ssl
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
from pathlib import Path
import webbrowser
from datetime import datetime, timezone

APP_NAME = "KRiLL Share And Borrow Resources"
VERSION = "1.4 (Linux)"
PROTOCOL = "krill-share-v2-tls"
GITHUB_URL = "https://github.com/kittywantswing/KRiLL-.BAT-runner"
DEFAULT_PORT = 47831
MAX_CONCURRENT = 4
MAX_REQ_PER_MIN = 24
MAX_HEADER_BYTES = 8192
BORROW_CAP_SECONDS = 3600
CREDIT_MAX_SECONDS = 86400
EARN_RATIO = 1.0
MAX_RAM_MB = 1024
CONFIG_DIR = os.path.expanduser("~/.config/KRiLL")
DATA_DIR = os.path.expanduser("~/.local/share/KRiLL")
CONFIG_ENC = os.path.join(CONFIG_DIR, "share_your_specs.cfg.enc")
CONFIG_PLAIN = os.path.join(CONFIG_DIR, "share_your_specs.cfg")
KEY_FILE = os.path.join(DATA_DIR, "share_your_specs.key")
CERT_FILE = os.path.join(CONFIG_DIR, "share_your_specs_cert.pem")
CERT_KEY_FILE = os.path.join(DATA_DIR, "share_your_specs_key.pem")

STATUS_REASONS = {
    200: "OK", 400: "Bad Request", 402: "Payment Required", 403: "Forbidden",
    404: "Not Found", 405: "Method Not Allowed", 409: "Conflict",
    429: "Too Many Requests", 500: "Error",
}

WARNING_TEXT = (
    "KRiLL SHARE YOUR SPECS - SAFETY NOTICE, ASSUMPTION OF RISK, AND LIABILITY DISCLAIMER\n\n"
    "By clicking/typing accept, enabling sharing, connecting to a peer, sending/accepting a friend request, "
    "or using this software in any way, you confirm that you are at least 18 years old (or the legal age in your jurisdiction) "
    "and that you have read, understood, and voluntarily agree to this notice.\n\n"
    "1) ASSUMPTION OF RISK (INCLUDING UNLIKELY BUT SERIOUS RISKS): Networked sharing can expose your computer, accounts, files, "
    "network, and personal data to risks including malware, unauthorized access, data loss/corruption, instability, overheating, "
    "hardware wear, service interruption, scams, theft, or damage/destruction of devices. Even with safeguards, no software or network "
    "connection is perfectly secure.\n\n"
    "2) YOUR RESPONSIBILITY: You are solely responsible for who you connect to, what you share, and how you use this tool. "
    "Only connect with people you personally trust. Verify friend codes/cert fingerprints out-of-band, keep firewall/security software enabled, "
    "keep backups, use strong unique tokens, stop hosting when not needed, and supervise use on your network/device.\n\n"
    "3) NO REMOTE CODE EXECUTION / LIMITED SCOPE: This tool is designed to share hardware specs and run only bounded local benchmarks/workloads "
    "requested through its limited API. It is not intended to provide remote shell, remote file access, or arbitrary remote code execution. "
    "You must not use it to access systems without permission.\n\n"
    "4) NO WARRANTY: THIS SOFTWARE IS PROVIDED \"AS IS\" AND \"AS AVAILABLE\", WITH ALL FAULTS, AND WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, "
    "EXPRESS, IMPLIED, OR STATUTORY, INCLUDING BUT NOT LIMITED TO MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, TITLE, NON-INFRINGEMENT, "
    "ACCURACY, AVAILABILITY, OR SECURITY.\n\n"
    "5) LIMITATION OF LIABILITY / RELEASE: TO THE MAXIMUM EXTENT PERMITTED BY LAW, THE KRiLL PROJECT, ITS AUTHOR(S), CONTRIBUTORS, AND DISTRIBUTORS "
    "SHALL NOT BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, EXEMPLARY, PUNITIVE, OR OTHER DAMAGES, OR FOR ANY LOSS OF DATA, "
    "DEVICE DAMAGE, LOSS OF USE, LOSS OF PROFITS, BUSINESS INTERRUPTION, SECURITY INCIDENT, OR OTHER HARM ARISING FROM OR RELATED TO THIS SOFTWARE, "
    "EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGES. YOU USE THIS SOFTWARE AT YOUR OWN RISK AND AGREE TO HOLD THE ABOVE PARTIES HARMLESS TO THE "
    "MAXIMUM EXTENT PERMITTED BY LAW.\n\n"
    "6) LEGAL/COMPLIANCE: You are responsible for complying with applicable laws, network/ISP rules, workplace/school policies, and third-party rights. "
    "If any part of this notice is unenforceable, the rest remains in effect. This notice supplements (and does not limit) the project LICENSE."
)


def clean(value, max_len):
    if value is None:
        return ""
    return str(value).replace("|", " ").replace("\r", " ").replace("\n", " ")[:max_len].strip()


def is_hex(value, length):
    return bool(re.fullmatch(r"[0-9a-fA-F]{" + str(length) + r"}", value or ""))


def clamp_credit(value):
    try:
        v = float(value)
    except (TypeError, ValueError):
        return 0.0
    return max(0.0, min(CREDIT_MAX_SECONDS, v))


def rand_token(nbytes=16):
    return secrets.token_hex(nbytes)


def sha256_hex(data):
    return hashlib.sha256(data).hexdigest().upper()


class FriendEntry:
    def __init__(self, name="", peer_id="", host="", port=DEFAULT_PORT, cert_fp="",
                 token="", auto_share=True, grant_unlimited=False, online=False, idle=False):
        self.name = clean(name, 48)
        self.peer_id = clean(peer_id, 64).lower()
        self.host = clean(host, 128)
        self.port = int(port)
        self.cert_fp = clean(cert_fp, 64).upper()
        self.token = clean(token, 128)
        self.auto_share = bool(auto_share)
        self.grant_unlimited = bool(grant_unlimited)
        self.online = bool(online)
        self.idle = bool(idle)

    def to_config(self):
        return "|".join([
            self.name, self.peer_id, self.host, str(self.port), self.cert_fp,
            self.token, "1" if self.auto_share else "0",
            "1" if self.grant_unlimited else "0",
        ])

    @staticmethod
    def from_config(text):
        parts = text.split("|")
        if len(parts) < 8:
            return None
        try:
            port = int(parts[3])
            if port < 1 or port > 65535:
                return None
        except ValueError:
            return None
        f = FriendEntry(parts[0], parts[1], parts[2], port, parts[4], parts[5],
                        parts[6] != "0", parts[7] == "1")
        if not is_hex(f.peer_id, 32) or len(f.cert_fp) != 64 or not f.host or not f.token:
            return None
        if not f.name:
            f.name = f.host
        return f


class State:
    def __init__(self):
        self.port = DEFAULT_PORT
        self.peer_host = "127.0.0.1"
        self.peer_port = str(DEFAULT_PORT)
        self.token = "krill-" + rand_token(16)
        self.allow_peer = "127.0.0.1"
        self.cert_pin = ""
        self.idle_seconds = 120
        self.bench_seconds = 3
        self.idle_only = True
        self.worker_enabled = True
        self.auto_refresh = True
        self.loopback_only = True
        self.lend_when_friends_away = True
        self.auto_friend = True
        self.open_settings_on_start = True
        self.friend_dual_inactivity_randomization = False
        self.randomize_select = True
        self.auto_update_check = True
        self.run_in_background = False
        self.credit_seconds = 3600.0
        self.lent_seconds = 0.0
        self.borrowed_seconds = 0.0
        self.peer_id = rand_token(16)
        self.display_name = platform.node() or "Linux"
        self.friends = []
        self.friends_all_absent = False
        self.friends_online = 0
        self.accepted_disclaimer = False
        self.theme_name = "KRiLL Dark"
        self.accent = "#48b99b"
        self.last_seen_version = ""



def ensure_dirs():
    os.makedirs(CONFIG_DIR, exist_ok=True)
    os.makedirs(DATA_DIR, exist_ok=True)
    os.chmod(CONFIG_DIR, 0o700)
    os.chmod(DATA_DIR, 0o700)


def get_secret_key():
    ensure_dirs()
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="ascii") as fh:
            key = fh.read().strip()
        if len(key) >= 32:
            return key
    key = rand_token(32)
    with open(KEY_FILE, "w", encoding="ascii") as fh:
        fh.write(key)
    os.chmod(KEY_FILE, 0o600)
    return key


def openssl_encrypt(plain_bytes, key):
    env = dict(os.environ)
    env["KRiLL_PASS"] = key
    proc = subprocess.run(
        ["openssl", "enc", "-aes-256-cbc", "-pbkdf2", "-iter", "100000", "-salt",
         "-base64", "-A", "-pass", "env:KRiLL_PASS"],
        input=plain_bytes, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env,
    )
    if proc.returncode != 0:
        raise RuntimeError("openssl encrypt failed: " + proc.stderr.decode(errors="replace"))
    return proc.stdout.decode("ascii").strip()


def openssl_decrypt(enc_bytes, key):
    env = dict(os.environ)
    env["KRiLL_PASS"] = key
    proc = subprocess.run(
        ["openssl", "enc", "-d", "-aes-256-cbc", "-pbkdf2", "-iter", "100000",
         "-base64", "-A", "-pass", "env:KRiLL_PASS"],
        input=enc_bytes, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env,
    )
    if proc.returncode != 0:
        raise RuntimeError("openssl decrypt failed: " + proc.stderr.decode(errors="replace"))
    return proc.stdout


def save_config(state):
    ensure_dirs()
    key = get_secret_key()
    lines = [
        "port=" + str(state.port),
        "peerHost=" + state.peer_host,
        "peerPort=" + state.peer_port,
        "token=" + state.token,
        "allowPeer=" + state.allow_peer,
        "certPin=" + state.cert_pin,
        "idleSeconds=" + str(state.idle_seconds),
        "benchSeconds=" + str(state.bench_seconds),
        "idleOnly=" + ("1" if state.idle_only else "0"),
        "workerEnabled=" + ("1" if state.worker_enabled else "0"),
        "autoRefresh=" + ("1" if state.auto_refresh else "0"),
        "loopbackOnly=" + ("1" if state.loopback_only else "0"),
        "lendWhenFriendsAway=" + ("1" if state.lend_when_friends_away else "0"),
        "autoFriend=" + ("1" if state.auto_friend else "0"),
        "openSettingsOnStart=" + ("1" if state.open_settings_on_start else "0"),
        "friendDualInactivityRandomization=" + ("1" if state.friend_dual_inactivity_randomization else "0"),
        "randomizeSelect=" + ("1" if state.randomize_select else "0"),
        "autoUpdateCheck=" + ("1" if state.auto_update_check else "0"),
        "runInBackground=" + ("1" if state.run_in_background else "0"),
        "acceptedDisclaimer=" + ("1" if state.accepted_disclaimer else "0"),
        "creditSeconds=" + ("%.3f" % state.credit_seconds),
        "lentSeconds=" + ("%.3f" % state.lent_seconds),
        "borrowedSeconds=" + ("%.3f" % state.borrowed_seconds),
        "peerId=" + state.peer_id,
        "displayName=" + state.display_name,
        "themeName=" + state.theme_name,
        "accent=" + state.accent,
        "lastSeenVersion=" + state.last_seen_version,
    ]
    for friend in state.friends:
        lines.append("friend=" + friend.to_config())
    enc = openssl_encrypt(("\r\n".join(lines)).encode("utf-8"), key)
    with open(CONFIG_ENC, "w", encoding="ascii") as fh:
        fh.write(enc)
    os.chmod(CONFIG_ENC, 0o600)
    try:
        if os.path.exists(CONFIG_PLAIN):
            os.remove(CONFIG_PLAIN)
    except OSError:
        pass


def read_config_lines():
    ensure_dirs()
    key = get_secret_key()
    try:
        if os.path.exists(CONFIG_ENC):
            with open(CONFIG_ENC, "r", encoding="ascii") as fh:
                return openssl_decrypt(fh.read().strip().encode("ascii"), key).decode("utf-8")
        if os.path.exists(CONFIG_PLAIN):
            with open(CONFIG_PLAIN, "r", encoding="utf-8") as fh:
                return fh.read()
    except Exception as exc:
        sys.stderr.write("[WARN] Config load error: %s\n" % exc)
    return ""


def load_config(state):
    text = read_config_lines()
    d = {}
    for line in text.splitlines():
        if "=" not in line:
            continue
        k, v = line.split("=", 1)
        k, v = k.strip(), v.strip()
        if k == "friend":
            f = FriendEntry.from_config(v)
            if f:
                d["friend:" + f.peer_id] = f
        else:
            d[k] = v
    if "port" in d:
        try:
            state.port = int(d["port"])
        except ValueError:
            pass
    for key, attr in [("peerHost", "peer_host"), ("peerPort", "peer_port"), ("token", "token"),
                      ("allowPeer", "allow_peer"), ("certPin", "cert_pin"),
                      ("displayName", "display_name"), ("themeName", "theme_name"),
                      ("accent", "accent"), ("lastSeenVersion", "last_seen_version")]:
        if key in d and d[key]:
            setattr(state, attr, clean(d[key], 256))
    for key, attr, lo, hi in [("idleSeconds", "idle_seconds", 15, 3600),
                              ("benchSeconds", "bench_seconds", 1, 3600)]:
        if key in d:
            try:
                setattr(state, attr, max(lo, min(hi, int(d[key]))))
            except ValueError:
                pass
    for key, attr in [("idleOnly", "idle_only"), ("workerEnabled", "worker_enabled"),
                      ("autoRefresh", "auto_refresh"), ("loopbackOnly", "loopback_only"),
                      ("lendWhenFriendsAway", "lend_when_friends_away"), ("autoFriend", "auto_friend"),
                      ("openSettingsOnStart", "open_settings_on_start"),
                      ("friendDualInactivityRandomization", "friend_dual_inactivity_randomization"),
                      ("randomizeSelect", "randomize_select"), ("autoUpdateCheck", "auto_update_check"),
                      ("runInBackground", "run_in_background"), ("acceptedDisclaimer", "accepted_disclaimer")]:
        if key in d:
            setattr(state, attr, d[key] != "0")
    for key, attr in [("creditSeconds", "credit_seconds"), ("lentSeconds", "lent_seconds"),
                      ("borrowedSeconds", "borrowed_seconds")]:
        if key in d:
            try:
                setattr(state, attr, max(0.0, float(d[key])))
            except ValueError:
                pass
    state.credit_seconds = clamp_credit(state.credit_seconds)
    if "peerId" in d and is_hex(d["peerId"], 32):
        state.peer_id = d["peerId"]
    state.friends = [v for k, v in d.items() if k.startswith("friend:")][:50]


def cert_fingerprint(cert_pem):
    return sha256_hex(ssl.PEM_cert_to_DER_cert(cert_pem))


def ensure_cert():
    ensure_dirs()
    if os.path.exists(CERT_FILE) and os.path.exists(CERT_KEY_FILE):
        try:
            with open(CERT_FILE, "r", encoding="ascii") as fh:
                return cert_fingerprint(fh.read())
        except Exception:
            pass
    proc = subprocess.run(
        ["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
         "-keyout", CERT_KEY_FILE, "-out", CERT_FILE, "-days", "365",
         "-subj", "/CN=KRiLL-ShareSpecs/O=KRiLL/C=US", "-sha256"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    if proc.returncode != 0:
        raise RuntimeError("openssl cert generation failed: " + proc.stderr.decode(errors="replace"))
    os.chmod(CERT_KEY_FILE, 0o600)
    os.chmod(CERT_FILE, 0o600)
    with open(CERT_FILE, "r", encoding="ascii") as fh:
        return cert_fingerprint(fh.read())


def get_idle_seconds():
    tool = shutil.which("xprintidle")
    if tool:
        try:
            out = subprocess.check_output([tool], timeout=2).decode().strip()
            return max(0, int(out) // 1000)
        except Exception:
            pass
    return None


def get_gpu_info():
    gpus = []
    lspci = shutil.which("lspci")
    if lspci:
        try:
            out = subprocess.check_output([lspci], timeout=3, stderr=subprocess.DEVNULL).decode(errors="replace")
            for line in out.splitlines():
                if "VGA" in line or "3D" in line or "Display" in line:
                    gpus.append(line.split(":", 1)[-1].strip())
        except Exception:
            pass
    nvsmi = shutil.which("nvidia-smi")
    if nvsmi:
        try:
            out = subprocess.check_output([nvsmi, "--query-gpu=name,memory.total,utilization.gpu", "--format=csv,noheader,nounits"], timeout=3, stderr=subprocess.DEVNULL).decode(errors="replace")
            for line in out.splitlines():
                line=line.strip()
                if line:
                    gpus.append("NVIDIA " + line)
        except Exception:
            pass
    if not gpus:
        return "Unknown GPU"
    seen=set(); out=[]
    for g in gpus:
        k=g.lower()
        if k not in seen:
            seen.add(k); out.append(g)
    return " | ".join(out[:3])


def get_local_specs():
    cpu = "Unknown CPU"
    try:
        with open("/proc/cpuinfo", "r", encoding="utf-8", errors="replace") as fh:
            for line in fh:
                if line.startswith("model name"):
                    cpu = line.split(":", 1)[1].strip()
                    break
    except OSError:
        pass
    cores = os.cpu_count() or 1
    ram_total = ram_avail = 0.0
    try:
        info = {}
        with open("/proc/meminfo", "r", encoding="utf-8") as fh:
            for line in fh:
                parts = line.split(":")
                if len(parts) == 2:
                    info[parts[0].strip()] = parts[1].strip().split()[0]
        ram_total = float(info.get("MemTotal", 0)) / 1024.0 / 1024.0
        ram_avail = float(info.get("MemAvailable", info.get("MemFree", 0))) / 1024.0 / 1024.0
    except (OSError, ValueError, IndexError):
        pass
    gpu = get_gpu_info()
    return cpu, cores, ram_total, ram_avail, gpu


def get_lan_ip():
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.connect(("8.8.8.8", 80))
        ip = sock.getsockname()[0]
        sock.close()
        return ip
    except OSError:
        return "127.0.0.1"


def find_krill_settings():
    candidates = [
        Path(os.path.expanduser("~")) / ".config" / "KRiLL" / "krill_settings.json",
        Path("C:/KRiLL/utility/krill_settings.ini"),
        Path("/mnt/c/KRiLL/utility/krill_settings.ini"),
    ]
    for c in candidates:
        if c.exists():
            return c
    return None


def load_krill_theme(state):
    path = find_krill_settings()
    if not path:
        return False
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
        if path.suffix.lower() == ".json":
            obj = json.loads(text)
            accent = clean(obj.get("accent", obj.get("accentHex", state.accent)), 32)
            dark = obj.get("dark_mode", True)
            state.theme_name = "KRiLL " + ("Dark" if dark else "Light")
            if re.fullmatch(r"#?[0-9a-fA-F]{6}", accent or ""):
                state.accent = accent if accent.startswith("#") else ("#" + accent)
            return True
        vals = {}
        for line in text.splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                vals[k.strip().lower()] = v.strip()
        dark = vals.get("darkmode", "true").lower() == "true"
        r = int(vals.get("accentr", "72")); g = int(vals.get("accentg", "185")); b = int(vals.get("accentb", "155"))
        state.accent = "#%02x%02x%02x" % (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))
        state.theme_name = ("KRiLL Dark" if dark else "KRiLL Light") + " / " + vals.get("accentname", "Accent")
        return True
    except Exception:
        return False


def check_github_update():
    url = "https://api.github.com/repos/kittywantswing/KRiLL-.BAT-runner/releases/latest"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "KRiLL-ShareSpecs/1.4-Linux"})
        with urllib.request.urlopen(req, timeout=4) as resp:
            obj = json.loads(resp.read().decode("utf-8", errors="replace"))
        return {"tag": clean(obj.get("tag_name", ""), 64), "name": clean(obj.get("name", ""), 120), "url": clean(obj.get("html_url", GITHUB_URL), 300)}
    except Exception as exc:
        return {"error": str(exc), "url": GITHUB_URL}


def json_get(text, key):
    try:
        obj = json.loads(text)
        return obj.get(key, "")
    except Exception:
        m = re.search(r'"' + re.escape(key) + r'"\s*:\s*("(?:\\.|[^"\\])*"|[^,}\]]+)', text or "")
        if not m:
            return ""
        val = m.group(1)
        if val.startswith('"'):
            return val[1:-1].replace('\\"', '"').replace("\\\\", "\\")
        return val


def summarize_peer_json(text):
    return (
        "Peer: %s (%s)\nCPU: %s (%s cores)\nGPU: %s\nRAM: %s / %s GB free/total\nIdle: %ss | available now: %s | peer credit: %ss | TLS: %s\nLast resource result: %s"
        % (json_get(text, "machine"), json_get(text, "peerId"), json_get(text, "cpu"),
           json_get(text, "cpuCores") or "?", json_get(text, "gpu"), json_get(text, "ramAvailGb"), json_get(text, "ramTotalGb"),
           json_get(text, "idleSeconds"), json_get(text, "shareAvailable"),
           json_get(text, "creditSeconds"), json_get(text, "tls"), json_get(text, "lastBench"))
    )


class App:
    def __init__(self, headless=False):
        self.requested_resource = "cpu"
        self.state = State()
        load_config(self.state)
        try:
            self.fingerprint = ensure_cert()
        except Exception as exc:
            raise RuntimeError("TLS certificate unavailable: " + str(exc))
        self.log_lines = []
        self.lock = threading.Lock()
        self.rate_lock = threading.Lock()
        self.request_times = {}
        self.running = False
        self.server_sock = None
        self.server_thread = None
        self.active_connections = 0
        self.worker_busy = False
        self.worker_last_result = "none"
        self.last_peer_fingerprint = ""
        self.last_peer_json = ""
        self.last_local_json = ""
        self.last_presence_check = 0.0
        self.idle_available = get_idle_seconds() is not None
        self.ssl_ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        self.ssl_ctx.load_cert_chain(CERT_FILE, CERT_KEY_FILE)
        self.client_ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        self.client_ctx.check_hostname = False
        self.client_ctx.verify_mode = ssl.CERT_NONE
        self.tk_root = None
        self.ui = None
        self.log("KRiLL Share Your Specs v" + VERSION + " ready | PeerID=" + self.state.peer_id)
        self.log("Cert SHA-256: " + self.fingerprint)
        if not self.idle_available:
            self.log("[WARN] Idle detector unavailable (install xprintidle); idle-only sharing will stay BLOCKED.")

    def log(self, msg):
        line = "[%s] %s" % (time.strftime("%H:%M:%S"), msg)
        with self.lock:
            self.log_lines.append(line)
            if len(self.log_lines) > 400:
                self.log_lines = self.log_lines[-300:]
        if self.ui:
            self.ui.on_log(line)
        else:
            print(line, flush=True)

    def idle_seconds(self):
        val = get_idle_seconds()
        return val if val is not None else 0

    def can_share_now(self):
        s = self.state
        if not self.running or self.worker_busy:
            return False
        if s.idle_only:
            idle = get_idle_seconds()
            if idle is None or idle < s.idle_seconds:
                return False
        return True

    def can_lend_to_others_now(self):
        s = self.state
        return s.lend_when_friends_away and s.friends_all_absent

    def build_status_json(self):
        s = self.state
        cpu, cores, ram_total, ram_avail, gpu = get_local_specs()
        idle = get_idle_seconds()
        data = {
            "protocol": PROTOCOL, "app": APP_NAME, "version": VERSION, "os": "linux",
            "peerId": s.peer_id, "machine": s.display_name,
            "cpu": cpu, "cpuCores": cores,
            "ramTotalGb": round(ram_total, 2), "ramAvailGb": round(ram_avail, 2),
            "gpu": gpu, "certSha256": self.fingerprint, "tls": True,
            "idleSeconds": idle if idle is not None else -1,
            "idleThresholdSeconds": s.idle_seconds,
            "shareAvailable": self.can_share_now(),
            "workerEnabled": s.worker_enabled,
            "lendWhenFriendsAway": s.lend_when_friends_away,
            "friendsAllAbsent": s.friends_all_absent,
            "autoFriend": s.auto_friend,
            "randomizeSelect": s.randomize_select,
            "friendDualInactivityRandomization": s.friend_dual_inactivity_randomization,
            "friendsOnline": s.friends_online,
            "friendCount": len(s.friends),
            "creditSeconds": max(0, math.floor(s.credit_seconds)),
            "borrowCapSeconds": BORROW_CAP_SECONDS,
            "earnedBySharing": True,
            "resources": ["cpu", "ram", "gpu-info"],
            "lastBench": self.worker_last_result,
            "timestampUtc": datetime.now(timezone.utc).isoformat(),
        }
        self.last_local_json = json.dumps(data)
        return self.last_local_json

    def build_friend_code(self):
        s = self.state
        return "|".join(["KRF1", s.display_name, s.peer_id, get_lan_ip(),
                         str(s.port), self.fingerprint, s.token])

    def parse_friend_code(self, code):
        parts = (code or "").strip().split("|")
        if len(parts) < 7 or parts[0] != "KRF1":
            return None
        try:
            port = int(parts[4])
        except ValueError:
            return None
        if port < 1 or port > 65535:
            return None
        f = FriendEntry(parts[1], parts[2], parts[3], port, parts[5], parts[6])
        if not is_hex(f.peer_id, 32) or not is_hex(f.cert_fp, 64) or not f.host or not f.token:
            return None
        if not f.name:
            f.name = f.host
        return f

    def add_friend(self, code, auto_share=True):
        f = self.parse_friend_code(code)
        if not f:
            return None
        f.auto_share = auto_share
        f.grant_unlimited = False
        with self.lock:
            self.state.friends = [x for x in self.state.friends if x.peer_id != f.peer_id]
            if len(self.state.friends) >= 50:
                return None
            self.state.friends.append(f)
            token_changed = self.state.token != f.token
            if token_changed:
                self.state.token = f.token
        save_config(self.state)
        self.log("Friend added: %s (%s:%d)%s" % (f.name, f.host, f.port,
                 " | pairing token adopted from friend code" if token_changed else ""))
        self.presence_check_async()
        return f

    def remove_friend(self, peer_id):
        with self.lock:
            self.state.friends = [x for x in self.state.friends if x.peer_id != peer_id]
        save_config(self.state)
        self.log("Friend removed: " + peer_id[:8])

    def find_friend(self, peer_id):
        for f in self.state.friends:
            if f.peer_id == peer_id:
                return f
        return None

    def choose_friend_for_share(self, candidates):
        s = self.state
        idle = get_idle_seconds()
        dual_idle = s.friend_dual_inactivity_randomization and s.idle_only and idle is not None and idle >= s.idle_seconds
        pool = [f for f in candidates if f.auto_share and (not dual_idle or f.idle)]
        if not pool:
            return None
        if not s.randomize_select:
            return pool[0]
        return random.choice(pool)

    def randomize_peer_select(self):
        s = self.state
        idle = get_idle_seconds()
        dual_idle = s.friend_dual_inactivity_randomization and s.idle_only and idle is not None and idle >= s.idle_seconds
        cands = [f for f in s.friends if f.online and (not dual_idle or f.idle)]
        chosen = self.choose_friend_for_share(cands)
        if not chosen:
            self.log("Randomize select: no eligible online friend" + (" (dual idle required)" if dual_idle else ""))
            return None
        s.peer_host = chosen.host
        s.peer_port = str(chosen.port)
        s.cert_pin = chosen.cert_fp
        s.allow_peer = chosen.host
        s.token = chosen.token
        save_config(s)
        self.log("Randomize select chose: %s (%s:%d)" % (chosen.name, chosen.host, chosen.port))
        return chosen

    def authorize_peer(self, remote_ip, friend):
        s = self.state
        if friend is not None:
            return friend.auto_share
        if s.allow_peer == "*":
            return self.can_lend_to_others_now()
        for p in re.split(r"[,; ]+", s.allow_peer.strip().lower()):
            if not p:
                continue
            if p == remote_ip.lower() or p == "localhost" and remote_ip in ("127.0.0.1", "::1"):
                return True
        return False

    def check_borrower_credit(self, qs, friend):
        try:
            reported = float(qs.get("credit", ["0"])[0])
        except ValueError:
            reported = 0.0
        # credit is earned by sharing your resources; no manual grant/override
        return reported > 0

    def record_lend(self, seconds, remote_ip, who):
        earned = max(1.0, float(seconds) * EARN_RATIO)
        with self.lock:
            self.state.lent_seconds += seconds
            self.state.credit_seconds = clamp_credit(self.state.credit_seconds + earned)
        save_config(self.state)
        self.log("SHARED %ds with %s (%s) | you earned %ds credit | credit now %ds" % (
            seconds, who, remote_ip, math.floor(earned), math.floor(self.state.credit_seconds)))

    def record_borrow(self, seconds, who):
        with self.lock:
            self.state.credit_seconds = max(0.0, self.state.credit_seconds - seconds)
            self.state.borrowed_seconds += seconds
        save_config(self.state)
        self.log("BORROWED %ds from %s | credit now %ds" % (seconds, who, math.floor(self.state.credit_seconds)))

    def run_cpu_bench(self, seconds):
        return self.run_resource_workload(seconds, "cpu", 256)

    def run_resource_workload(self, seconds, resource="cpu", amount_mb=256):
        if self.worker_busy:
            return "busy"
        self.worker_busy = True
        resource = (resource or "cpu").lower()
        if resource not in ("cpu", "ram", "gpu"):
            resource = "cpu"
        try:
            start = time.monotonic()
            if resource == "ram":
                amount_mb = max(64, min(MAX_RAM_MB, int(amount_mb or 256)))
                blocks = []
                chunk = 1024 * 1024
                touched = 0
                stop = start + seconds
                try:
                    for _ in range(amount_mb):
                        b = bytearray(chunk)
                        for i in range(0, chunk, 4096):
                            b[i] = (i + touched) & 255
                        blocks.append(b)
                        touched += 1
                        if time.monotonic() >= stop:
                            break
                    while time.monotonic() < stop:
                        for b in blocks[:32]:
                            b[0] = (b[0] + 1) & 255
                        touched += 1
                        time.sleep(0.01)
                finally:
                    del blocks
                elapsed = max(0.001, time.monotonic() - start)
                self.worker_last_result = "resource=ram mb=%d touched=%dMB s=%.2f" % (amount_mb, touched, elapsed)
            elif resource == "gpu":
                gpu = get_gpu_info()
                threads = max(1, min(4, (os.cpu_count() or 1)))
                stop = start + seconds
                ops = [0] * threads
                def gwork(idx):
                    x = float(idx + 1)
                    count = 0
                    buf = [0.1] * 4096
                    while time.monotonic() < stop:
                        for i in range(0, len(buf), 16):
                            buf[i] = math.sqrt(abs(buf[i] * 1.0001 + x)) + math.sin(x)
                            x += 0.0001
                        count += len(buf) // 16
                    ops[idx] = count
                ts = [threading.Thread(target=gwork, args=(i,), daemon=True) for i in range(threads)]
                for t in ts: t.start()
                for t in ts: t.join(seconds + 5)
                elapsed = max(0.001, time.monotonic() - start)
                total = sum(ops)
                self.worker_last_result = "resource=gpu gpu=\"%s\" threads=%d s=%.2f ops=%d ops/s=%d" % (
                    gpu.replace('"',"'")[:180], threads, elapsed, total, int(total/elapsed))
            else:
                threads = max(1, min(8, (os.cpu_count() or 1) // 2))
                stop = start + seconds
                ops = [0] * threads
                def work(idx):
                    x = random.random() + 0.1
                    count = 0
                    while time.monotonic() < stop:
                        x = math.sqrt(x * 1.000001 + 0.12345) + math.sin(x) + math.cos(x * 0.7)
                        if x > 1000000:
                            x = x % 1000 + 0.1
                        count += 1
                    ops[idx] = count
                ts = [threading.Thread(target=work, args=(i,), daemon=True) for i in range(threads)]
                for t in ts: t.start()
                for t in ts: t.join(seconds + 5)
                elapsed = max(0.001, time.monotonic() - start)
                total = sum(ops)
                self.worker_last_result = "resource=cpu threads=%d s=%.2f ops=%d ops/s=%d" % (
                    threads, elapsed, total, int(total / elapsed))
            self.log("Resource workload done: " + self.worker_last_result)
            return self.worker_last_result
        finally:
            self.worker_busy = False

    def rate_allowed(self, ip):
        now = time.monotonic()
        with self.rate_lock:
            times = self.request_times.setdefault(ip, [])
            while times and now - times[0] > 60.0:
                times.pop(0)
            if len(times) >= MAX_REQ_PER_MIN:
                return False
            times.append(now)
            return True

    def handle_friend_request(self, qs, remote_ip, conn):
        s = self.state
        if not s.auto_friend:
            self.write_http(conn, 403, {"error": "auto friend requests disabled"})
            return
        pid = clean(qs.get("peerId", [""])[0], 64).lower()
        name = clean(qs.get("name", [""])[0], 48)
        host = clean(qs.get("host", [remote_ip])[0], 128)
        fp = clean(qs.get("certFp", [""])[0], 64).upper()
        try:
            port = int(qs.get("port", [str(DEFAULT_PORT)])[0])
        except ValueError:
            port = 0
        if not is_hex(pid, 32) or not is_hex(fp, 64) or pid == s.peer_id or port < 1 or port > 65535:
            self.write_http(conn, 400, {"error": "bad peerId/certFp/port"})
            return
        f = FriendEntry(name or host, pid, host, port, fp, s.token, True, False, True, False)
        added = False
        with self.lock:
            if not any(x.peer_id == pid for x in s.friends) and len(s.friends) < 50:
                s.friends.append(f)
                added = True
        if added:
            save_config(s)
            self.log("Auto-friended %s (%s:%d)" % (f.name, f.host, f.port))
        self.write_http(conn, 200, {"ok": True, "added": added, "peerId": s.peer_id})

    def handle_client(self, conn, addr):
        try:
            conn.settimeout(10)
            tls = self.ssl_ctx.wrap_socket(conn, server_side=True)
            try:
                raw = b""
                while len(raw) < MAX_HEADER_BYTES:
                    chunk = tls.recv(1)
                    if not chunk:
                        break
                    raw += chunk
                    if raw.endswith(b"\r\n\r\n"):
                        break
                lines = raw.decode("ascii", errors="replace").split("\r\n")
                parts = lines[0].split(" ") if lines else []
                method = parts[0].upper() if parts else ""
                target = parts[1] if len(parts) > 1 else ""
                remote_ip = addr[0]
                self.log("TLS %s %s from %s [%s]" % (method, target, remote_ip, tls.cipher()[0] if tls.cipher() else "?"))
                if method != "GET":
                    self.write_http(tls, 405, {"error": "GET only"})
                    return
                if not self.rate_allowed(remote_ip):
                    self.write_http(tls, 429, {"error": "rate limit exceeded"})
                    return
                parsed = urllib.parse.urlsplit(target)
                path = parsed.path.lower()
                qs = urllib.parse.parse_qs(parsed.query)
                token = qs.get("token", [""])[0]
                peer_id = clean(qs.get("peerId", [""])[0], 64).lower()
                if token != self.state.token:
                    self.log("Denied %s (bad token)" % remote_ip)
                    self.write_http(tls, 403, {"error": "bad token"})
                    return
                if path in ("/krill-share/friend-request", "/friend-request"):
                    self.handle_friend_request(qs, remote_ip, tls)
                    return
                friend = self.find_friend(peer_id) if peer_id else None
                if friend is None:
                    online_friends = [f for f in self.state.friends if f.auto_share and f.online]
                    friend = self.choose_friend_for_share(online_friends)
                s = self.state
                idle = get_idle_seconds()
                if (friend is not None and s.friend_dual_inactivity_randomization and s.idle_only
                        and idle is not None and idle >= s.idle_seconds and not friend.idle):
                    friend = None
                if not self.authorize_peer(remote_ip, friend):
                    self.log("Denied %s (not friend / not allowed / friends present)" % remote_ip)
                    self.write_http(tls, 403, {"error": "peer not allowed"})
                    return
                if path in ("/krill-share/status", "/status"):
                    self.write_http(tls, 200, self.build_status_json())
                    return
                if path in ("/krill-share/bench", "/bench", "/krill-share/resource", "/resource"):
                    if not s.worker_enabled:
                        self.write_http(tls, 403, {"error": "resource sharing disabled by host"})
                        return
                    if not self.can_share_now():
                        self.write_http(tls, 409, {"error": "not available (not idle/busy/stopped)"})
                        return
                    try:
                        seconds = int(qs.get("seconds", ["3"])[0])
                    except ValueError:
                        seconds = 3
                    seconds = max(1, min(3600, int(min(seconds, BORROW_CAP_SECONDS))))
                    resource = clean(qs.get("resource", ["cpu"])[0], 16).lower() or "cpu"
                    try:
                        amount_mb = int(qs.get("mb", ["256"])[0])
                    except ValueError:
                        amount_mb = 256
                    if not self.check_borrower_credit(qs, friend):
                        self.write_http(tls, 402, {"error": "credit exhausted - share your resources to earn more credit (usage-based)"})
                        return
                    result = self.run_resource_workload(seconds, resource, amount_mb)
                    if result == "busy":
                        self.write_http(tls, 409, {"error": "busy"})
                        return
                    self.record_lend(seconds, remote_ip, friend.name if friend else "other")
                    self.write_http(tls, 200, {
                        "protocol": PROTOCOL, "ok": True, "peerId": s.peer_id,
                        "certSha256": self.fingerprint, "benchSeconds": seconds, "resource": resource,
                        "result": result, "timestampUtc": datetime.now(timezone.utc).isoformat(),
                    })
                    return
                if path in ("/krill-share/info", "/info"):
                    self.write_http(tls, 200, {
                        "protocol": PROTOCOL, "tls": True, "peerId": s.peer_id,
                        "certSha256": self.fingerprint,
                        "creditSeconds": math.floor(s.credit_seconds),
                        "resources": ["cpu", "ram", "gpu-info"],
                        "endpoints": ["/krill-share/status", "/krill-share/bench", "/krill-share/resource", "/krill-share/friend-request"],
                    })
                    return
                self.write_http(tls, 404, {"error": "not found"})
            finally:
                try:
                    tls.close()
                except Exception:
                    pass
        except Exception as exc:
            self.log("TLS handler: " + str(exc))
        finally:
            with self.lock:
                self.active_connections = max(0, self.active_connections - 1)
            try:
                conn.close()
            except Exception:
                pass

    def write_http(self, conn, status, obj):
        body = obj.encode("utf-8") if isinstance(obj, str) else json.dumps(obj).encode("utf-8")
        reason = STATUS_REASONS.get(status, "Error")
        head = ("HTTP/1.1 %d %s\r\nContent-Type: application/json; charset=utf-8\r\n"
                "Content-Length: %d\r\nConnection: close\r\nX-KRiLL-Protocol: %s\r\n\r\n"
                % (status, reason, len(body), PROTOCOL)).encode("ascii")
        try:
            conn.sendall(head + body)
        except OSError:
            pass

    def start_server(self):
        if self.running:
            return False
        s = self.state
        if s.port < 1 or s.port > 65535:
            self.log("Invalid port")
            return False
        if len(s.token) < 16:
            self.log("Shared token too weak (minimum 16 chars)")
            return False
        try:
            bind = "127.0.0.1" if s.loopback_only else "0.0.0.0"
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            sock.bind((bind, s.port))
            sock.listen(8)
            sock.settimeout(0.5)
            self.server_sock = sock
            self.running = True
            with self.rate_lock:
                self.request_times.clear()
            self.server_thread = threading.Thread(target=self.server_loop, daemon=True)
            self.server_thread.start()
            self.log("HTTPS host STARTED on %s:%d | PeerID=%s" % (bind, s.port, s.peer_id))
            return True
        except OSError as exc:
            self.log("Start failed: " + str(exc))
            return False

    def server_loop(self):
        while self.running and self.server_sock:
            try:
                conn, addr = self.server_sock.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            with self.lock:
                if self.active_connections >= MAX_CONCURRENT:
                    self.log("Rejected (concurrency cap %d)" % MAX_CONCURRENT)
                    try:
                        conn.close()
                    except OSError:
                        pass
                    continue
                self.active_connections += 1
            threading.Thread(target=self.handle_client, args=(conn, addr), daemon=True).start()

    def stop_server(self):
        self.running = False
        if self.server_sock:
            try:
                self.server_sock.close()
            except OSError:
                pass
            self.server_sock = None
        self.log("HTTPS host stopped.")

    def http_get_tls(self, host, port, path, pin, timeout=15):
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        with socket.create_connection((host, port), timeout=timeout) as raw:
            raw.settimeout(timeout)
            with ctx.wrap_socket(raw, server_hostname=host) as tls:
                der = tls.getpeercert(binary_form=True)
                fp = sha256_hex(der) if der else ""
                self.last_peer_fingerprint = fp
                if pin and fp != pin.upper():
                    raise ssl.SSLCertVerificationError("cert pin mismatch: " + fp)
                if not pin:
                    self.log("WARNING: unpinned self-signed cert accepted: %s (verify then pin)" % fp)
                request = ("GET %s HTTP/1.1\r\nHost: %s:%d\r\nConnection: close\r\n"
                           "User-Agent: KRiLL-ShareSpecs/1.3-Linux\r\n\r\n" % (path, host, port))
                tls.sendall(request.encode("ascii"))
                data = b""
                while True:
                    chunk = tls.recv(16384)
                    if not chunk:
                        break
                    data += chunk
                    if len(data) > 1048576:
                        break
        head, _, body = data.partition(b"\r\n\r\n")
        first = head.decode("ascii", errors="replace").split("\r\n")[0]
        if " 200" not in first:
            raise RuntimeError(first.strip())
        return body.decode("utf-8", errors="replace").strip()

    def fetch_peer(self, is_bench=False, resource=None):
        s = self.state
        host, port = s.peer_host.strip(), s.peer_port.strip()
        try:
            pnum = int(port)
        except ValueError:
            self.log("Invalid peer port")
            return None
        pin = s.cert_pin.replace(":", "").replace(" ", "").upper()
        path = ("/krill-share/resource?token=" if is_bench else "/krill-share/status?token=")
        path += urllib.parse.quote(s.token, safe="")
        path += "&peerId=" + urllib.parse.quote(s.peer_id, safe="")
        path += "&credit=" + str(math.floor(s.credit_seconds))
        if is_bench:
            if s.credit_seconds <= 0:
                self.log("Borrow blocked: credit exhausted (share your resources to earn more)")
                return None
            s.bench_seconds = max(1, min(BORROW_CAP_SECONDS, int(math.floor(s.credit_seconds)), int(s.bench_seconds)))
            resource = (resource or getattr(self, "requested_resource", "cpu") or "cpu").lower()
            if resource not in ("cpu", "ram", "gpu"):
                resource = "cpu"
            path += "&seconds=" + str(s.bench_seconds) + "&resource=" + urllib.parse.quote(resource, safe="") + "&mb=256"
        self.log("TLS GET https://%s:%d%s" % (host, pnum, path.replace(s.token, "<TOKEN>")))
        try:
            body = None
            try:
                body = self.http_get_tls(host, pnum, path, pin,
                                         timeout=(s.bench_seconds * 1000 + 15000) / 1000.0 if is_bench else 15)
            except Exception as first_exc:
                # backward compat with older peers that only support /bench
                if is_bench and '/krill-share/resource?' in path:
                    alt = path.replace('/krill-share/resource?', '/krill-share/bench?', 1)
                    body = self.http_get_tls(host, pnum, alt, pin,
                                             timeout=(s.bench_seconds * 1000 + 15000) / 1000.0)
                else:
                    raise first_exc
            self.last_peer_json = body
            if is_bench:
                self.record_borrow(s.bench_seconds, host)
            summary = ("Resource result: " + (json_get(body, "result") or body)) if is_bench else summarize_peer_json(body)
            summary += "\nCert SHA-256: %s %s" % (self.last_peer_fingerprint,
                       "[PIN MATCHED]" if pin else "[unpinned]")
            self.log(summary.replace("\n", " | "))
            return summary
        except Exception as exc:
            self.log("TLS peer error: " + str(exc))
            return "Peer error: " + str(exc)

    def send_friend_request(self):
        s = self.state
        host = s.peer_host.strip()
        try:
            pnum = int(s.peer_port.strip())
        except ValueError:
            self.log("Invalid peer port")
            return None
        pin = s.cert_pin.replace(":", "").replace(" ", "").upper()
        if not pin:
            self.log("Enter the peer's cert SHA-256 pin first")
            return None
        path = ("/krill-share/friend-request?token=" + urllib.parse.quote(s.token, safe="")
                + "&peerId=" + urllib.parse.quote(s.peer_id, safe="")
                + "&name=" + urllib.parse.quote(s.display_name, safe="")
                + "&host=" + urllib.parse.quote(get_lan_ip(), safe="")
                + "&port=" + str(s.port)
                + "&certFp=" + urllib.parse.quote(self.fingerprint, safe=""))
        try:
            body = self.http_get_tls(host, pnum, path, pin, 10)
            self.log("Friend request response: " + body)
            try:
                obj = json.loads(body)
                if obj.get("ok"):
                    # auto-add requester side as friend for easy connect
                    pass
            except Exception:
                pass
            self.presence_check_async()
            return body
        except Exception as exc:
            self.log("Friend request failed: " + str(exc))
            return None

    def presence_check_async(self):
        threading.Thread(target=self.presence_check, daemon=True).start()

    def presence_check(self):
        self.last_presence_check = time.time()
        s = self.state
        online = 0
        for f in list(s.friends):
            was = f.online
            try:
                path = "/krill-share/status?token=" + urllib.parse.quote(f.token, safe="") + "&peerId=" + urllib.parse.quote(s.peer_id, safe="")
                resp = self.http_get_tls(f.host, f.port, path, f.cert_fp, 4)
                f.online = json_get(resp, "protocol") == PROTOCOL
                f.idle = str(json_get(resp, "shareAvailable")).lower() == "true"
            except Exception:
                f.online = False
                f.idle = False
            if f.online:
                online += 1
            if f.online != was:
                self.log("Friend %s is %s" % (f.name, "ONLINE" if f.online else "absent/offline"))
        s.friends_online = online
        s.friends_all_absent = len(s.friends) >= 2 and online == 0
        save_config(s)
        if self.ui:
            self.ui.on_state_changed()

    def safety_audit(self):
        s = self.state
        idle = get_idle_seconds()
        krill = find_krill_settings()
        checks = [
            ("OK" if krill else "INFO", "KRiLL install/settings detected: %s" % (str(krill) if krill else "not found (standalone ok)")),
            ("OK" if is_hex(self.fingerprint, 64) else "FAIL",
             "TLS 2048-bit cert with SHA-256 pin (%s...)" % self.fingerprint[:12]),
            ("OK" if len(s.token) >= 16 else "FAIL",
             "Shared pairing token strength: %d chars (min 16)" % len(s.token)),
            ("OK" if (s.idle_only and idle is not None) else "WARN",
             "Idle-only gate: %s (threshold %ds, detector %s)" % (
                 "ON" if s.idle_only else "OFF", s.idle_seconds,
                 "OK" if idle is not None else "MISSING - install xprintidle")),
            ("OK", "TLS-only transport (no plaintext HTTP), GET-only, header cap %d bytes" % MAX_HEADER_BYTES),
            ("OK", "Limits: max %d concurrent TLS conns, %d req/min per IP" % (MAX_CONCURRENT, MAX_REQ_PER_MIN)),
            ("OK", "No remote shell / arbitrary code execution endpoints"),
            ("OK", "Friend cert SHA-256 pinning + input sanitization (max 50 friends)"),
            ("OK", "Startup safety warning/disclaimer before main menu"),
            ("OK" if os.path.exists(CONFIG_ENC) else "INFO",
             "Encrypted config (%s)" % ("present, mode %o" % (os.stat(CONFIG_ENC).st_mode & 0o777) if os.path.exists(CONFIG_ENC) else "created on save")),
            ("INFO", "Firewall (read-only): " + (self.read_firewall_status())),
            ("INFO", "RandomizeSelect=%s | FriendDualInactivityRandomization=%s | OpenSettingsOnStart=%s | AutoUpdateCheck=%s | Background=%s" % (
                s.randomize_select, s.friend_dual_inactivity_randomization, s.open_settings_on_start, s.auto_update_check, s.run_in_background)),
            ("INFO", "Credit is earned by sharing resources (usage-based). No manual grant needed."),
        ]
        return checks

    def read_firewall_status(self):
        for cmd in (["ufw", "status"], ["firewall-cmd", "--state"]):
            tool = shutil.which(cmd[0])
            if tool:
                try:
                    out = subprocess.check_output([tool] + cmd[1:], timeout=3,
                                                  stderr=subprocess.DEVNULL).decode(errors="replace").strip()
                    return out.splitlines()[0][:90]
                except Exception:
                    pass
        return "unable to query (check your system firewall manually)"


def show_warning_cli():
    print("=" * 72)
    print(" KRiLL SHARE YOUR SPECS - IMPORTANT SAFETY WARNING")
    print("=" * 72)
    print(WARNING_TEXT)
    print("=" * 72)
    if not sys.stdin.isatty():
        print("Non-interactive session: cannot accept warning prompt. Run interactively to continue.")
        return False
    try:
        ans = input('Type "I UNDERSTAND" to continue, or press Enter to exit: ').strip()
    except EOFError:
        return False
    return ans.upper() == "I UNDERSTAND"


def show_settings_cli(app):
    s = app.state
    print("\n--- Settings & Safety Check ---")
    for status, text in app.safety_audit():
        print("[%s] %s" % (status, text))
    def ask_bool(prompt, default):
        v = input("%s [%s/%s]: " % (prompt, "Y" if default else "y", "N" if default else "Y")).strip().lower()
        return default if not v else v.startswith("y")
    s.open_settings_on_start = ask_bool("Open Settings menu on every start", s.open_settings_on_start)
    s.friend_dual_inactivity_randomization = ask_bool("Friend dual inactivity randomization (default N)", s.friend_dual_inactivity_randomization)
    s.randomize_select = ask_bool("Randomize select (default Y)", s.randomize_select)
    save_config(s)
    print("Settings saved (encrypted).")


def run_cli(app):
    s = app.state
    print("KRiLL Share Your Specs v" + VERSION + " (CLI mode; install python3-tk for GUI)")
    print("KRiLL GitHub: " + GITHUB_URL)
    print("Quick start: 4 copy code -> friend pastes in 5 -> 11 send request -> 6 ping -> 8/9/10 borrow CPU/RAM/GPU.")
    while True:
        print("\n" + "=" * 64)
        print("1) Start Host  2) Stop Host  3) Settings/Safety  4) My Friend Code")
        print("5) Add Friend (paste code)  6) Ping Friends  7) Fetch Peer Specs")
        print("8) Borrow CPU  9) Borrow RAM  10) Borrow GPU/Probe  11) Send Friend Request")
        print("12) Random Peer  13) New Token  14) Status  15) Safety Audit")
        print("16) Disclaimer  17) Check Updates  18) Open GitHub  0) Exit")
        print("Credit: %ds | Lent: %ds | Borrowed: %ds | Friends: %d (online %d) | Host: %s"
              % (math.floor(s.credit_seconds), math.floor(s.lent_seconds),
                 math.floor(s.borrowed_seconds), len(s.friends), s.friends_online,
                 "RUNNING" if app.running else "STOPPED"))
        choice = input("Choice: ").strip()
        try:
            if choice == "1":
                app.start_server()
            elif choice == "2":
                app.stop_server()
            elif choice == "3":
                show_settings_cli(app)
            elif choice == "4":
                print("My friend code:\n" + app.build_friend_code())
            elif choice == "5":
                code = input("Paste KRF1 friend code: ").strip()
                auto = ask_yes_no("Auto-share with this friend when idle", True)
                unlimited = ask_yes_no("Allow this friend to borrow even with 0 credit", False)
                f = app.add_friend(code, auto, unlimited)
                print("Added: " + (f.name if f else "INVALID CODE"))
            elif choice == "6":
                threading.Thread(target=app.presence_check, daemon=True).start()
                print("Pinging friends...")
            elif choice == "7":
                print(app.fetch_peer(False) or "")
            elif choice in ("8", "9", "10"):
                res = {"8": "cpu", "9": "ram", "10": "gpu"}[choice]
                print(app.fetch_peer(True, res) or "")
            elif choice == "11":
                print(app.send_friend_request() or "")
            elif choice == "12":
                chosen = app.randomize_peer_select()
                print("Chosen: " + (chosen.name if chosen else "none"))
            elif choice == "13":
                s.token = "krill-" + rand_token(32)
                save_config(s)
                print("New strong token generated: " + s.token)
            elif choice == "14":
                print(app.build_status_json())
            elif choice == "15":
                for status, text in app.safety_audit():
                    print("[%s] %s" % (status, text))
            elif choice == "16":
                print(WARNING_TEXT)
            elif choice == "17":
                print("Update check: " + str(check_github_update()))
            elif choice == "18":
                webbrowser.open(GITHUB_URL)
            elif choice == "0":
                app.stop_server()
                return
        except KeyboardInterrupt:
            app.stop_server()
            return
        except Exception as exc:
            print("[ERROR] " + str(exc))


def ask_yes_no(prompt, default):
    v = input("%s [%s]: " % (prompt, "Y/n" if default else "y/N")).strip().lower()
    return default if not v else v.startswith("y")


try:
    import tkinter as tk
    from tkinter import messagebox, ttk
    HAS_TK = True
except ImportError:
    HAS_TK = False


class TkUI:
    def __init__(self, app):
        self.app = app
        self.root = tk.Tk()
        app.tk_root = self.root
        self.root.title(APP_NAME + " v" + VERSION)
        self.root.geometry("1220x900")
        self.root.minsize(1120, 800)
        bg = "#12161c"
        self.root.configure(bg=bg)
        self.accent = app.state.accent if re.fullmatch(r"#?[0-9a-fA-F]{6}", app.state.accent or "") else "#48b99b"
        if not self.accent.startswith("#"): self.accent = "#" + self.accent
        self.root.protocol("WM_DELETE_WINDOW", self.on_close)
        self.angle = 0.0
        self.log_text = None
        self.status_var = tk.StringVar()
        self.credit_var = tk.StringVar()
        self.idle_var = tk.StringVar()
        self.peer_var = tk.StringVar(value="Tip: Copy My Code -> friend Add Friend -> Send Friend Request -> Ping Friends. Credit is earned by sharing.")
        self.friend_var = tk.StringVar()
        self.build()
        app.ui = self
        self.spin()
        self.refresh_all()
        self.root.after(3000, self.tick)

    def build(self):
        r = self.root
        top = tk.Frame(r, bg="#181e26", height=82)
        top.pack(fill="x")
        top.pack_propagate(False)
        self.icon = tk.Canvas(top, width=60, height=60, bg="#181e26", highlightthickness=0)
        self.icon.pack(side="left", padx=12, pady=11)
        self.icon.bind("<Button-1>", lambda e: webbrowser.open(GITHUB_URL))
        self.icon.create_text(30, 30, text="KR", fill="#78dcb4", font=("Segoe UI", 18, "bold"), tags="spin")
        tk.Label(top, text=APP_NAME + "  -  Share with Friends, Lend when Idle",
                 fg="#78dcb4", bg="#181e26", font=("Segoe UI Semibold", 16, "bold")).place(x=82, y=10)
        tk.Label(top, text="Easy friend sharing: CPU/RAM/GPU + usage-earned credit | TLS pinned + token | No remote code execution | Click icon for GitHub",
                 fg="#aab9c8", bg="#181e26", font=("Segoe UI", 9)).place(x=84, y=46)
        tk.Button(top, text="Settings / Safety", command=self.open_settings,
                  bg="#345a4e", fg="white", relief="flat").place(x=966, y=14, width=126, height=28)
        tk.Button(top, text="New Token", command=self.new_token,
                  bg="#345a4e", fg="white", relief="flat").place(x=1098, y=14, width=70, height=28)
        tk.Button(top, text="Disclaimer", command=self.show_disclaimer,
                  bg="#345a4e", fg="white", relief="flat").place(x=878, y=14, width=82, height=28)
        body = tk.Frame(r, bg="#12161c")
        body.pack(fill="both", expand=True)
        left = tk.Frame(body, bg="#12161c", width=495)
        left.pack(side="left", fill="y", padx=8, pady=8)
        left.pack_propagate(False)
        right = tk.Frame(body, bg="#12161c")
        right.pack(side="left", fill="both", expand=True, padx=8, pady=8)
        self.left = left
        self.right = right
        self.build_left()
        self.build_right()

    def group(self, parent, title):
        g = tk.LabelFrame(parent, text=title, bg="#12161c", fg="#78dcb4", font=("Segoe UI", 10, "bold"))
        return g

    def build_left(self):
        s = self.app.state
        gm = self.group(self.left, "Encrypted Host")
        gm.pack(fill="x")
        row = tk.Frame(gm, bg="#12161c"); row.pack(fill="x", padx=8, pady=4)
        tk.Label(row, text="Port:", bg="#12161c", fg="#e6ecf2").pack(side="left")
        self.port_var = tk.StringVar(value=str(s.port))
        tk.Entry(row, textvariable=self.port_var, width=8, bg="#222830", fg="white").pack(side="left", padx=4)
        tk.Label(row, text="Idle sec:", bg="#12161c", fg="#e6ecf2").pack(side="left", padx=(12, 2))
        self.idle_sec_var = tk.StringVar(value=str(s.idle_seconds))
        tk.Entry(row, textvariable=self.idle_sec_var, width=7, bg="#222830", fg="white").pack(side="left")
        self.idle_only_var = tk.BooleanVar(value=s.idle_only)
        self.loopback_var = tk.BooleanVar(value=s.loopback_only)
        self.worker_var = tk.BooleanVar(value=s.worker_enabled)
        tk.Checkbutton(gm, text="Idle only", variable=self.idle_only_var, bg="#12161c", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=8)
        tk.Checkbutton(gm, text="Loopback only", variable=self.loopback_var, bg="#12161c", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=8)
        tk.Checkbutton(gm, text="Allow bounded CPU benchmark (no shell/code execution)", variable=self.worker_var, bg="#12161c", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=8)
        tk.Label(gm, text="Shared secret token:", bg="#12161c", fg="#e6ecf2").pack(anchor="w", padx=8)
        self.token_var = tk.StringVar(value=s.token)
        tk.Entry(gm, textvariable=self.token_var, bg="#222830", fg="white").pack(fill="x", padx=8)
        tk.Label(gm, text="Allowed peer IP/host (* = any with token/friend):", bg="#12161c", fg="#e6ecf2").pack(anchor="w", padx=8)
        self.allow_var = tk.StringVar(value=s.allow_peer)
        tk.Entry(gm, textvariable=self.allow_var, bg="#222830", fg="white").pack(fill="x", padx=8)
        tk.Label(gm, text="My TLS cert SHA-256:", bg="#12161c", fg="#e6ecf2").pack(anchor="w", padx=8)
        tk.Entry(gm, textvariable=tk.StringVar(value=self.app.fingerprint), bg="#222830", fg="#90e6b4").pack(fill="x", padx=8)
        btns = tk.Frame(gm, bg="#12161c"); btns.pack(fill="x", padx=8, pady=8)
        self.btn_start = tk.Button(btns, text="Start HTTPS Host", command=self.start_host, bg="#345a4e", fg="white", relief="flat")
        self.btn_start.pack(side="left", padx=2)
        self.btn_stop = tk.Button(btns, text="Stop Host", command=self.stop_host, bg="#4c5058", fg="white", relief="flat", state="disabled")
        self.btn_stop.pack(side="left", padx=2)
        tk.Button(btns, text="Save Encrypted", command=self.save_all, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=2)

        gf = self.group(self.left, "Friends / Auto-Share / Resource Credit")
        gf.pack(fill="x", pady=(8, 0))
        tk.Label(gf, textvariable=self.credit_var, bg="#12161c", fg="#96e6b4", font=("Consolas", 9)).pack(anchor="w", padx=8, pady=4)
        tk.Label(gf, textvariable=self.friend_var, bg="#12161c", fg="#b4cdff").pack(anchor="w", padx=8)
        self.friend_list = tk.Listbox(gf, height=6, bg="#0c0e12", fg="#d2e1d7", font=("Consolas", 8))
        self.friend_list.pack(fill="x", padx=8, pady=4)
        fb = tk.Frame(gf, bg="#12161c"); fb.pack(fill="x", padx=8)
        for text, cmd in [("Add Friend", self.add_friend), ("Remove", self.remove_friend),
                          ("Copy My Code", self.copy_friend_code), ("Ping Friends", self.ping_friends),
                          ("Credit Help", self.credit_help)]:
            tk.Button(fb, text=text, command=cmd, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=2)
        self.lend_var = tk.BooleanVar(value=s.lend_when_friends_away)
        self.auto_friend_var = tk.BooleanVar(value=s.auto_friend)
        tk.Checkbutton(gf, text="Lend to others when 2+ friends are absent (default ON)", variable=self.lend_var,
                       bg="#12161c", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=8)
        tk.Checkbutton(gf, text="Auto-accept friend requests (default ON)", variable=self.auto_friend_var,
                       bg="#12161c", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=8)
        tk.Label(gf, text="My friend code (send to a friend):", bg="#12161c", fg="#e6ecf2").pack(anchor="w", padx=8)
        self.friend_code_var = tk.StringVar()
        tk.Entry(gf, textvariable=self.friend_code_var, bg="#222830", fg="#aab9c8").pack(fill="x", padx=8, pady=4)

        gp = self.group(self.left, "Choose / Connect to a Peer (borrow resources)")
        gp.pack(fill="x", pady=(8, 0))
        row = tk.Frame(gp, bg="#12161c"); row.pack(fill="x", padx=8, pady=4)
        tk.Label(row, text="Peer host/IP:", bg="#12161c", fg="#e6ecf2").pack(side="left")
        self.peer_host_var = tk.StringVar(value=s.peer_host)
        tk.Entry(row, textvariable=self.peer_host_var, width=20, bg="#222830", fg="white").pack(side="left", padx=4)
        tk.Label(row, text="Port:", bg="#12161c", fg="#e6ecf2").pack(side="left")
        self.peer_port_var = tk.StringVar(value=s.peer_port)
        tk.Entry(row, textvariable=self.peer_port_var, width=7, bg="#222830", fg="white").pack(side="left", padx=4)
        tk.Button(row, text="Fetch Specs", command=self.fetch_specs, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=4)
        tk.Label(gp, text="Expected cert SHA-256 (pin):", bg="#12161c", fg="#e6ecf2").pack(anchor="w", padx=8)
        self.pin_var = tk.StringVar(value=s.cert_pin)
        tk.Entry(gp, textvariable=self.pin_var, bg="#222830", fg="white").pack(fill="x", padx=8)
        row2 = tk.Frame(gp, bg="#12161c"); row2.pack(fill="x", padx=8, pady=4)
        tk.Label(row2, text="Borrow sec (by credit):", bg="#12161c", fg="#e6ecf2").pack(side="left")
        self.bench_sec_var = tk.StringVar(value=str(s.bench_seconds))
        tk.Entry(row2, textvariable=self.bench_sec_var, width=5, bg="#222830", fg="white").pack(side="left", padx=4)
        tk.Button(row2, text="Borrow CPU", command=lambda: self.borrow_resource("cpu"), bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=2)
        tk.Button(row2, text="Borrow RAM", command=lambda: self.borrow_resource("ram"), bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=2)
        tk.Button(row2, text="Borrow GPU/Probe", command=lambda: self.borrow_resource("gpu"), bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=2)
        row3 = tk.Frame(gp, bg="#12161c"); row3.pack(fill="x", padx=8, pady=4)
        tk.Button(row3, text="Send Friend Request", command=self.send_request, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=4)
        tk.Button(row3, text="Random Peer", command=self.random_peer, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=4)
        tk.Button(row3, text="Check Updates", command=self.check_updates, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=4)

    def build_right(self):
        r = self.right
        gs = self.group(r, "Status / Peer Result")
        gs.pack(fill="x")
        tk.Label(gs, textvariable=self.status_var, bg="#12161c", fg="#ffd278", font=("Segoe UI", 10, "bold")).pack(anchor="w", padx=8, pady=4)
        tk.Label(gs, textvariable=self.idle_var, bg="#12161c", fg="#aac8ff").pack(anchor="w", padx=8)
        tk.Label(gs, textvariable=self.peer_var, bg="#12161c", fg="#cde1c8", font=("Consolas", 8), justify="left").pack(anchor="w", padx=8, pady=4)
        gsec = self.group(r, "Protection Status (read-only)")
        gsec.pack(fill="x", pady=(8, 0))
        self.audit_var = tk.StringVar()
        tk.Label(gsec, textvariable=self.audit_var, bg="#12161c", fg="#cde1c8", font=("Consolas", 8), justify="left").pack(anchor="w", padx=8, pady=4)
        tk.Button(gsec, text="Re-check Safety", command=self.refresh_audit, bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=8, pady=4)
        tk.Button(gsec, text="Open KRiLL GitHub", command=lambda: webbrowser.open(GITHUB_URL), bg="#345a4e", fg="white", relief="flat").pack(side="left", padx=4, pady=4)
        gl = self.group(r, "Log / Encrypted Protocol")
        gl.pack(fill="both", expand=True, pady=(8, 0))
        self.log_text = tk.Text(gl, bg="#0c0e12", fg="#b4dcb4", font=("Consolas", 8), wrap="none")
        self.log_text.pack(fill="both", expand=True, padx=8, pady=8)

    def on_close(self):
        if self.app.state.run_in_background and self.app.running:
            if messagebox.askyesno("Run in background?", "Host is running. Keep sharing in background?\n\nYes = hide window and keep running\nNo = stop sharing and exit"):
                self.root.withdraw()
                self.app.log("Window hidden; host still running in background. Close from terminal/process manager to fully stop.")
                return
        self.app.stop_server()
        self.root.destroy()

    def spin(self):
        self.angle = (self.angle + 6) % 360
        self.icon.delete("spin")
        cx, cy = 30, 30
        rad = math.radians(self.angle)
        pts = []
        for dx, dy in [(-16, -10), (0, -16), (16, -10), (12, 10), (0, 16), (-12, 10)]:
            pts.extend([cx + dx * math.cos(rad) - dy * math.sin(rad),
                        cy + dx * math.sin(rad) + dy * math.cos(rad)])
        self.icon.create_polygon(pts, fill="#255a4a", outline="#78dcb4", tags="spin")
        self.icon.create_text(cx, cy, text="KR", fill="#e6fff4", font=("Segoe UI", 9, "bold"), tags="spin")
        if self.root.winfo_exists():
            self.root.after(50, self.spin)

    def on_log(self, line):
        def work():
            if self.log_text and self.log_text.winfo_exists():
                self.log_text.insert("end", line + "\n")
                self.log_text.see("end")
        self.root.after(0, work)

    def on_state_changed(self):
        self.root.after(0, self.refresh_all)

    def read_inputs(self):
        s = self.app.state
        try:
            s.port = max(1, min(65535, int(self.port_var.get())))
            s.idle_seconds = max(15, min(3600, int(self.idle_sec_var.get())))
            max_sec = max(1, min(BORROW_CAP_SECONDS, int(math.floor(s.credit_seconds))))
            s.bench_seconds = max(1, min(max_sec, int(self.bench_sec_var.get())))
        except ValueError:
            pass
        s.token = self.token_var.get().strip()
        s.allow_peer = self.allow_var.get().strip()
        s.peer_host = self.peer_host_var.get().strip()
        s.peer_port = self.peer_port_var.get().strip()
        s.cert_pin = self.pin_var.get().strip()
        s.idle_only = self.idle_only_var.get()
        s.loopback_only = self.loopback_var.get()
        s.worker_enabled = self.worker_var.get()
        s.lend_when_friends_away = self.lend_var.get()
        s.auto_friend = self.auto_friend_var.get()

    def save_all(self, quiet=False):
        self.read_inputs()
        save_config(self.app.state)
        self.refresh_all()
        if not quiet:
            self.app.log("Settings + credit + friends saved (encrypted).")

    def refresh_audit(self):
        lines = ["[%s] %s" % (st, tx) for st, tx in self.app.safety_audit()]
        self.audit_var.set("\n".join(lines[:6]))

    def refresh_all(self):
        s = self.app.state
        idle = get_idle_seconds()
        self.status_var.set("HTTPS Host %s on %s:%d | sharing %s" % (
            "RUNNING" if self.app.running else "STOPPED",
            "127.0.0.1" if s.loopback_only else "LAN", s.port,
            "AVAILABLE" if self.app.can_share_now() else "BLOCKED (not idle/busy/stopped)"))
        self.idle_var.set("Idle: %ss / %ss | detector: %s | Active TLS: %d/%d" % (
            idle if idle is not None else -1, s.idle_seconds,
            "OK" if idle is not None else "MISSING", self.app.active_connections, MAX_CONCURRENT))
        self.credit_var.set("Borrow credit: %ds / %ds | Lent: %ds | Borrowed: %ds | PeerID: %s" % (
            math.floor(s.credit_seconds), BORROW_CAP_SECONDS, math.floor(s.lent_seconds),
            math.floor(s.borrowed_seconds), s.peer_id[:8]))
        open_lend = "OPEN LENDING (friends absent)" if self.app.can_lend_to_others_now() else "Friends-first"
        self.friend_var.set("Friends: %d | Online: %d | %s" % (len(s.friends), s.friends_online, open_lend))
        self.friend_list.delete(0, "end")
        for f in s.friends:
            self.friend_list.insert("end", "[%s] %s | %s:%d | auto=%s%s" % (
                "ONLINE" if f.online else "absent", f.name, f.host, f.port,
                "yes" if f.auto_share else "no", " | UNLIMITED" if f.grant_unlimited else ""))
        self.friend_code_var.set(self.app.build_friend_code())
        self.btn_start.config(state="disabled" if self.app.running else "normal")
        self.btn_stop.config(state="normal" if self.app.running else "disabled")
        self.refresh_audit()

    def tick(self):
        self.save_all(True)
        if time.time() - self.app.last_presence_check > 10:
            threading.Thread(target=self.app.presence_check, daemon=True).start()
        if self.root.winfo_exists():
            self.root.after(2000, self.tick)

    def start_host(self):
        self.read_inputs()
        if self.app.start_server():
            self.refresh_all()

    def stop_host(self):
        self.app.stop_server()
        self.refresh_all()

    def new_token(self):
        self.app.state.token = "krill-" + rand_token(32)
        self.token_var.set(self.app.state.token)
        self.save_all(True)
        self.app.log("New strong shared token generated (share your updated friend code).")

    def show_disclaimer(self):
        show_disclaimer_gui(self.root)

    def check_updates(self):
        info = check_github_update()
        messagebox.showinfo("GitHub Update Check", str(info))

    def open_settings(self):
        self.read_inputs()
        s = self.app.state
        win = tk.Toplevel(self.root)
        win.title("Settings & Safety Check")
        win.geometry("760x620")
        win.configure(bg="#181d24")
        win.transient(self.root)
        v_start = tk.BooleanVar(value=s.open_settings_on_start)
        v_dual = tk.BooleanVar(value=s.friend_dual_inactivity_randomization)
        v_rand = tk.BooleanVar(value=s.randomize_select)
        tk.Checkbutton(win, text="Open Settings menu on every start (turn OFF to skip)",
                       variable=v_start, bg="#181d24", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=16, pady=(14, 4))
        tk.Checkbutton(win, text="Friend dual inactivity randomization (default OFF)",
                       variable=v_dual, bg="#181d24", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=16, pady=4)
        tk.Checkbutton(win, text="Randomize select (default ON)",
                       variable=v_rand, bg="#181d24", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=16, pady=4)
        v_bg = tk.BooleanVar(value=s.run_in_background)
        v_up = tk.BooleanVar(value=s.auto_update_check)
        tk.Checkbutton(win, text="Keep running in background when window closed (host keeps sharing)", variable=v_bg, bg="#181d24", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=16, pady=4)
        tk.Checkbutton(win, text="Check GitHub for updates on start (read-only)", variable=v_up, bg="#181d24", fg="#e6ecf2", selectcolor="#222830").pack(anchor="w", padx=16, pady=4)
        txt = tk.Text(win, bg="#101418", fg="#cde1c8", font=("Consolas", 9))
        txt.pack(fill="both", expand=True, padx=16, pady=12)
        txt.insert("end", "\n".join("[%s] %s" % (st, tx) for st, tx in self.app.safety_audit()))
        bar = tk.Frame(win, bg="#181d24"); bar.pack(fill="x", pady=8)
        def do_save():
            s.open_settings_on_start = v_start.get()
            s.friend_dual_inactivity_randomization = v_dual.get()
            s.randomize_select = v_rand.get()
            s.run_in_background = v_bg.get()
            s.auto_update_check = v_up.get()
            self.save_all(True)
            self.app.log("Settings saved (encrypted).")
            win.destroy()
        tk.Button(bar, text="Save & Continue", command=do_save, bg="#345a4e", fg="white", relief="flat").pack(side="right", padx=16)
        tk.Button(bar, text="View Disclaimer", command=lambda: show_disclaimer_gui(win), bg="#345a4e", fg="white", relief="flat").pack(side="right", padx=4)
        tk.Button(bar, text="Check Updates", command=lambda: messagebox.showinfo("GitHub Update Check", str(check_github_update())), bg="#345a4e", fg="white", relief="flat").pack(side="right", padx=4)
        tk.Button(bar, text="Open GitHub", command=lambda: webbrowser.open(GITHUB_URL), bg="#345a4e", fg="white", relief="flat").pack(side="right", padx=4)

    def add_friend(self):
        self.read_inputs()
        code = simple_dialog("Paste your friend's KRF1 code (from their 'Copy My Code' button):")
        if code:
            auto = messagebox.askyesno("Add Friend", "Auto-share with this friend when idle? (recommended Yes)")
            f = self.app.add_friend(code, auto)
            if not f:
                messagebox.showerror("Add Friend", "Invalid KRF1 code. Ask your friend to click Copy My Code and send the full code.")
            else:
                if messagebox.askyesno("Friend Added", "Friend added. Send friend request now so they can see/add you easily?"):
                    self.peer_host_var.set(f.host); self.peer_port_var.set(str(f.port)); self.pin_var.set(f.cert_fp); self.token_var.set(f.token)
                    self.send_request()
            self.refresh_all()

    def remove_friend(self):
        sel = self.friend_list.curselection()
        if not sel:
            messagebox.showinfo("Remove Friend", "Select a friend first.")
            return
        f = self.app.state.friends[sel[0]]
        self.app.remove_friend(f.peer_id)
        self.refresh_all()

    def copy_friend_code(self):
        self.root.clipboard_clear()
        self.root.clipboard_append(self.app.build_friend_code())
        self.app.log("Friend code copied.")

    def ping_friends(self):
        threading.Thread(target=self.app.presence_check, daemon=True).start()

    def credit_help(self):
        messagebox.showinfo("Credit is earned by sharing",
            "You earn credit automatically when other trusted peers use your shared resources.\n\n"
            "Borrowing uses your credit. If credit reaches 0, share your resources while idle to earn more.\n\n"
            "No manual granting is needed.")

    def fetch_specs(self):
        self.read_inputs()
        res = self.app.fetch_peer(False)
        if res:
            self.peer_var.set(res)

    def borrow_resource(self, resource):
        self.read_inputs()
        self.app.requested_resource = resource
        res = self.app.fetch_peer(True)
        if res:
            self.peer_var.set(res)

    def borrow_cpu(self):
        self.borrow_resource("cpu")

    def send_request(self):
        self.read_inputs()
        res = self.app.send_friend_request()
        if res:
            self.peer_var.set("Friend request response: " + res)

    def random_peer(self):
        chosen = self.app.randomize_peer_select()
        if chosen:
            self.peer_host_var.set(chosen.host)
            self.peer_port_var.set(str(chosen.port))
            self.pin_var.set(chosen.cert_fp)
            self.allow_var.set(chosen.host)
            self.token_var.set(chosen.token)
            self.peer_var.set("Selected peer: %s | %s:%d\nCert SHA-256: %s [PINNED]" % (
                chosen.name, chosen.host, chosen.port, chosen.cert_fp))
            self.save_all(True)


def simple_dialog(prompt):
    win = tk.Toplevel()
    win.title("Add Friend")
    win.geometry("520x130")
    win.configure(bg="#181d24")
    tk.Label(win, text=prompt, bg="#181d24", fg="#e6ecf2").pack(anchor="w", padx=12, pady=8)
    var = tk.StringVar()
    entry = tk.Entry(win, textvariable=var, width=70, bg="#222830", fg="white")
    entry.pack(padx=12)
    result = [None]
    def ok():
        result[0] = var.get().strip()
        win.destroy()
    tk.Button(win, text="Add Friend", command=ok, bg="#345a4e", fg="white", relief="flat").pack(pady=12)
    entry.focus()
    win.wait_window()
    return result[0]


def main():
    if any(a in ("--help","-h") for a in sys.argv[1:]):
        print("KRiLL Share Your Specs " + VERSION)
        print("Usage: ./share_your_specs.sh [--cli] [--help] [--version]")
        print("Shares bounded CPU/RAM/GPU workloads over TLS (no remote code execution).")
        return 0
    if any(a in ("--version","-V") for a in sys.argv[1:]):
        print(VERSION); return 0
    if shutil.which("openssl") is None:
        print("[ERROR] openssl is required (sudo apt install openssl).")
        return 1
    app = App()
    load_krill_theme(app.state)
    if HAS_TK and os.environ.get("DISPLAY"):
        root = tk.Tk()
        root.withdraw()
        messagebox.showwarning("IMPORTANT SAFETY WARNING", WARNING_TEXT)
        root.destroy()
        if not show_warning_accept_gui():
            return 0
        app.state.accepted_disclaimer = True
        save_config(app.state)
        ui = TkUI(app)
        if app.state.auto_update_check:
            threading.Thread(target=lambda: app.log("Update check: " + str(check_github_update())), daemon=True).start()
        if app.state.open_settings_on_start:
            ui.open_settings()
        ui.root.mainloop()
        if not app.state.run_in_background:
            app.stop_server()
    else:
        if not show_warning_cli():
            return 0
        app.state.accepted_disclaimer = True
        save_config(app.state)
        if app.state.open_settings_on_start:
            show_settings_cli(app)
        run_cli(app)
    return 0


def show_disclaimer_gui(parent=None):
    if parent is None:
        top = tk.Tk()
        own = True
    else:
        top = tk.Toplevel(parent)
        own = False
    top.title("KRiLL Safety Notice / Disclaimer")
    top.geometry("900x700")
    top.configure(bg="#181d24")
    txt = tk.Text(top, wrap="word", bg="#101418", fg="#e6ecf2", font=("Segoe UI", 10))
    txt.pack(fill="both", expand=True, padx=12, pady=12)
    txt.insert("end", WARNING_TEXT)
    txt.config(state="disabled")
    bar = tk.Frame(top, bg="#181d24"); bar.pack(fill="x", pady=8)
    tk.Button(bar, text="Close", command=top.destroy, bg="#345a4e", fg="white", relief="flat").pack(side="right", padx=12)
    if own:
        top.mainloop()


def show_warning_accept_gui():
    root = tk.Tk()
    root.withdraw()
    ok = messagebox.askokcancel("Accept Risk", "Do you understand the risks and accept full responsibility?")
    root.destroy()
    return ok


if __name__ == "__main__":
    sys.exit(main())
PYTHON_EOF
python3 "$PY_FILE" "$@"
exit $?
