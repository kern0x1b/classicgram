# Demo name pools: sources and licences

Every `.txt` file in this directory is a list of given names or family names, one per line, ASCII letters and
hyphens only. No file links a name to a person: a pool is a list of names, and the composer draws a first name and a
family name at random, with a seed, to make a fictional person. The demo's people are fictional; their names are
combined from these lists and match no record.

Date fetched for every entry: 2026-11-02.

Processing applied to every file, in the order listed:

1. Each name taken from the source as written, in the source's order (except where the entry says otherwise).
2. Diacritics removed by a fixed table (for example `ü` to `u`, `á` to `a`, `ō` to `o`, `ł` to `l`). The purpose is
   that usernames (`demo_<first>_<last>`) stay ASCII. The meaning of the name is unchanged.
3. Title case: the first letter of each hyphen-separated part is capitalised, the rest lower case.
4. Any entry with a space, an apostrophe, a digit or any other character outside the form "Capitalised-Words-Joined-
   By-Hyphens" is dropped. The number dropped is given per entry.
5. Duplicates are dropped; the first occurrence is kept.
6. The list is cut at the number of entries given in the entry (for example "top 1,000"). Lists are not padded.

The processing was done once, with a Lua script kept outside the repository (the steps above are its complete
description). The raw downloads are not committed.

## first_en.txt

- Subject: US given names. The list holds every name that was given to at least 1,000 babies in one year in the
  United States, from the Social Security Administration's national data: 1,656 names, in the mirror file's order
  (most common first).
- Source: `https://raw.githubusercontent.com/hackerb9/ssa-baby-names/main/atleast1000.txt`, a copy of the derived
  list in the mirror repository `https://github.com/hackerb9/ssa-baby-names`. The primary source is the SSA's national
  file `https://www.ssa.gov/oact/babynames/names.zip`. The SSA page `https://www.ssa.gov/oact/babynames/index.html`
  could not be read at fetch time (HTTP 403), and the file could not be fetched either, so the mirror is used.
- Licence as shown: the data.gov catalog entry for the SSA dataset,
  `https://catalog.data.gov/dataset/baby-names-from-social-security-card-applications-national-data`, carries the
  licence "Creative Commons CCZero", with the link `https://creativecommons.org/publicdomain/zero/1.0/`
  (CC0 1.0 Universal Public Domain Dedication).
- The mirror repository's own licence is "GNU Lesser General Public License v2.1" (LGPL-2.1), shown on its GitHub page.
  That licence covers the mirror's own files, not the SSA's data; the data is the SSA's, under the CC0 statement above.
- Attribution: not required under CC0. Recorded here: Social Security Administration, Baby Names from Social Security
  Card Applications, National Data.
- Processing: none beyond the common steps; all 1,656 lines kept, none dropped.

## first_fr.txt

- Subject: French given names from the INSEE's civil-registration file "Fichier des prénoms", national file, births in
  France from 1900 to 2025, both sexes. Ranked by the total count over all years and both sexes, highest first; the top
  1,000 names are kept. The aggregate row `_PRENOMS_RARES` (names given too rarely to be listed) is not a name and is
  excluded.
- Source: `https://www.insee.fr/fr/statistiques/fichier/8595130/prenoms-2025-nat_csv.zip` (file
  `prenoms-2025-nat.csv` inside, columns `sexe;prenom;periode;valeur;rang`), from the INSEE page
  `https://www.insee.fr/fr/statistiques/8595130`.
- Licence as shown: INSEE's legal notice page `https://insee.fr/fr/information/2008466`, section "Propriété
  intellectuelle et liens": the data "sont mises à disposition sous la Licence Ouverte / Open Licence version 2.0
  (Etalab)", "sous réserve de mentionner la source sous la forme « Source : Insee »". The licence text:
  `https://www.etalab.gouv.fr/licence-ouverte-open-licence`.
- Attribution (required by the licence): "Source : Insee", with the file name `Fichier des prénoms` and the 2025 edition.
- Processing: the source names are upper case and are title-cased (`JEAN-PIERRE` to `Jean-Pierre`). 28 entries
  dropped by the common rule (for example names with a space or an apostrophe). The meaning of the names is not
  altered; the licence's condition against altering the data is met because only the case and the diacritics change.

## first_de.txt

- Subject: German given names, from Wikidata items that are instances of "given name" (`wd:Q202444`, or of one of its
  subclasses such as male and female given names) whose "language of work or name" (`wdt:P407`) is German (`wd:Q188`).
  The first 200 entries valid under the common rule, ranked by the number of Wikipedia sitelinks of the item, highest
  first. Sitelinks are a proxy for how well known a name is, not a frequency count.
- Source: the Wikidata Query Service, `https://query.wikidata.org/sparql`. Query used, with `<ID>` replaced by the
  language item (`wd:Q188` here), `LIMIT 300`:

  ```
  SELECT ?label ?sl WHERE { ?n wdt:P31/wdt:P279* wd:Q202444 ; wdt:P407 wd:<ID> ; rdfs:label ?label ; wikibase:sitelinks ?sl . FILTER(LANG(?label)="en") } ORDER BY DESC(?sl) LIMIT 300
  ```

- Licence as shown: as `last_de.txt` (Wikidata, CC0).
- Attribution: not required under CC0. Recorded here: Wikidata (CC0), the query above, the date.
- Processing: the English label of each item. Of the 204 rows read in order, 200 were kept. Dropped by hand, one entry
  each: `Adolf` (its sitelink count comes from one historical figure's articles, not from the name's use as a given
  name) and `Knauer` (a family name). Duplicates dropped: 2. Dropped by the common rule: 0.

## first_es.txt

- Subject: Spanish given names, as `first_de.txt`, with the language item Spanish (`wd:Q1321`).
- Source and query: as `first_de.txt`, `LIMIT 300`.
- Licence and attribution: as `first_de.txt` (CC0).
- Processing: 206 rows read, 200 kept. Duplicates dropped: 6. Dropped by the common rule: 0. Dropped by hand: 0.

## first_hu.txt

- Subject: Hungarian given names, as `first_de.txt`, with the language item Hungarian (`wd:Q9067`).
- Source and query: as `first_de.txt`, `LIMIT 300`.
- Licence and attribution: as `first_de.txt` (CC0).
- Processing: 202 rows read, 200 kept. Duplicates dropped: 2. Dropped by the common rule: 0. Dropped by hand: 0.

## first_ja.txt

- Subject: Japanese given names, as `first_de.txt`, with the language item Japanese (`wd:Q5287`).
- Source and query: as `first_de.txt`, with `LIMIT 600`. The first 300 rows gave only 152 usable names: the labels
  repeat romanisations of the same name (for example `Takeshi` for two items), and apostrophe forms such as `Shin'ichi`
  are dropped by the common rule.
- Licence and attribution: as `first_de.txt` (CC0).
- Processing: 348 rows read, 200 kept. Duplicates dropped: 141. Dropped by the common rule: 7. Dropped by hand: 0.
  Romanised names as the labels give them, with macrons removed. `Karen` is an English given name that the item carries
  under Japanese; it is kept as ranked.

## last_en.txt

- Subject: US family names from the 2010 Census: the top 1,000 by rank of the 2010 Census surname list (the file has
  162,253 names; only the first 1,000 ranks are kept).
- Source: `https://www2.census.gov/topics/genealogy/2010surnames/names.zip` (file `Names_2010Census.csv` inside,
  columns `name,rank,count,...`), linked from `https://www.census.gov/topics/population/genealogy/data/2010_surnames.html`.
- Licence as shown: the Census page carries no licence statement. The status is that of a work of the United States
  government: the Copyright Act, 17 U.S.C. section 105, "Copyright protection under this title is not available for any
  work of the United States Government" (`https://www.copyright.gov/title17/92chap1.html`). The Census open-data page,
  `https://www.census.gov/about/policies/open-gov/open-data.html`, asks for citation: "Citing Our Data, Tools, Technical
  Documents and Research".
- Attribution (requested): "U.S. Census Bureau, 2010 Census surname list".
- Processing: upper case to title case (`SMITH` to `Smith`). One entry dropped by the common rule.

## last_de.txt

- Subject: family names by language, from Wikidata items of the class "family name" (`wd:Q101352`) whose "language of
  work or name" (`wdt:P407`) is German (`wd:Q188`). The first 200 entries valid under the common rule, ranked by the
  number of Wikipedia sitelinks of the item, highest first. Sitelinks are a proxy for how well known a name is, not a
  frequency count.
- Source: the Wikidata Query Service, `https://query.wikidata.org/sparql`. Query used, with `<ID>` replaced by the
  language item (`wd:Q188` here), `LIMIT 300`:

  ```
  SELECT ?label ?sl WHERE { ?n wdt:P31 wd:Q101352 ; wdt:P407 wd:<ID> ; rdfs:label ?label ; wikibase:sitelinks ?sl . FILTER(LANG(?label)="en") } ORDER BY DESC(?sl) LIMIT 300
  ```

- Licence as shown: `https://www.wikidata.org/wiki/Wikidata:Licensing`: "All structured data (i.e. the main, Property,
  Lexeme, and EntitySchema namespaces) is released into the public domain under Creative Commons Zero." (CC0).
- Attribution: not required under CC0. Recorded here: Wikidata (CC0), the query above, the date.
- Processing: the English label of each item. Diacritics removed by the table (`Müller` to `Muller`). Dropped by the
  common rule: 0. Cross-language entries are kept as ranked (for example `Smith` in the German list). Entries are
  family names of Wikidata items, not person records; the list carries no person identifier.

## last_fr.txt

- Subject: as `last_de.txt`, with the language item French (`wd:Q150`).
- Source and query: as `last_de.txt`, `LIMIT 300`.
- Licence and attribution: as `last_de.txt` (CC0).
- Processing: as `last_de.txt`. Dropped by the common rule: 3. Cross-language entries are kept as ranked.

## last_es.txt

- Subject: as `last_de.txt`, with the language item Spanish (`wd:Q1321`).
- Source and query: as `last_de.txt`, with `LIMIT 200`.
- Licence and attribution: as `last_de.txt` (CC0).
- Processing: as `last_de.txt`. Dropped by the common rule: 2. Cross-language entries are kept as ranked.

## last_hu.txt

- Subject: as `last_de.txt`, with the language item Hungarian (`wd:Q9067`).
- Source and query: as `last_de.txt`, with `LIMIT 200`.
- Licence and attribution: as `last_de.txt` (CC0).
- Processing: as `last_de.txt`. Dropped by the common rule: 3. Cross-language entries are kept as ranked.

## last_ja.txt

- Subject: as `last_de.txt`, with the language item Japanese (`wd:Q5287`).
- Source and query: as `last_de.txt`, `LIMIT 300`.
- Licence and attribution: as `last_de.txt` (CC0).
- Processing: as `last_de.txt`. Dropped by the common rule: 0. Romanised names as the labels give them, with macrons
  removed (`Satō` to `Sato`).
