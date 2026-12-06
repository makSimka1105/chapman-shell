"""Contact sheet geometry for the catalog fix contract.

The sheet lays a kind block out as [caption label][sizes row][rest row]. Every tile of
the sizes row is a Run of width span * (cell + gap) - gap, so a tile box is known once the
kind's size list is known. Sizes come from WidgetCatalog.qml itself so the contract cannot
drift from the catalog.

usage:
    catalog-fix-layout.py sizes KIND
    catalog-fix-layout.py row KIND
    catalog-fix-layout.py boxes KIND WX WY
    catalog-fix-layout.py rest KIND WX WY
"""
import json
import re
import sys

CATALOG = "shell/core/WidgetCatalog.qml"
TOKENS = "shell/core/Tokens.qml"
ISLAND = "shell/defaults/island.json"


def read(path):
    with open(path) as handle:
        return handle.read()


def array(text):
    return json.loads(re.sub(r",\s*]", "]", text.strip()))


def split_arguments(text):
    arguments = []
    depth = 0
    current = ""
    quoted = False
    for char in text:
        if quoted:
            current += char
            if char == '"':
                quoted = False
            continue
        if char == '"':
            quoted = True
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif char == "," and depth == 0:
            arguments.append(current.strip())
            current = ""
            continue
        current += char
    if current.strip():
        arguments.append(current.strip())
    return arguments


def split_ternary(text):
    depth = 0
    quoted = False
    question = None
    for index, char in enumerate(text):
        if quoted:
            if char == '"':
                quoted = False
            continue
        if char == '"':
            quoted = True
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif depth == 0 and char == "?" and question is None:
            question = index
        elif depth == 0 and char == ":" and question is not None:
            return text[:question], text[question + 1:index], text[index + 1:]
    return None


def evaluate(expression, buttons, large, module):
    expression = expression.strip()
    if expression.startswith("["):
        return array(expression)
    if expression == "buttons":
        return list(buttons)
    match = re.fullmatch(r"buttons\.concat\((.+)\)", expression, re.S)
    if match:
        return list(buttons) + array(match.group(1))
    parts = split_ternary(expression)
    if parts is None:
        raise SystemExit(f"cannot read the size expression {expression!r}")
    condition, then, otherwise = parts
    if condition.startswith('entry.id === "'):
        hit = module == condition.split('"')[1]
    elif "largeModules.includes(entry.id)" in condition:
        hit = module in large
    else:
        raise SystemExit(f"cannot read the condition {condition!r}")
    return evaluate(then if hit else otherwise, buttons, large, module)


def call_arguments(source, opening):
    depth = 0
    quoted = False
    for index in range(opening, len(source)):
        char = source[index]
        if quoted:
            if char == '"':
                quoted = False
        elif char == '"':
            quoted = True
        elif char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0:
                return split_arguments(source[opening + 1:index])
    raise SystemExit("unbalanced kind() call in the catalog")


def sizes_of(kind, catalog=CATALOG):
    source = read(catalog)
    buttons = array(re.search(r"property var buttons:\s*(\[[^\]]*\])", source).group(1))
    large = array(re.search(r"property var largeModules:\s*(\[[^\]]*\])", source).group(1))
    index = source.find(f'kind("{kind}"')
    if index >= 0:
        return evaluate(call_arguments(source, source.index("(", index))[4], buttons, large, None)
    index = source.find("kind(entry.id")
    return evaluate(call_arguments(source, source.index("(", index))[4], buttons, large, kind)


def rests_of(kind, catalog=CATALOG):
    source = read(catalog)
    index = source.find(f'kind("{kind}"') if f'kind("{kind}"' in source else source.find("kind(entry.id")
    arguments = call_arguments(source, source.index("(", index))
    return array(arguments[5])


def cell():
    home = json.loads(read(ISLAND))["home"]
    return home["cell"]["width"], home["cell"]["height"], home["gap"]


def margins():
    source = read(TOKENS)
    value = re.compile(r"readonly property real marginWide:\s*(\d+)")
    return int(value.search(source).group(1))


def row_height(sizes):
    width, height, gap = cell()
    rows = max(int(size.split(":")[0].split("x")[1]) for size in sizes)
    return rows * (height + gap) - gap


def sizes_row(kind, wx, wy):
    width, height, gap = cell()
    sizes = sizes_of(kind)
    tallest = row_height(sizes)
    left = wx + margins()
    top = wy + 37
    boxes = []
    for size in sizes:
        span, rows = (int(value) for value in size.split(":")[0].split("x"))
        box_width = span * (width + gap) - gap
        box_height = rows * (height + gap) - gap
        y0 = top + (tallest - box_height) // 2
        boxes.append((size, left, y0, left + box_width, y0 + box_height))
        left += box_width + 12
    return boxes


def rest_row(kind, wx, wy):
    sizes = sizes_of(kind)
    left = wx + margins()
    top = wy + 37 + row_height(sizes) + 6
    return left, top, left + 56, top + 36


command = sys.argv[1]
if command == "sizes":
    print(" ".join(sizes_of(sys.argv[2], *(sys.argv[3:4]))))
elif command == "rests":
    print(" ".join(rests_of(sys.argv[2], *(sys.argv[3:4]))))
elif command == "row":
    print(row_height(sizes_of(sys.argv[2])))
elif command == "boxes":
    for entry in sizes_row(sys.argv[2], int(sys.argv[3]), int(sys.argv[4])):
        print(" ".join(str(value) for value in entry))
elif command == "rest":
    print(" ".join(str(value) for value in rest_row(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))))
else:
    raise SystemExit(__doc__)