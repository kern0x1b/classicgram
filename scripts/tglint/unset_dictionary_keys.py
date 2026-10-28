import os
import re
import sys

from tglint import tree

READ = re.compile(r'(?<!@)\[\s*@"([a-z][A-Za-z0-9]*)"\s*\]')
FROM_JSON = re.compile(r'JSONObjectWithData')
WRITES = (
    re.compile(r'@"([a-z][A-Za-z0-9]*)"\s*:'),
    re.compile(r'\w\s*\[\s*@"([a-z][A-Za-z0-9]*)"\s*\]\s*='),
    re.compile(r'forKey:\s*@"([a-z][A-Za-z0-9]*)"'),
    re.compile(r',\s*@"([a-z][A-Za-z0-9]*)"'),
    re.compile(r'\(\s*\w+\s*,\s*@"([a-z][A-Za-z0-9]*)"'),
)
SKIP_FILES = ("TGLottieView",)


def schema_fields(path):
    if not path:
        path = tree.td_api_scheme()
    if not os.path.exists(path):
        sys.exit("lint-unset-dictionary-keys: the vendored schema %s is missing" % path)
    return set(re.findall(r'(\w+):[\w<>\.]+', tree.read(path)))


def parse_allowance(lines, path):
    allowance = {}
    for number, line in enumerate(lines, 1):
        text = line.strip()
        if not text:
            continue
        parts = text.split(None, 1)
        if len(parts) != 2:
            sys.exit("lint-unset-dictionary-keys: %s:%d must name a key and the condition for removing it"
                     % (path, number))
        allowance[parts[0]] = (parts[1], number)
    return allowance


def legacy_allowance(path):
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return parse_allowance(handle.read().splitlines(), path)


def scan(root, schema, baseline=frozenset()):
    written = set()
    read = {}
    seen = set()
    for path in tree.walk(root, tree.IMPLEMENTATION_AND_HEADERS):
        name = os.path.basename(path)
        text = tree.read(path)
        for pattern in WRITES:
            written.update(pattern.findall(text))
        if not name.endswith(tree.IMPLEMENTATION):
            continue
        if any(part in name for part in SKIP_FILES):
            continue
        seen.update(match.group(1) for match in READ.finditer(text))
        parses_json = FROM_JSON.search(text) is not None
        for match in READ.finditer(text):
            key = match.group(1)
            if key in schema or len(key) < 4 or key in baseline:
                continue
            if parses_json:
                continue
            read.setdefault(key, (path, tree.line_at(text, match.start())))
    return read, written, seen


def problems(read, written, seen, allowance, allowance_path):
    found = [(path, line, 'reads @"%s", which nothing in the tree ever writes, so it is always nil' % key)
             for key, (path, line) in sorted(read.items())
             if key not in written and key not in allowance]
    found += [(allowance_path, line,
               'allows @"%s", which no tree file reads any more: remove its line, the list only shrinks' % key)
              for key, (_, line) in sorted(allowance.items()) if key not in seen]
    return found


def self_test():
    written = set()
    for pattern in WRITES:
        written.update(pattern.findall('@{@"alpha" : @1}\n out[@"beta"] = @2;\n'
                                       '[d setObject:@3 forKey:@"gamma"];\n'
                                       '[[NSMutableDictionary alloc] initWithObjectsAndKeys:@4, @"delta", nil];\n'
                                       'TGWLSetString(out, @"epsilon", raw);\n'))
    for key in ("alpha", "beta", "gamma", "delta", "epsilon"):
        assert key in written, "a key written as %s must count as written" % key
    assert READ.findall('x = row[@"zeta"];') == ["zeta"], "a plain read is a read"
    assert READ.findall('kinds = @[ @"eta" ];') == [], \
        "a one-element array literal is a value, not a key being read"

    allowance = parse_allowance(["maxPhotoSize remove with the migration\n", "\n",
                                 "useLessDataForCalls  remove later\n"], "list.txt")
    assert allowance == {"maxPhotoSize": ("remove with the migration", 1),
                         "useLessDataForCalls": ("remove later", 3)}, "the allowance must carry each condition and line"
    try:
        parse_allowance(["loneKey\n"], "list.txt")
    except SystemExit:
        pass
    else:
        raise AssertionError("an allowance line without a removal condition must be refused")

    read = {"alpha": ("a.m", 1), "beta": ("b.m", 2), "zeta": ("z.m", 3)}
    allowance = {"beta": ("later", 1), "gamma": ("later", 2)}
    found = problems(read, {"alpha"}, {"alpha", "beta", "zeta"}, allowance, "list.txt")
    assert [(path, line) for path, line, _ in found] == [("z.m", 3), ("list.txt", 2)], \
        "an unwritten unallowed read is reported, an allowed read is not, and an unread allowance is stale"
    assert "gamma" in found[1][2], "the stale entry must name its key"
    assert problems({"beta": ("b.m", 2)}, set(), {"beta"}, {"beta": ("later", 1)}, "list.txt") == [], \
        "an allowed key that is still read is neither reported nor stale"
    print("lint-unset-dictionary-keys: self-test passed")
    return 0


def main(args):
    if "--self-test" in args:
        return self_test()
    args = [a for a in args if not a.startswith("--")]
    root = args[0] if args else "src"
    schema_path = args[1] if len(args) > 1 else None
    baseline_path = args[2] if len(args) > 2 else "scripts/baselines/unset-dictionary-keys.txt"
    allowance_path = args[3] if len(args) > 3 else "scripts/lint-legacy-keys.txt"
    read, written, seen = scan(root, schema_fields(schema_path), tree.baseline(baseline_path))
    found = problems(read, written, seen, legacy_allowance(allowance_path), allowance_path)
    return tree.report("lint-unset-dictionary-keys", found,
                       "every dictionary key a screen reads is written somewhere, bar the ones "
                       "the baseline names and the legacy allowance names, and every allowance is still read",
                       "%d key(s) read but never written, or allowed but no longer read")
