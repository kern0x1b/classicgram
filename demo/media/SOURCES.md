# Demo media: sources and licenses

Every image in this directory is a real photograph or a public-domain artwork. Nothing was drawn or generated. The
images appear only in the demo target (`Telegram-demo`), which copies them into the demo bundle through
`tools/demo/media.lua` and the manifest `manifest.lua`.

Rules applied to every file:

- Sources: Wikimedia Commons (file page states CC0 or public domain), The Metropolitan Museum of Art Open Access
  (public-domain object), NASA image library (not copyright-protected). No stock-photo site.
- No identifiable person. Subjects are animals, flowers, objects, landscapes, space, and artwork without people.
- The license text below is the statement the source gives. Where a file page or item page could not be read, the
  entry says so.
- Processing: each image was cropped and resized with macOS `sips` (square for avatars, 3:2 for photos) and saved as
  JPEG at quality 80. No other edits.
- Date fetched: 2026-11-01, for every entry.

Statements used:

- Wikimedia Commons, CC0 files: the file page's license is "Creative Commons Zero, Public Domain Dedication"
  (`http://creativecommons.org/publicdomain/zero/1.0/deed.en`).
- Wikimedia Commons, public-domain files: the file page's license is "Public domain", with the statement quoted per entry.
- The Met: the object's Collection API record (`isPublicDomain: true`) is the public-domain statement used here. The
  Met object pages could not be read at fetch time (HTTP 429 from the Met's site), so the wording on those pages is not
  quoted. This is an open item (see the notes at the end).
- NASA: the NASA media usage statement (nasa.gov, "images and media" page) reads, in part, "NASA content – images,
  audio, video, and media files … generally are not subject to copyright in the United States." The same page says
  that copyright-protected third-party material is marked with the copyright holder's name. The NASA item record of each
  image below has no copyright mark.

## Avatars (160 × 160)

### avatar_1000001.jpg (9383 bytes)
- Subject: a tabby cat with blue eyes.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Tabby_cat_with_blue_eyes-3336579.jpg
- Title and author as listed: "File:Tabby cat with blue eyes-3336579.jpg"; AdinaVoicu. Date listed: 2018-03-31.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### avatar_1000002.jpg (10056 bytes)
- Subject: purple orchid flowers, macro.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Vibrant_purple_orchid_flowers_macro_shot.jpg
- Title and author as listed: "File:Vibrant purple orchid flowers macro shot.jpg"; Cyrill. Date listed: 2026-08-27.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### avatar_1000003.jpg (11808 bytes)
- Subject: a dog on a harbour wall.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Dog_in_Chacachacare.jpg
- Title and author as listed: "File:Dog in Chacachacare.jpg"; Wilfredor. Date listed: 2013-05-24.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### avatar_1000004.jpg (17066 bytes)
- Subject: a horse with an orange caparison (close-up).
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:NikkoCaparisonedHorse5423.jpg
- Title and author as listed: "File:NikkoCaparisonedHorse5423.jpg"; Fg2. Date listed: 18 May 2005.
- License as shown: "I took this photo and contribute it to the public domain. People and institutions may retain
  rights to images in the photo." Category PD-self; license "Public domain".

### avatar_1000005.jpg (13966 bytes)
- Subject: still life with fruit, painting.
- Source: The Metropolitan Museum of Art, Open Access. Object: https://www.metmuseum.org/art/collection/search/11939
- Title and author as listed: "Still Life: Fruit"; Severin Roesen. Date listed: 1855. Credit: Rogers Fund, 1963.
- License as shown: Collection API record, `isPublicDomain: true`. Object page not readable at fetch time (see notes).

### avatar_1000006.jpg (6906 bytes)
- Subject: glass fruit basket, object.
- Source: The Metropolitan Museum of Art, Open Access. Object: https://www.metmuseum.org/art/collection/search/187393
- Title and author as listed: "Fruit basket"; no artist listed. Date listed: ca. 1740–60. Credit: Edward C. Moore Collection,
  Bequest of Edward C. Moore, 1891.
- License as shown: Collection API record, `isPublicDomain: true`. Object page not readable at fetch time (see notes).

### avatar_sunflower.jpg (14304 bytes)
- Subject: one sunflower head with its bracts, close-up.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Sunflower_head_2015_G1.jpg
- Title and author as listed: "File:Sunflower head 2015 G1.jpg"; George Chernilevsky. Date listed: 2015-07-27.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### avatar_owl_snowy.jpg (13999 bytes)
- Subject: a snowy owl on a wooden post in front of a wooden fence, head and body.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Snowy.owl.overall.arp.750pix.jpg
- Title and author as listed: "File:Snowy.owl.overall.arp.750pix.jpg"; no artist field; uploaded by Achim Raschka. Date listed: 2005-04-24.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### avatar_1000009.jpg (7916 bytes)
- Subject: cowrie-shell bowl with silver mounts, object.
- Source: The Metropolitan Museum of Art, Open Access. Object: https://www.metmuseum.org/art/collection/search/192150
- Title and author as listed: "Cowrie shell"; no artist listed. Date listed: 18th century. Credit: Rogers Fund, 1913.
- License as shown: Collection API record, `isPublicDomain: true`. Object page not readable at fetch time (see notes).

### avatar_1000010.jpg (7281 bytes)
- Subject: the Andromeda Galaxy, space photograph.
- Source: NASA image library. Item: https://images.nasa.gov/details/PIA04921
- Title and author as listed: "Andromeda Galaxy"; center JPL; no photographer listed. Date listed: 2003-12-10.
- License as shown: NASA media usage statement (above). No copyright mark on the item.

### avatar_1000011.jpg (10702 bytes)
- Subject: Jupiter's Great Red Spot, space photograph.
- Source: NASA image library. Item: https://images.nasa.gov/details/PIA01370
- Title and author as listed: "Jupiter Great Red Spot"; center JPL; no photographer listed. Date listed: 1998-12-05.
- License as shown: NASA media usage statement (above). No copyright mark on the item.

### avatar_1000012.jpg (11928 bytes)
- Subject: macro of flower petals (yellow and red).
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Macro_flowers_petals.jpg
- Title and author as listed: "File:Macro flowers petals.jpg"; Jon Sullivan. Date listed: not given.
- License as shown: "This file is in public domain, not copyrighted, no rights reserved, free for any use. You can use
  this picture for any use including commercial purposes without the prior written permission and without fee or
  obligation." Licensing section: "Public domain"; category PD-author. The file page credits Public-domain-image.com.

## Group avatars (160 × 160)

### group_owl_spotted.jpg (11200 bytes)
- Subject: a northern spotted owl on a branch, head and upper body.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Northern_Spotted_Owl.USFWS.jpg
- Title and author as listed: "File:Northern Spotted Owl.USFWS.jpg"; Hollingsworth, John and Karen; photo by USFS Region 5
  (Pacific Southwest); credit US Fish and Wildlife Service. Date listed: 2013-10-29.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### group_butterfly_jezebel.jpg (11945 bytes)
- Subject: a common jezebel butterfly (Delias eucharis) on a yellow flower.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Common_Jezebel_Delias_eucharis_by_kadavoor_3.jpg
- Title and author as listed: "File:Common Jezebel Delias eucharis by kadavoor 3.jpg"; Jeevan Jose, Kerala, India; uploaded
  by Jkadavoor. Date listed: 2014-04-13.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### group_2000003.jpg (16836 bytes)
- Subject: the Ant Nebula, space photograph.
- Source: NASA image library. Item: https://images.nasa.gov/details/PIA04216
- Title and author as listed: "Ant Nebula"; center JPL; no photographer listed. Date listed: 1999-12-10.
- License as shown: NASA media usage statement (above). No copyright mark on the item.

### group_tulip_semper_augustus.jpg (11061 bytes)
- Subject: the Semper Augustus tulip, a 17th-century painting; the flower and the top of its stem, cropped from the sheet.
  The signature is outside the frame.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Semper_Augustus_Tulip_17th_century.jpg
- Title and author as listed: "File:Semper Augustus Tulip 17th century.jpg"; "Unknown artist" in the Commons record; credit
  Norton Simon Museum. Date listed: 2005-12-06 (upload); the file record dates the work before 1640.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### group_galaxy_blackeye.jpg (7861 bytes)
- Subject: the Black Eye Galaxy (M64), space photograph; a square crop across the full width, around the galaxy's centre.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Blackeyegalaxy.jpg
- Title and author as listed: "File:Blackeyegalaxy.jpg"; NASA and The Hubble Heritage Team (AURA/STScI). Date listed: 2005-06-02.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### group_galaxy_whirlpool.jpg (8759 bytes)
- Subject: the Whirlpool Galaxy (M51), space photograph; the square crop keeps the core and leaves out the companion galaxy
  at the upper right.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Messier51_sRGB.jpg
- Title and author as listed: "File:Messier51 sRGB.jpg"; NASA and European Space Agency. Date listed: 2010-10-09.
- License as shown: Public domain. The Commons licence field reads "Public domain".

### group_apple_red.jpg (8398 bytes)
- Subject: one red apple with its stem on a wooden desk, photograph.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Apple_on_desk.jpg
- Title and author as listed: "File:Apple on desk.jpg"; Bapple4747 (own work). Date listed: 2024-07-25.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

## Photographs (480 × 320)

### photo_1.jpg (64194 bytes)
- Subject: autumn forest path with tall trees.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Autumn_Forest_Path_with_Tall_Trees.jpg
- Title and author as listed: "File:Autumn Forest Path with Tall Trees.jpg"; Vovogov90. Date listed: 2025-02-08.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### photo_2.jpg (89919 bytes)
- Subject: forest path among green trees.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Forest_path_surrounded_by_green_trees.jpg
- Title and author as listed: "File:Forest path surrounded by green trees.jpg"; Zed Can77. Date listed: 2026-09-01.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### photo_3.jpg (83545 bytes)
- Subject: Victoria Harbour skyscrapers at night.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Victoria_Harbour_skyscrapers.jpg
- Title and author as listed: "File:Victoria Harbour skyscrapers.jpg"; Wilfredor. Date listed: 2013-08-08.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### photo_4.jpg (63556 bytes)
- Subject: Quebec City skyline from a park (panorama, cropped to 3:2). Tiny distant figures walk along the path at the
  bottom; they are not identifiable at this size.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Quebec_City_skyline_from_a_park.jpg
- Title and author as listed: "File:Quebec City skyline from a park.jpg"; Wilfredor. Date listed: 2020-10-24.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### photo_5.jpg (72514 bytes)
- Subject: snow-covered Quebec City skyline in fog.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Snow-covered_Quebec_City_skyline_in_fog.jpg
- Title and author as listed: "File:Snow-covered Quebec City skyline in fog.jpg"; Wilfredor. Date listed: 2023-12-06.
- License as shown: Creative Commons Zero, Public Domain Dedication (CC0 1.0).

### photo_6.jpg (30054 bytes)
- Subject: aurora over the launch area at Kennedy Space Center, photograph.
- Source: NASA image library. Item: https://images.nasa.gov/details/KSC-20251111-PH-JBS01_0008
- Title and author as listed: "Aurora Borealis at Kennedy Space Center"; center KSC; photographer NASA/Ben Smegelsky.
  Date listed: 2025-11-11.
- License as shown: NASA media usage statement (above). No copyright mark on the item.

### photo_7.jpg (7872 bytes)
- Subject: full moon over Kennedy Space Center, photograph.
- Source: NASA image library. Item: https://images.nasa.gov/details/KSC-20170809-PH_KLS02_0009
- Title and author as listed: "Full Moon at Kennedy Space Center"; center KSC; photographer NASA/Kim Shiflett.
  Date listed: 2017-08-09.
- License as shown: NASA media usage statement (above). No copyright mark on the item.

### photo_8.jpg (71749 bytes)
- Subject: a black-and-white cat on a sofa.
- Source: Wikimedia Commons. Page: https://commons.wikimedia.org/wiki/File:Domestic_cat_2011_G02.jpg
- Title and author as listed: "File:Domestic cat 2011 G02.jpg"; George Chernilevsky. Date listed: 2011-01-08.
- License as shown: "released into the public domain by the copyright holder"; license "Public domain"; category PD-self.

## Notes for review

1. Met object pages: at fetch time the Met's site returned HTTP 429 for every object page and for the open-access
   policy page. The Met entries rely on the Collection API field `isPublicDomain: true`. Their page wording is not
   quoted. Re-check these three entries against the object pages before the demo is shared outside the project.
2. The owner's rule on people: no file was chosen with a person as its subject. Photo 4 has small, distant figures on
   the path; they are not identifiable.
3. Dates and author names are copied as the source lists them; some Commons dates are upload or capture dates as
   listed by the uploader.
