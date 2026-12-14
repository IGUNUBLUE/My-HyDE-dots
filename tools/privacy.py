"""Report locations and categories only. Never print matching lines."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import sys

RULES = {
    "literal home": r"/(?:home/(?!linuxbrew/)|Users/)[\w.-]+",
    "private key": r"BEGIN [A-Z ]*PRIVATE KEY",
    "credential": r"""(?:github_pat|gh[oprsu])_\w+|(?:api[_-]?key|password|token)\s*=""",
    "literal setting": r"""(?:^|[\s{,])["']?(?:ssid|psk|password|secret|token|api[_-]?key|serial(?:_number)?)["']?\s*[:=]\s*["'](?![$@<])[^"'\n]+["']""",
    "network profile": r"^\s*(?:ssid|psk)\s*=\s*[\w-]+(?: [\w-]+)*\s*$",
    "email": r"(?<![\w.+-])[\w.+-]+@(?!autostart\.service\b|users\.noreply\.github\.com\b|example\.(?:org|com|net)\b)[\w.-]+\.[a-z]{2,}\b",
    "MAC address": r"\b(?:[a-f0-9]{2}:){5}[a-f0-9]{2}\b",
    "IPv4 address": r"(?<![\w.])(?!(?:127\.|0\.0\.0\.0\b|192\.0\.2\.|198\.51\.100\.|203\.0\.113\.))(?:\d{1,3}\.){3}\d{1,3}(?![\w.])",
    "URL credentials": r"https?://[^/\s@]+@",
}
RULES = {label: re.compile(pattern, re.I) for label, pattern in RULES.items()}
PRIVATE = re.compile(r"^(?:\.env(?:\..+)?|\.netrc|\.npmrc|\.\w+_history|id_(?:rsa|ed25519|ecdsa)|.+\.(?:p12|pfx|key|nmconnection))$", re.I)


def findings(path, data):
    if PRIVATE.fullmatch(path.name) and path.name != ".env.example":
        yield 0, "private file"
    if b"\0" in data:
        return
    for number, line in enumerate(data.decode(errors="replace").splitlines(), 1):
        for label, rule in RULES.items():
            if rule.search(line):
                yield number, label
        if path.is_relative_to("dotfiles/.config/hypr") and re.search(r"desc\s*[:=]", line):
            yield number, "monitor description"
        if path.is_relative_to("dotfiles") and "--model" in line:
            yield number, "DDC model"


def git(*args):
    return subprocess.check_output(["git", *args])


def files(staged):
    if staged:
        names = git("diff", "--cached", "--name-only", "--no-renames", "--diff-filter=ACMT", "-z")
    elif not Path(".git").exists():
        names = b"\0".join(os.fsencode(p) for p in Path(".").rglob("*"))
    else:
        names = git("ls-files", "--cached", "--others", "--exclude-standard", "-z")
    for name in filter(None, names.split(b"\0")):
        path = Path(os.fsdecode(name))
        if staged:
            yield path, git("cat-file", "blob", ":" + str(path))
        elif path.is_symlink():
            yield path, os.readlink(name)
        elif path.is_file():
            yield path, path.read_bytes()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged", action="store_true")
    args = parser.parse_args()
    os.chdir(Path(__file__).resolve().parents[1])
    failed = False
    for path, data in files(args.staged):
        for line, category in findings(path, data):
            print(f"{str(path)!r}:{line} — {category}", file=sys.stderr)
            failed = True
    sys.exit(int(failed))
