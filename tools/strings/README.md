# Localized strings

The English text of every string lives in `src/Resources/Localization/en.lproj/Localizable.strings`. Nothing else in the code writes English text: the code calls generated accessors, and the accessors read the table. There are no fallbacks anywhere. A missing key is a build failure, not a substitute value.

## Generated accessors

The generator (`generate.lua`) reads the strict parser's view of every language table and writes typed accessors to `build/generated/strings/TGStrings.h`. The app and the host tests run it from their target setup, so the header is rebuilt with the tables. The header is build output and is never committed.

Plain keys become accessors without arguments. Keys with placeholders become accessors whose parameters have the C types of their placeholders: object placeholders take an object pointer, integer placeholders take an int or a long, and floating-point placeholders take a double. Each format key also has a raw accessor that returns the format itself. Keys whose only placeholder is a percent sign go through the literal-percent helper. A plural family, a key with `_1` and `_any` forms, becomes an accessor that takes the count and selects the form with the language's plural rules.

The generator refuses to write the header and names the key and the file when any of these holds:

- a key used by an accessor, a screen description (`screens/**/*.lua`) or the codemod is missing from `en.lproj`;
- a shipped language lacks a key that English has, or has a key English lacks;
- a translation has different format placeholders from the English text;
- a plural family has forms that the language does not allow, or is incomplete;
- a language's `untranslated.<lang>.txt` does not list exactly the keys whose text equals the English text.

## Adding or changing a string

Change the English text or add the key in `en.lproj`, then run `complete.lua` (see below). It writes the English text into every other language for each key that language lacks, and it rewrites each `untranslated.<lang>.txt` so that it lists the keys whose text is still English. Commit both the table changes and the refreshed lists together.

## Removing a string

When a key stops being used, delete its line from `en.lproj`, then run `prune.lua`. It removes every key that `en.lproj` no longer has from every other language table, from each `untranslated.<lang>.txt` and from `src/Resources/CustomKeys.txt`, and it prints what it removed. Then run `complete.lua`, and commit the removal with the code change that stopped using the key.

```
xmake lua tools/strings/prune.lua
xmake lua tools/strings/complete.lua
```

Translations are not invented. A language file either holds a translation or the English text marked by its untranslated list. Keys that Telegram's official language pack provides are translated by the server pack when it is selected.

## Untranslated lists

Each `src/Resources/Localization/untranslated.<lang>.txt` file lists the keys whose text in that language equals the English text, one key per line. The generator checks that the list matches the table exactly, so the list shrinks as translations are committed and grows only when English is copied in. `complete.lua` prints, for each language, how many keys it added and how many remain untranslated.

## Server language packs

The bundled table is complete for every language. A selected server pack is laid over it key by key when the app loads it. A pack can replace a key but cannot remove one, so the merged table always has every key of the bundled table. Lookup is one dictionary read in the merged table.

Before a pack value replaces a bundled value, the runtime compares the printf placeholders of the two. The pack value must have the same placeholders, in the same positions and with the same conversions, as the bundled text. Numbered and sequential placeholders cannot be mixed, `%n` is refused, and only the conversions `@`, `d`, `i`, `u`, `o`, `x`, `X`, `f`, `e`, `E`, `g` and `G` are accepted. A plural form from a pack must be a count-only string, and a plural family from a pack must carry every form its language uses; an incomplete family is not installed and the bundled forms stay.

Any key can be overridden by a pack. The plural families and the format keys carry the most risk, because a pack value changes what the arguments must be; the placeholder check above guards them, and a pack value that fails it is not installed. The list in `src/Resources/CustomKeys.txt` is the key list the app's translation dump reads. It does not say which keys the server overrides.

## Codemod

`codemod.lua` rewrites `TGL` and `TGLPlural` call sites to the generated accessors. Its `--check` mode reports what it would do and its `--write` mode rewrites the files, over the directories it is given.

Every site gets one of these kinds in the report. An equivalent site has the same text as the table once the specifiers are compared by meaning, such as `%ld` in code and `%@` in the table. A mismatch has code text that differs from the table, and the rewrite uses the table text. A percent site and an unformatted site are rewritten with the matching accessor. A missing-key site is not rewritten: the key must be added to `en.lproj` by hand, and every such key is listed in the change. The codemod never adds keys itself. Plural-plain and plural-formatted sites, unparsed sites, unsupported sites, arity mismatches and sites whose key is not a plural family are reported and left for hand work.

## The fallback check

`nofallback.lua` finds the identifier `fallback` in `src/**/*.m`, `src/**/*.mm`, `src/**/*.h`, `screens/**/*.lua` and the templates of the generator and emitter tools. The check fails on any file that is not in `nofallback.allow`, on a listed file whose count of the word grew, and on a listed file that no longer contains the word, which must then be removed from the list.

The allowlist may only shrink. Its entries are a count and a path, sorted by path. Its write mode refuses growth, unlisted files and entries whose file no longer has the word; it writes the lower counts when every count fell or stayed. An entry whose file no longer has the word is removed by hand. Its adopt mode writes the allowlist from the current tree and is used once, when the check was introduced. Its self-test checks the comparison rules themselves.

## Self-test

`selftest.lua` checks the parser, the specifier comparison, the untranslated listing, the accessor generation and the codemod's reporting on fixtures, without the app.
