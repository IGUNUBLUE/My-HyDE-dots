#!/usr/bin/env python3
"""Run the supported lifecycle in an isolated HOME, mocking desktop boundaries."""
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[1]


class Lifecycle(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='my-hyde-lifecycle-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / 'home'
        self.bin = self.root / 'bin'
        self.home.mkdir()
        self.bin.mkdir()
        # Do not inherit the owner's client paths or desktop connection.
        self.env = dict(PATH=f'{self.bin}:/usr/bin:/bin', HOME=str(self.home),
                        TMPDIR=os.environ.get('TMPDIR', '/tmp'),
                        XDG_CONFIG_HOME=str(self.home / '.config'),
                        XDG_DATA_HOME=str(self.home / '.local/share'),
                        XDG_CACHE_HOME=str(self.home / '.cache'),
                        XDG_STATE_HOME=str(self.home / '.local/state'),
                        XDG_RUNTIME_DIR=str(self.root / 'run'),
                        CALLS=str(self.root / 'calls'),
                        PACKAGE_STATE=str(self.root / 'swaync-installed'),
                        XSETTINGS_STATE=str(self.root / 'xsettings-installed'),
                        NO_SESSION='0')
        (self.root / 'swaync-installed').touch()
        (self.root / 'xsettings-installed').touch()
        self.stub('sudo', '[[ $1 != pacman ]] || { shift; exec pacman "$@"; }; exit 99')
        self.stub('pacman', '''case "$1" in
            -Q) case "$2" in
                swaync) [[ -f $PACKAGE_STATE ]] ;;
                xsettingsd) [[ -f $XSETTINGS_STATE ]] ;;
                *) exit 0 ;;
                esac ;;
            -S) [[ " $* " != *' swaync '* ]] || touch "$PACKAGE_STATE"
                [[ " $* " != *' xsettingsd '* ]] || touch "$XSETTINGS_STATE"
                exit 0 ;;
            *) exit 99 ;;
        esac''')
        self.stub('hyprctl', '[[ $NO_SESSION == 0 ]]')
        for name in ('hyde-shell', 'networkmanager_dmenu', 'rofi', 'systemctl',
                     'gsettings', 'dbus-update-activation-environment', 'codium',
                     'update-desktop-database', 'fc-cache', 'pkill'):
            self.stub(name, 'exit 0')
        self.stub('curl', 'exit 22')
        self.stub('magick', 'printf generated > "${@: -1}"')
        self.write('.local/share/hypr/hyde.lua', '-- installed by official HyDE\n')
        self.write('.local/share/wallbash/theme/kvantum/kvconfig.dcol',
                   '$HOME/.config/Kvantum/wallbash/wallbash.kvconfig\n[General]\n')
        self.write('.config/Kvantum/wallbash/wallbash.kvconfig', '[General]\n')
        self.write('.config/hypr/hyprland.lua', '-- before overlay\n')

    def stub(self, name, body):
        path = self.bin / name
        path.write_text('#!/bin/bash\nprintf "%s %s\\n" "${0##*/}" "$*" >> "$CALLS"\n' + body + '\n')
        path.chmod(0o755)

    def write(self, relative, content):
        path = self.home / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
        return path

    def invoke(self, script='install.sh', *args):
        return subprocess.run([str(REPO / script), *args], env=self.env,
                              text=True, capture_output=True)

    def calls(self):
        path = self.root / 'calls'
        return path.read_text() if path.exists() else ''

    def test_palette_round_trip_and_rofi_selection(self):
        theme = '.config/hyde/themes/LAGC Tech Light'
        old = self.write(f'{theme}/theme.dcol', 'original')
        wall = self.write(f'{theme}/wall.set', 'custom wallpaper')
        result = self.invoke('install.sh', '--palette-only')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(wall.read_text(), 'custom wallpaper')
        self.assertNotIn('pacman ', self.calls())
        helper = self.home / '.local/bin/my-hyde-rofi-selection'
        target = self.write('.config/rofi/theme.rasi', 'select-bg: #000000FF;\nselect-fg: #FFFFFFFF;\n')
        source = self.home / theme / 'rofi.theme'
        expected = ''.join(line for line in source.read_text().splitlines(True) if 'select-' in line)
        subprocess.run([helper], env=dict(self.env, HYDE_THEME='LAGC Tech Light'), check=True)
        self.assertEqual(target.read_text(), expected)
        source.write_text(expected + expected)
        result = subprocess.run([helper], env=dict(self.env, HYDE_THEME='LAGC Tech Light'), capture_output=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(target.read_text(), expected)
        backup = next((self.home / '.local/state/my-hyde-dots/backups').iterdir())
        result = self.invoke('restore.sh', str(backup))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(old.read_text(), 'original')
        self.assertEqual(wall.read_text(), 'custom wallpaper')
        self.assertFalse(helper.exists())
        self.assertNotIn('gtk3-cursor-fix', self.calls())

    def test_visual_overrides_round_trip(self):
        css = self.write('.config/gtk-3.0/gtk.css', '/* personal */')
        clip = self.write('.config/rofi/themes/clipboard.rasi', '/* original */')
        panel = self.write('.config/swaync/config.json', '{"widgets":["title"]}')
        dropin = self.home / '.config/systemd/user/swaync.service.d/20-my-hyde.conf'
        result = self.invoke('install.sh', '--yes', '--skip-packages', '--only', 'config')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(css.read_text(), '/* personal */')
        self.assertIn('@import', clip.read_text())
        self.assertIn('my-hyde-swaync', dropin.read_text())
        self.assertEqual(panel.read_text(), '{"widgets":["title"]}')
        backup = next((self.home / '.local/state/my-hyde-dots/backups').iterdir())
        result = self.invoke('restore.sh', str(backup))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(dropin.exists())
        self.assertEqual(clip.read_text(), '/* original */')
        self.assertEqual(css.read_text(), '/* personal */')
        self.assertIn('try-restart swaync.service', self.calls())

    def test_panel_backlight_selection(self):
        panel = runpy.run_path(str(REPO / 'dotfiles/.local/bin/my-hyde-swaync'))['panel']

        def render(device):
            return panel({'widgets': ['volume', 'backlight'],
                          'widget-config': {'backlight': {'device': device}}},
                         self.home / 'devices')

        self.assertEqual(render('missing')['widgets'], ['volume'])
        self.write('devices/a/brightness', '10')
        self.assertEqual(render('missing')['widget-config']['backlight']['device'], 'a')
        self.write('devices/b/brightness', '5')
        self.assertEqual(render('missing')['widgets'], ['volume'])
        self.assertEqual(render('b')['widget-config']['backlight']['device'], 'b')
        self.assertIn('backlight', render('b')['widgets'])

    def test_apply_records_cursor_watcher_before_enabling_it(self):
        self.stub('systemctl', """case "$*" in
            '--user is-enabled gtk3-cursor-fix.path') echo disabled; exit 1 ;;
            '--user is-active gtk3-cursor-fix.path') echo inactive; exit 3 ;;
        esac""")
        result = self.invoke('install.sh', '--yes', '--skip-packages', '--only', 'config,apply')
        self.assertEqual(result.returncode, 0, result.stderr)
        backup = next((self.home / '.local/state/my-hyde-dots/backups').iterdir())
        self.assertEqual((backup / '.cursor-watcher').read_text(), 'enabled=disabled\nactive=inactive\n')
        self.assertLess(self.calls().index('is-active gtk3-cursor-fix.path'),
                        self.calls().index('enable --now gtk3-cursor-fix.path'))

    def test_unrelated_restore_does_not_change_cursor_service(self):
        backup = self.write('.local/state/my-hyde-dots/backups/test/.created',
                            '.config/rofi/example.rasi\n').parent
        result = self.invoke('restore.sh', str(backup))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('gtk3-cursor-fix', self.calls())
        self.assertNotIn('CURSOR_THEME', self.calls())

    def test_restore_recovers_cursor_watcher_state(self):
        for enabled, active in (('enabled', 'active'), ('disabled', 'inactive'),
                                ('disabled', 'active'), ('enabled', 'inactive')):
            with self.subTest(enabled=enabled, active=active):
                backup = self.write('.local/state/my-hyde-dots/backups/test/.cursor-watcher',
                                    f'enabled={enabled}\nactive={active}\n').parent
                (self.root / 'calls').write_text('')
                result = self.invoke('restore.sh', str(backup))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn(f'systemctl --user {enabled[:-1]} gtk3-cursor-fix.path', self.calls())
                action = 'restart' if active == 'active' else 'stop'
                self.assertIn(f'systemctl --user {action} gtk3-cursor-fix.path', self.calls())
                self.assertFalse((self.home / '.cursor-watcher').exists())

    def test_packages_install_the_notification_daemon(self):
        (self.root / 'swaync-installed').unlink()
        result = self.invoke('install.sh', '--yes', '--only', 'packages')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.root / 'swaync-installed').exists(), self.calls())
        self.assertIn('pacman -S --needed --noconfirm swaync', self.calls())

    def test_applying_profile_replaces_the_running_dunst_daemon(self):
        self.env['DAEMON_STATE'] = str(self.root / 'notification-daemon')
        (self.root / 'notification-daemon').write_text('dunst')
        self.stub('systemctl', '''case "$*" in
            *'stop '*'hyde-Hyprland-notifications.service'*) rm -f "$DAEMON_STATE" ;;
            *'restart swaync.service'*)
                [[ ! -f $DAEMON_STATE ]] || exit 1
                printf swaync > "$DAEMON_STATE" ;;
        esac''')
        result = self.invoke('install.sh', '--yes', '--skip-packages', '--only', 'config,apply')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.root / 'notification-daemon').read_text(), 'swaync')

    def test_packages_install_the_xsettings_service(self):
        (self.root / 'xsettings-installed').unlink()
        result = self.invoke('install.sh', '--yes', '--only', 'packages')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.root / 'xsettings-installed').exists(), self.calls())

    def test_missing_xsettings_refuses_config_before_writing(self):
        (self.root / 'xsettings-installed').unlink()
        result = self.invoke('install.sh', '--yes', '--skip-packages', '--only', 'config')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('xsettingsd', result.stderr)
        self.assertEqual((self.home / '.config/hypr/hyprland.lua').read_text(), '-- before overlay\n')

    def test_missing_swaync_refuses_config_before_writing(self):
        (self.root / 'swaync-installed').unlink()
        before = (self.home / '.config/hypr/hyprland.lua').read_text()
        result = self.invoke('install.sh', '--yes', '--skip-packages', '--only', 'config')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('swaync', result.stderr)
        self.assertEqual((self.home / '.config/hypr/hyprland.lua').read_text(), before)
        self.assertFalse((self.home / '.local/state/my-hyde-dots').exists())

    def test_live_install_without_session_refuses_before_packages_or_files(self):
        self.env['NO_SESSION'] = '1'
        self.env['HYPRLAND_INSTANCE_SIGNATURE'] = 'stale-session'
        (self.root / 'swaync-installed').unlink()
        before = (self.home / '.config/hypr/hyprland.lua').read_text()
        result = self.invoke('install.sh', '--yes', '--only', 'packages,config,apply')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Hyprland', result.stderr)
        self.assertEqual((self.home / '.config/hypr/hyprland.lua').read_text(), before)
        self.assertFalse((self.home / '.local/state/my-hyde-dots').exists())
        self.assertNotIn('sudo ', self.calls())

    def test_network_only_without_session_preserves_files(self):
        self.env['NO_SESSION'] = '1'
        before = (self.home / '.config/hypr/hyprland.lua').read_text()
        result = self.invoke('install.sh', '--network-only', '--skip-packages')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((self.home / '.config/hypr/hyprland.lua').read_text(), before)

    def test_file_only_and_dry_run_work_without_session(self):
        self.env['NO_SESSION'] = '1'
        for args in (('--dry-run', '--only', 'config,apply'), ('--only', 'config')):
            result = self.invoke('install.sh', '--yes', '--skip-packages', *args)
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('hyprctl ', self.calls())

    def test_all_themes_have_wallpapers_without_nextcloud(self):
        result = self.invoke('install.sh', '--yes', '--only', 'themes')
        self.assertEqual(result.returncode, 0, result.stderr)
        for theme in ('LAGC Tech Dark', 'LAGC Tech Light', 'LAGC Calm Dark', 'LAGC Calm Light'):
            link = self.home / '.config/hyde/themes' / theme / 'wall.set'
            self.assertTrue(link.is_symlink(), theme)
            self.assertTrue(link.exists(), theme)
            if 'Tech' in theme:
                variant = theme.split()[-1].lower()
                filename = f'lagc-tech-{variant}.jpg'
                self.assertEqual(link.readlink(), link.parent / 'wallpapers' / filename)
                self.assertEqual(link.read_bytes(), (REPO / 'assets/wallpapers' / filename).read_bytes())
                image = subprocess.run(['/usr/bin/magick', 'identify', '-format', '%m %wx%h', str(link)],
                                       capture_output=True, text=True)
                self.assertEqual(image.returncode, 0, image.stderr)
                self.assertEqual(image.stdout, {'dark': 'JPEG 2880x1917', 'light': 'JPEG 2400x1437'}[variant])

    def test_applying_active_lagc_theme_refreshes_wallpaper_and_palette(self):
        self.write('.local/state/hyde/staterc', 'HYDE_THEME="LAGC Tech Light"\n')
        result = self.invoke('install.sh', '--yes', '--only', 'themes,apply')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('hyde-shell theme.switch -s LAGC Tech Light', self.calls())
        self.assertNotIn('hyde-shell wallpaper --set', self.calls())

    def test_applying_themes_keeps_upstream_theme_wallpaper(self):
        self.write('.local/state/hyde/staterc', 'HYDE_THEME="Decay Green"\n')
        source = self.write('personal.png', 'source')
        self.env['MY_HYDE_WALLPAPER'] = str(source)
        result = self.invoke('install.sh', '--yes', '--only', 'themes,apply')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('hyde-shell theme.switch', self.calls())
        self.assertNotIn('hyde-shell wallpaper --set', self.calls())

    def test_missing_explicit_wallpaper_source_refuses_before_writing(self):
        self.env['MY_HYDE_WALLPAPER'] = str(self.home / 'missing.png')
        result = self.invoke('install.sh', '--yes', '--only', 'themes')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Cannot read MY_HYDE_WALLPAPER', result.stderr)
        self.assertFalse((self.home / '.config/hyde/themes').exists())

    def test_wallpaper_install_preserves_a_symlink_referent(self):
        (self.bin / 'magick').unlink()
        personal = self.home / 'personal.png'
        subprocess.run(['/usr/bin/magick', '-size', '2x2', 'xc:red', str(personal)], check=True)
        original = personal.read_bytes()
        self.env['MY_HYDE_WALLPAPER'] = str(personal)
        target = self.home / '.config/hyde/themes/LAGC Tech Dark/wallpapers/lagc-tech-dark.jpg'
        target.parent.mkdir(parents=True)
        target.symlink_to(personal)
        previous = target.with_suffix('.png')
        previous.write_bytes(original)
        wall_set = target.parent.parent / 'wall.set'
        wall_set.symlink_to(previous)
        # Real image rendering for Tech; keep the unchanged expensive Calm
        # render out of this focused test.
        self.stub('magick', '''if [[ ${@: -1} == *lagc-tech-* ]]; then
            exec /usr/bin/magick "$@"
        fi
        printf generated > "${@: -1}"''')
        result = self.invoke('install.sh', '--yes', '--only', 'themes')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(personal.read_bytes(), original)
        image = subprocess.run(['/usr/bin/magick', 'identify', '-format', '%wx%h', str(target)],
                               check=True, capture_output=True, text=True)
        self.assertEqual(image.stdout, '2x2')
        backup = next((self.home / '.local/state/my-hyde-dots/backups').iterdir())
        result = self.invoke('restore.sh', str(backup))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(target.is_symlink())
        self.assertEqual(target.readlink(), personal)
        self.assertEqual(wall_set.readlink(), previous)
        self.assertEqual(personal.read_bytes(), original)

    def test_offline_wallpaper_reinstall_restores_previous_image(self):
        previous = self.write('.config/hyde/themes/LAGC Calm Dark/wallpapers/lagc-calm-dark.png',
                              'previous wallpaper')
        unrelated = self.write('.config/hyde/themes/LAGC Calm Dark/wallpapers/personal.txt', 'keep')
        result = self.invoke('install.sh', '--yes', '--only', 'themes')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(previous.read_text(), 'generated')
        backup = next((self.home / '.local/state/my-hyde-dots/backups').iterdir())
        result = self.invoke('restore.sh', str(backup))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(previous.read_text(), 'previous wallpaper')
        self.assertEqual(unrelated.read_text(), 'keep')

    def test_restore_recovers_regular_and_dangling_symlinks(self):
        target = self.home / '.config/satty/config.toml'
        target.parent.mkdir(parents=True)
        original = self.write('personal-satty.toml', '[general]\ninitial-tool = "arrow"\n')
        for destination in (original, self.home / 'missing-satty.toml'):
            with self.subTest(dangling=not destination.exists()):
                if target.exists() or target.is_symlink():
                    target.unlink()
                target.symlink_to(destination)
                result = self.invoke('install.sh', '--satty-only')
                self.assertEqual(result.returncode, 0, result.stderr)
                backup = sorted((self.home / '.local/state/my-hyde-dots/backups').iterdir())[-1]
                result = self.invoke('restore.sh', str(backup))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertTrue(target.is_symlink())
                self.assertEqual(target.readlink(), destination)
                self.assertEqual(original.read_text(), '[general]\ninitial-tool = "arrow"\n')
                # Keep the two independent installations out of timestamp collisions.
                shutil.rmtree(backup)


if __name__ == '__main__':
    unittest.main()
