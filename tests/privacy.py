"""Use synthetic examples assembled at runtime to keep the fixtures portable."""
from pathlib import Path
import runpy
import unittest

ROOT = Path(__file__).resolve().parents[1]
findings = runpy.run_path(str(ROOT / "tools/privacy.py"))["findings"]


class PrivacyTest(unittest.TestCase):
    def test_reject(self):
        for value in (
            "/home/" + "tester/file",
            "sec" + "ret = " + '"demo"',
            "ss" + "id=" + "'lab'",
            "ss" + "id=lab",
            "demo@" + "invalid.test",
            "https://demo:" + "demo@" + "invalid.test/",
            "10.0." + "0.2",
            "02:00:00:" + "00:00:01",
            "ghp" + "_example",
            "BEGIN RSA " + "PRIVATE KEY",
            "desc" + ":example",
            "--" + "model",
        ):
            with self.subTest(value=value):
                self.assertTrue(list(findings(Path("dotfiles/.config/hypr/test"), value.encode())))

    def test_private_names(self):
        for name in (".env.local", ".zsh_history", "id_ed25519", "lab.nmconnection"):
            self.assertTrue(list(findings(Path(name), b"\0")))

    def test_portable(self):
        for value in ("@HOME@/file", "$HOME/file", "/home/linuxbrew/bin", "ssid = ap.get_ssid()",
                      "demo@example.org", "127.0.0.1", "192.0.2.1", 'token: "${{ secrets.KEY }}"'):
            with self.subTest(value=value):
                self.assertFalse(list(findings(Path(".env.example"), value.encode())))


if __name__ == "__main__":
    unittest.main()
