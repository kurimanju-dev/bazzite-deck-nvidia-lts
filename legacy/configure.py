"""Generate one Deck variant in a disposable Bazzite checkout, then verify its build plan."""
import json
from pathlib import Path
import subprocess
import sys

name = 'bazzite-deck-nvidia-lts'
builder = Path('build.py')
source = builder.read_text()
marker = 'DEFAULT_IMAGE = "bazzite"'
variant = '''# Legacy Deck build. Retain the matching kernel and NVIDIA akmods from Desktop.
IMAGES = {"bazzite-deck-nvidia-lts": {**IMAGES["bazzite-nvidia"], "nvidia_base": "bazzite-deck"}}
DEFAULT_IMAGE = "bazzite-deck-nvidia-lts"'''
if source.count(marker) == 1:
    builder.write_text(source.replace(marker, variant))
elif variant not in source:
    raise SystemExit('Upstream build layout changed. Review build.py before continuing.')

def run(*args):
    return subprocess.check_output([sys.executable, 'build.py', *args], text=True)

matrix = json.loads(run('matrix'))['include']
if [row['image'] for row in matrix] != [name]:
    raise SystemExit('Unexpected CI targets')
plan = json.loads(run('--dry-run', 'resolve', '--image', name))
args = plan['build_args']
for key, wanted in dict(BUILD_DECK='TRUE', BUILD_NVIDIA='TRUE', BUILD_DX='FALSE',
                        NVIDIA_FLAVOR='nvidia-lts', KERNEL_FLAVOR='ogc-lts',
                        ARCH='x86_64', BASE_IMAGE_NAME='kinoite', IMAGE_NAME=name).items():
    if args.get(key) != wanted:
        raise SystemExit(f'Bad {key}: {args.get(key)!r}')
if plan['akmods_tag'] != plan['akmods_nvidia_tag'] or not plan['akmods_tag'].endswith(args['KERNEL_VERSION']):
    raise SystemExit('akmods mismatch')
run('--dry-run', 'build', '--image', name, '--container-mgr', 'buildah')
print(name, plan['akmods_tag'], 'configuration verified')

# The upstream checkout is the build context, including in the weekly preview.
hook = Path('build_files/bazzite-deck/03-install-gamescope-session.sh')
patch = Path(__file__).with_name('composition.sh').read_text()
original = hook.read_text()
if not original.endswith(patch):
    if 'pascal-composite' in original:
        raise SystemExit('Start from a fresh upstream checkout')
    hook.write_text(original + '\n' + patch)
