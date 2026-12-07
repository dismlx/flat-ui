import glob
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CORE = 'FlatUI'


def folders(root=ROOT):
    rest = sorted(path for path in glob.glob(os.path.join(root, CORE + '_*'))
                  if os.path.isfile(os.path.join(path, os.path.basename(path) + '.toc')))
    return [os.path.join(root, CORE)] + rest


def find(name, root=ROOT):
    for folder in folders(root):
        path = os.path.join(folder, name)
        if os.path.isfile(path):
            return path
    return os.path.join(root, CORE, name)
