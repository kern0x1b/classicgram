# Faker and name pools: research for the demo

Status: research only, written 2026-11-02. No code or data changed by this document. The question came from the
owner: where do the demo's fake names come from, are they hard-coded, and can a ready-made faker be used.

Constraints, from the owner's rules: build tooling is xmake Lua; no Node or Python at build time; scripts are
Lua only; hand-written code should stay minimal, so data may grow and code should not. Names are unlinked first and
last name pools combined at random, never a real person's record. Phone numbers stay in the fiction block
`+1 555-01xx`, usernames are `demo_*`.

## 1. Answer in short

Recommendation (one option): plain-text name pools built from openly licensed statistics and CC0 Wikidata lists,
read by the faker we already have (`tools/demo/faker.lua`, seeded with 20261101). No Lua faker library is adopted.

Reasons, in order of weight:

1. None of the Lua fakers ships name data that can be checked. Their pages and repositories give no name-list
   source, no seeding contract that we could verify, and no LICENSE file in the repository.
2. The faker we have already does the one job that matters here (a seeded draw from a list). The gap is data, not code.
3. Open name statistics carry frequency ranks, so a pool can be ordered by how common a name is, and the licences are
   clear: CC0, US government work, and Licence Ouverte 2.0 with a one-line attribution.
4. A committed data file is deterministic and reviewable. A library is a moving dependency that the build would have to
   fetch, vendor or trust.

Rejected: Tatoeba sentences (per-author attribution, not chat-like) and `philipperemy/name-dataset` (built from a leaked
Facebook dataset). Wikidata given names were first rejected as too thin. That was a fault of the first query, not of
the data; section 4 has the correction, and the given-name pools now come from Wikidata.

## 2. What was read, and what was not

Read on 2026-11-02, from the pages named below. Search snippets were used only to find URLs. Where a page could not be
read, the entry says so.

- LuaRocks module pages for `faker`, `fast-faker`, `faker2` (`luarocks.org/modules/hectorvido/faker`,
  `.../redneath/fast-faker`, `.../bakhtinartem/faker2`). My first guessed URLs returned 404; the search results gave the
  working addresses.
- GitHub repositories `hector-vido/lua-faker`, `RedNeath/lua-faker`, `LukeMS/lua-namegen`, `philipperemy/name-dataset`.
  `BakhtinArtem/lua-faker` returned 404, so faker2's repository could not be read.
- SSA: `ssa.gov/oact/babynames/limits.html`, `names.zip`, `index.html`: all HTTP 403 to fetch tools and to curl, so the
  SSA's own licence text was not read. The data.gov catalog entry was read instead, and the SSA mirror
  `github.com/hackerb9/ssa-baby-names` was read for its file layout.
- Census: `census.gov/data/developers/about/terms-of-service.html` (no public-domain statement), `census.gov/about/policies/open-gov/open-data.html`
  (citation request, no licence), `census.gov/about/policies/copyright.html` (404). The 2010 surname file and its PDF
  documentation were downloaded and read; the PDF has no licence statement.
- INSEE: `insee.fr/fr/statistiques/8595130` (file list and URL), `insee.fr/fr/information/2008466` (licence and
  attribution quoted), and the national zip itself.
- Wikidata: `wikidata.org/wiki/Wikidata:Licensing` and the query service at `query.wikidata.org`.
- Tatoeba: `tatoeba.org/en/terms_of_use`, section 6 (licence of texts, audio and CC0 sentences).
- `copyright.gov` Title 17 section 105, first sentence of subsection (a), read through the Copyright Office page.

Not read: the Polish family-name query (timed out twice), Spanish, Portuguese, Italian and other national statistics
offices (not searched beyond the points above), and the faker2 repository.

## 3. (a) Lua faker libraries

| Library | LuaRocks page | Licence, as shown | Locale data | Seeding | Verdict |
|---|---|---|---|---|---|
| `faker` (hector-vido) | 0.0.1-1, "5 years ago", 543 downloads | MIT on the LuaRocks page; the repository listing has no LICENSE file | en_US and pt_BR (from the README) | not in the listed functions | rejected: stale, no name-list source, no licence file |
| `fast-faker` (RedNeath) | 0.0.2-5, "220 days ago", 65 downloads | MIT on the LuaRocks page; no LICENSE file in the repository listing | en_US, fr_FR, fr_FN, pt_BR | not mentioned | rejected: name-list files not visible, no seed contract |
| `faker2` (BakhtinArtem) | 0.0.2-1, 17 downloads, "306 days ago" on the page (a search snippet said 103 days) | MIT on the LuaRocks page | not described | "Seed support for reproducible random sequences" (no call shown) | rejected: repository could not be read; too little use to trust |
| `lua-namegen` (LukeMS) | not on LuaRocks; GitHub repository | MIT in the sidebar | fantasy sets (creatures, towns, books, potions, inns) | no seed argument in the visible API | rejected: not realistic names |

What the libraries have in common: each is a small Faker-style rewrite, none documents where its name lists come from, and
the one that claims seeding does not show how. Adopting one would mean vendoring Lua source we cannot audit for data
provenance, and it would not remove the need for a data file, because none supplies name frequencies.

Not a Lua library, but checked because it is the usual name source: `philipperemy/name-dataset` (repository page:
Apache-2.0; its README says the names were "extracted from the Facebook massive dump (533M users)" and "generated from
the massive Facebook Leak"). Rejected on provenance. Name strings alone are not personal data, but a pool drawn from a
leaked account dump is not something a public demo should carry.

## 4. (b) Open name data

Each row lists what was read. "Obligation" is what a shipped copy must carry.

| Source | Scope | Licence, as read | Obligation | Size of the raw file | Used |
|---|---|---|---|---|---|
| SSA national baby names (`ssa.gov/oact/babynames/names.zip`, via the data.gov catalog and the `hackerb9/ssa-baby-names` mirror's `atleast1000.txt`) | US first names, names given to at least 1,000 babies in one year; 1,656 names | data.gov catalog: "License: Creative Commons CCZero" (`https://creativecommons.org/publicdomain/zero/1.0/`); the SSA page itself was not readable | none under CC0; record the source | mirror file 11,332 bytes | yes, `first_en` |
| US Census 2010 surnames (`www2.census.gov/topics/genealogy/2010surnames/names.zip`) | US surnames, with rank and count | US government work: 17 U.S.C. section 105 denies copyright to works of the US government; the Census open-data page asks for citation ("Citing Our Data") and has no licence | cite the Census Bureau as the source | CSV 9,445,924 bytes; zip 12,874,389 bytes | yes, `last_en`, the top 1,000 ranks |
| INSEE "Fichier des prénoms" (`insee.fr/fr/statistiques/fichier/8595130/prenoms-2025-nat_csv.zip`) | French first names by sex and year, 1900 to 2025, with count and rank | Licence Ouverte / Open Licence 2.0 (Etalab), as quoted from `insee.fr/fr/information/2008466`: "sous réserve de mentionner la source sous la forme « Source : Insee »" | the attribution "Source : Insee" | zip 4,348,158 bytes; CSV 16,522,135 bytes, 724,646 lines | yes, `first_fr`, the top 1,000 by total count over all years |
| Wikidata family names by language (`query.wikidata.org`, class "family name", property "language of work or name") | German, French, Spanish, Hungarian, Japanese surnames; ranked by number of Wikipedia sitelinks | CC0: the licensing page says "All structured data (i.e. the main, Property, Lexeme, and EntitySchema namespaces) is released into the public domain under Creative Commons Zero" | none required; record the query | each query returns about 200 to 300 rows | yes, `last_de`, `last_fr`, `last_es`, `last_hu`, `last_ja` |
| Wikidata given names by language (class "given name" and its subclasses, `wdt:P31/wdt:P279*`, property `wdt:P407`) | German, Spanish, Hungarian and Japanese first names (French counted, not used); ranked by sitelinks | CC0 | none; record the query | 300 rows per query, 600 for Japanese (the first query, which asked only for the direct class, is in the correction below) | yes, `first_de`, `first_es`, `first_hu`, `first_ja` |

Correction (2026-11-02). The first given-name query asked only for items that are directly an instance of "given name"
(`wdt:P31 wd:Q202444`). It returned 40 items for German, 40 for Spanish, 74 for French and 142 for Japanese, with family
names and non-names mixed in: German included "Fischer" and "Leur"; Spanish "Garci", "Arias" and "Proceso"; Japanese
"Mahoto". That result was read as "Wikidata has no usable given names", and it was wrong. The same endpoint holds the
given names under the subclasses of "given name" (male and female given names), which the direct query does not reach.
Counted with `wdt:P31/wdt:P279*` and the same language property, the items are: German 1,598, Spanish 1,967, Hungarian 695,
Japanese 9,194, French 1,798. Counting the male and female given-name classes directly (`wdt:P31` on `wd:Q12308941` or
`wd:Q11879590`) gives 1,521, 1,870, 691 and 8,236. The pools use the transitive query, ranked by sitelinks, under the
common rules in `tools/demo/names/SOURCES.md`. Noise that remains and was handled: romanisation duplicates in Japanese
(141 dropped), apostrophe forms such as `Shin'ichi` (dropped by the rule), and in German one historical figure's name
(`Adolf`) and one family name (`Knauer`), dropped by hand and recorded in SOURCES.md.

Family names from Wikidata are ranked by sitelinks, which is a proxy for how well known a name is. It is not a frequency
count. The German list starts with Schmidt, Strauss, Smith, Schneider, Fischer, Müller; the Hungarian list starts with
Nagy, Szabó, Kovács, Simon; the Japanese list starts with Satō, Watanabe, Suzuki, Kobayashi. Some entries are
cross-language (Smith in the German list), which is accepted as the price of a sitelink ranking.

## 5. (c) Text corpora

Tatoeba (`tatoeba.org/en/terms_of_use`, section 6):

- Text is "CC-BY 2.0 FR" by default (section 6.2), and "using, reusing, modifying and distributing the sentence is only
  allowed if the name of the author is cited". So the attribution is per sentence author, not per file.
- Some sentences are CC0 (section 6.4), and audio is under the contributor's own licence.
- Sentences are generic example sentences. They are not chat messages, and a Tatoeba line in a chat would read as a
  textbook sentence. The scenario's texts must also be unique within a chat, which a corpus of single sentences does not
  make easy.

Decision: rejected. Chat text is written as original content, as the owner asked. Lorem-style placeholder text was not
fetched; it is rejected on fit, since placeholder Latin would appear in screenshots as filler.

## 6. The recommendation in detail

Pools, one name per line, UTF-8, ASCII only (diacritics removed by a fixed table, so that usernames stay ASCII):

- `first_en`: SSA names, in the file's order (most common first).
- `first_fr`: INSEE, the 1,000 most frequent names over all years and both sexes, title-cased, hyphens kept.
- `last_en`: Census 2010, ranks 1 to 1,000, title-cased.
- `last_de`, `last_fr`, `last_es`, `last_hu`, `last_ja`: the Wikidata family-name lists, the first 200 valid entries
  each, in sitelink order. A valid entry is one or more hyphen-separated capitalised ASCII words.
- `first_de`, `first_es`, `first_hu`, `first_ja`: the Wikidata given-name lists (section 4), the first 200 valid entries
  each, in sitelink order.

Locale mix for the generated people: each person has a locale, which picks both the first-name pool and the surname pool
of that locale (`first_<locale>` and `last_<locale>`). Six locales have both pools: en, fr, de, es, ja and hu. There is no
substitution path: a locale without a pool is an error, and `tools/demo/check.lua` fails when a locale in
`tools/demo/world/people.json` has no pool file.

Correction (2026-11-02): an earlier version of this section gave German, Spanish, Hungarian and Japanese people English
first names, and called that a coverage gap. It was a fallback, and it is removed. The given-name pools in section 4
replace it.

Name building rules, to be implemented in the composer: a generated person's username is `demo_` plus the lower-case
first and last names joined by an underscore, and it must stay within 32 characters (an error otherwise). Phone numbers
keep the existing `+1 555-01xx` form. Duplicate usernames are an error, not a silent suffix.

## 7. Licence obligations, in one table

| Source | What a copy in the repository must carry | Where it is recorded |
|---|---|---|
| SSA (CC0, via data.gov) | source URL, licence text as shown, date fetched | `tools/demo/names/SOURCES.md`, one entry per file |
| US Census | source URL, the citation request, the 17 U.S.C. section 105 basis | same |
| INSEE (Licence Ouverte 2.0) | the attribution "Source : Insee", the licence name, the source URL, the date fetched, and a note that the spelling was changed (diacritics removed, title case) | same |
| Wikidata (CC0) | source query, licence text as shown, date fetched | same |

Licence Ouverte 2.0 also requires that the data is not altered in meaning. Removing diacritics and changing case does not
change the meaning of a name, and the SOURCES entry says so. Attribution is carried in the repository. The demo app
does not show a credits screen, so the names appear in the demo without a visible credit. If the demo binary is ever
distributed beyond the owner's device, the owner should decide whether a credits line is needed in the app.

## 8. Size in the repository and in the bundle

Measured on 2026-11-02 from the pools in `tools/demo/names/`:

| File | Lines | Bytes |
|---|---|---|
| `first_de.txt` | 200 | 1,351 |
| `first_en.txt` | 1,656 | 11,332 |
| `first_es.txt` | 200 | 1,437 |
| `first_fr.txt` | 1,000 | 7,335 |
| `first_hu.txt` | 200 | 1,361 |
| `first_ja.txt` | 200 | 1,398 |
| `last_en.txt` | 1,000 | 7,097 |
| `last_de.txt` | 200 | 1,462 |
| `last_fr.txt` | 200 | 1,498 |
| `last_es.txt` | 198 | 1,449 |
| `last_hu.txt` | 197 | 1,370 |
| `last_ja.txt` | 200 | 1,558 |
| Total | 5,451 | 38,648 |

The pools are read by the composer and are not copied into the app. Their effect on the bundle is through the scenario
they produce: the composer's JSON lines are compiled into the demo binary. The bundle size change is measured in the data
commit, not estimated here. The raw downloads and extracted CSVs (about 43 MB in total) stay in `/tmp/demonames` and are not committed.

## 9. Open points for the owner

1. Resolved on 2026-11-02 (section 4): the first-name pools for German, Spanish, Hungarian and Japanese come from Wikidata
   given-name items, CC0. The national-statistics candidates (Spain's INE, Germany's Destatis, Japan's Meiji Yasuda
   ranking) were not checked and are not needed for these pools. A frequency-ranked list would be a better basis, if the
   owner wants to look for one.
2. Polish surnames: the Wikidata query timed out twice and was not used.
3. The SSA primary page was not readable. The data.gov catalog states CC0; the owner may want the SSA's own wording
   checked from a browser before the demo leaves the project.
4. Attribution in the app: see section 7.
