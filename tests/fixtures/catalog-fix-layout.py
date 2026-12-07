"""Contact sheet geometry for the catalog fix contract.

The sheet lays a kind block out as [wrapped caption][packed size grid][rest row]. The size
tiles are packed by the same span-aware first-fit rule as CatalogSet.qml: columns come from
the sheet width, tiles keep the registry order and fill residual cells, two rows are allowed.
Sizes come from WidgetCatalog.qml itself so the contract cannot drift from the catalog.

usage:
    catalog-fix-layout.py sizes KIND
    catalog-fix-layout.py row KIND
    catalog-fix-layout.py boxes KIND WX WY [WINDOW_WIDTH [TITLE_LINES]]
    catalog-fix-layout.py rest KIND WX WY [WINDOW_WIDTH [TITLE_LINES]]
    catalog-fix-layout.py pack KIND COLUMNS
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


def pack_columns(sizes, columns):
    width, height, gap = cell()
    taken = []

    def overlaps(x, y, w, h):
        return any(x < tx + tw and tx < x + w and y < ty + th and ty < y + h for tx, ty, tw, th in taken)

    def first_fit(w, h):
        ceiling = max((y + h for _, y, _, h in taken), default=0)
        for y in range(ceiling):
            for x in range(columns - w + 1):
                if not overlaps(x, y, w, h):
                    return x, y
        return 0, ceiling

    cells = []
    for size in sizes:
        span, rows = (int(value) for value in size.split(":")[0].split("x"))
        span = max(1, min(columns, span))
        x, y = first_fit(span, rows)
        taken.append((x, y, span, rows))
        cells.append((size, span, rows, x, y))
    grid_rows = max((y + h for _, _, h, _, y in cells), default=0)
    return cells, grid_rows


def columns_of(available):
    width, height, gap = cell()
    return max(1, (available + gap) // (width + gap))


def header_top(lines=1):
    return 16 + 15 * lines + 8


def grid_height(sizes, columns=None):
    if columns is None:
        columns = columns_of(1000 - 2 * margins())
    _, rows = pack_columns(sizes, columns)
    _, height, gap = cell()
    return rows * (height + gap) - gap if rows else 0


def row_height(sizes):
    return grid_height(sizes)


def packed_boxes(kind, columns):
    width, height, gap = cell()
    boxes = []
    for size, span, rows, col, row in pack_columns(sizes_of(kind), columns)[0]:
        x0 = col * (width + gap)
        y0 = row * (height + gap)
        boxes.append((size, x0, y0, x0 + span * (width + gap) - gap, y0 + rows * (height + gap) - gap))
    return boxes


def sizes_row(kind, wx, wy, window_width=1000, lines=1):
    available = window_width - 2 * margins()
    left = wx + margins()
    top = wy + header_top(lines)
    return [(size, left + x0, top + y0, left + x1, top + y1)
            for size, x0, y0, x1, y1 in packed_boxes(kind, columns_of(available))]


def rest_row(kind, wx, wy, window_width=1000, lines=1):
    sizes = sizes_of(kind)
    available = window_width - 2 * margins()
    left = wx + margins()
    top = wy + header_top(lines) + grid_height(sizes, columns_of(available)) + 6
    return left, top, left + 56, top + 36


def sheet_width(argv):
    return int(argv[5]) if len(argv) > 5 else 1000


def sheet_lines(argv):
    return int(argv[6]) if len(argv) > 6 else 1


command = sys.argv[1]
if command == "sizes":
    print(" ".join(sizes_of(sys.argv[2], *(sys.argv[3:4]))))
elif command == "rests":
    print(" ".join(rests_of(sys.argv[2], *(sys.argv[3:4]))))
elif command == "row":
    print(row_height(sizes_of(sys.argv[2])))
elif command == "pack":
    for entry in packed_boxes(sys.argv[2], int(sys.argv[3])):
        print(" ".join(str(value) for value in entry))
elif command == "boxes":
    for entry in sizes_row(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sheet_width(sys.argv), sheet_lines(sys.argv)):
        print(" ".join(str(value) for value in entry))
elif command == "rest":
    print(" ".join(str(value) for value in rest_row(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sheet_width(sys.argv), sheet_lines(sys.argv))))
else:
    raise SystemExit(__doc__)