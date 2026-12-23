"""Print 'x y' for the centre of the first element whose label contains the text."""
import json
import sys

tree = json.load(open(sys.argv[1]))
needle = sys.argv[2].lower()
role = sys.argv[3].lower() if len(sys.argv) > 3 else None


def walk(nodes):
    for n in nodes:
        label = ' '.join(str(n.get(k) or '') for k in ('AXLabel', 'AXValue', 'title'))
        r = (n.get('role_description') or '').lower()
        if needle in label.lower() and (role is None or role in r):
            f = n.get('frame') or {}
            if f.get('width'):
                print(int(f['x'] + f['width'] / 2), int(f['y'] + f['height'] / 2))
                return True
    return False


sys.exit(0 if walk(tree) else 1)
