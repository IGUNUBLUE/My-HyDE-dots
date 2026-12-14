"""Exercise the palette generator against a disposable copy of the overlay."""
import shutil
import subprocess
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ThemeSync(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        (root / "tools").mkdir()
        self.script = root / "tools/sync-themes.py"
        shutil.copy(ROOT / "tools" / self.script.name, self.script)
        self.hyde = root / "dotfiles/.config/hyde"
        source = ROOT / "dotfiles/.config/hyde"
        shutil.copytree(source / "themes", self.hyde / "themes")
        self.config = self.hyde / "config.toml.in"
        shutil.copy(source / self.config.name, self.config)

    def sync(self, *args):
        return subprocess.run([sys.executable, self.script, *args], text=True, capture_output=True)

    def test_repair_and_idempotence(self):
        d = self.hyde / "themes/LAGC Tech Light"
        palette = d / "theme.dcol"
        original = palette.read_text()
        broken = original.replace('dcol_pry1_rgba="rgba(', 'dcol_pry1_rgba="rgba(0,')
        palette.write_text(broken)
        self.assertNotEqual(self.sync().returncode, 0)
        self.assertEqual(palette.read_text(), broken)
        self.assertEqual(self.sync("--write").returncode, 0)
        self.assertEqual(palette.read_text(), original)
        self.assertEqual(self.sync("--write").stdout, "")
        self.assertEqual(self.sync().returncode, 0)

    def test_shared_fields_keep_local_exceptions(self):
        d = self.hyde / "themes/LAGC Tech Dark"
        palette = d / "theme.dcol"
        lines = palette.read_text().splitlines()
        palette.write_text("".join('dcol_pry1="123456"\n' if line.startswith("dcol_pry1=")
                                   else line + "\n" for line in lines))
        self.config.write_text(self.config.read_text().replace('font = "Inter Medium"', 'font = "Test UI"', 1))
        result = self.sync("--write")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(r'rgba(18,52,86,\1)', palette.read_text())
        for name in ("kitty.theme", "rofi.theme", "waybar.theme"):
            self.assertIn("#123456", (d / name).read_text())
        config = tomllib.loads(self.config.read_text())
        for group in ("gtk3", "qt5", "qt6", "notification"):
            self.assertEqual(config[group]["font"], "Test UI")
        self.assertEqual(config["desktop"]["ui"]["document_font"], "Test UI")
        self.assertEqual(config["gtk3"]["font_size"], 10)
        self.assertEqual(config["waybar"]["font"], "Atkinson Hyperlegible Next SemiBold")


if __name__ == "__main__":
    unittest.main()
