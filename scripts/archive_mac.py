"""Retire an unpacked project build only after checking its recoverable ZIP."""
import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import uuid

ROOT = Path(__file__).resolve().parents[1]
REGISTER = '/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister'


def check_zip(archive, bundle):
    """Use the macOS extractor to preserve application metadata and UTF-8 names."""
    with tempfile.TemporaryDirectory() as temp:
        subprocess.run(['ditto', '-x', '-k', archive, temp], check=True)
        restored = Path(temp) / bundle.name
        if not restored.is_dir() or restored.is_symlink():
            raise ValueError('Unexpected application name in ZIP')
        subprocess.run(['diff', '-qr', bundle, restored], check=True)
        for path in bundle.rglob('*'):
            copy = restored / path.relative_to(bundle)
            if path.is_symlink() != copy.is_symlink() or (path.is_symlink() and os.readlink(path) != os.readlink(copy)):
                raise ValueError('Symbolic link differs')
            if (path.lstat().st_mode ^ copy.lstat().st_mode) & 0o111:
                raise ValueError('Executable bits differ')


def retire(path):
    if not path.exists():
        return
    bundle = path.resolve()
    if not bundle.is_relative_to(ROOT) or path.is_symlink() or bundle.suffix != '.app' or not any(
        bundle.is_relative_to((ROOT / area).resolve())
        for area in ('dist/mac', 'dist/旧版归档.noindex', '.tools')
    ):
        raise ValueError('Expected a local build or archived copy')
    desktop = Path.home() / 'Desktop/小小车库.app'
    if bundle == desktop.resolve() or not (desktop / 'Contents/MacOS/KeyGarage').is_file():
        raise ValueError('Keep a desktop installation')
    info = plistlib.loads((bundle / 'Contents/Info.plist').read_bytes())
    if (info.get('CFBundleIdentifier'), info.get('CFBundleExecutable')) != ('local.keygarage.family', 'KeyGarage'):
        raise ValueError('Unrecognized application')
    archive = bundle.parent / 'KeyGarage-mac.zip'
    if not archive.is_file() or bundle.name not in ('小小车库.app', 'KeyGarage.app'):
        archive = bundle.with_suffix('.app.zip')
    if archive.is_symlink():
        raise ValueError('An archive must be a local file')
    if not archive.exists():
        with tempfile.TemporaryDirectory(dir=bundle.parent) as temp:
            draft = Path(temp) / 'bundle.zip'
            subprocess.run(['ditto', '-c', '-k', '--keepParent', bundle, draft], check=True)
            check_zip(draft, bundle)
            os.link(draft, archive)
    else:
        check_zip(archive, bundle)
    # A noindex directory alone does not stop Launch Services registering a bundle.
    subprocess.run([REGISTER, '-u', bundle], check=False, capture_output=True)
    inactive = bundle.with_name(bundle.stem + '-' + uuid.uuid4().hex + '.retired')
    bundle.rename(inactive)
    try:
        subprocess.run(['/usr/bin/trash', inactive], check=True)
        if inactive.exists():
            raise RuntimeError('Could not move the verified copy to Trash')
    except BaseException:
        if inactive.exists():
            inactive.rename(bundle)
        raise
    print('Archived and retired', bundle.relative_to(ROOT), flush=True)


if __name__ == '__main__':
    for arg in sys.argv[1:]:
        retire(Path(arg))
