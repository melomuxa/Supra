# Cultural sensitivities v0 — applied to *Supra Match*

Owner: `cultural-lead` · Last updated: 2026-12-03 · Audience: owner (decides), Team Lead, game designer, painter, UX, audio, QA.
Each item: **the issue → what we know (sources) → my recommendation → who decides.** Items marked **OWNER** need an owner decision before P2 (vertical slice). Nothing here is legal advice; age-rating questions should be confirmed by filling in the real IARC / App Store questionnaires.

---

## §1 Borders, maps and region names

**1.1 Georgia's full borders.** CLAUDE.md rule 8 already says maps show Georgia within its internationally recognised borders, **including Abkhazia and the Tskhinvali region**. Georgian law names them "the Autonomous Republic of Abkhazia" and "the Tskhinvali region (the former South Ossetian Autonomous Region)". [LAW-OCC]
- *Recommendation:* the world map shows one Georgia outline with no internal line drawn like a state border. Inside the game, use **"Abkhazia"** and **"Tskhinvali region"** (ka: **აფხაზეთი**, **ცხინვალის რეგიონი**). Never use "South Ossetia" on its own as a label, never use Russian-style names, and never write "Republic of …" for either.
- **OWNER O-2:** Do Abkhazia and the Tskhinvali region appear as (a) a greyed area on the map with no levels, (b) future playable regions, or (c) a neutral, unlabelled part of the outline? My suggestion is (a) at launch with the territory labelled: it shows the whole country without turning a painful, current conflict into game content. If (b) is chosen later, it needs its own research, including the Abkhaz and Ossetian peoples' own cultures, and a separate review.
- **OWNER O-3:** Which store countries? A full-borders map is right for Georgia and matches most countries' positions, but it may draw complaints or store issues in some markets (e.g. Russia). The owner should decide the market list knowing this, and should not change the map per market.

**1.2 Historical vs administrative regions.** The game's "regions" are **historical-ethnographic regions** (ka: **კუთხე**), not administrative units (*mkhare*). Svaneti is split between two administrative regions, Tusheti sits inside Kakheti, and **Adjara is an Autonomous Republic**, not a province. [GOV-AJARA]
- *Recommendation:* en UI says "region"; ka UI says **"კუთხე"**; never call Adjara a "province" or "mkhare". The painter's map lines are soft cultural areas, not admin borders.

**1.3 Davit Gareji (Kakheti).** The monastery complex sits on a part of the Georgia–Azerbaijan border that has not been fully agreed; some churches are on the Azerbaijani side of most maps, and there were incidents in 2019. [FPRI-GAREJA]
- *Recommendation:* do not use Davit Gareji as a Kakheti landmark, map marker or level backdrop at launch. Use Alaverdi, Sighnaghi, Telavi, Lagodekhi or the Alazani vineyards instead. — Team Lead can approve.

---

## §2 Alcohol, wine and age rating

**What the rating systems say**
- **PEGI** (Europe, also used by Google Play/IARC there): the *Drugs* descriptor covers a game that "refers to or depicts the use of illegal drugs, **alcohol** or tobacco", and games with it are "**always PEGI 16 or PEGI 18**". [PEGI]
- **ESRB** (North America): separate descriptors for "**Alcohol Reference**" (references to and/or images of alcoholic drinks) and "Use of Alcohol" (drinking). [ESRB]
- **Apple** changed App Store ratings in 2025 to 4+, 9+, 13+, 16+, 18+ with a new questionnaire; developers had to answer it by 31 Jan 2026. I could not confirm how Apple now rates *mild alcohol references*, so this is **UNVERIFIED** and should be checked in App Store Connect. [APPLE-AGE]

**Why it matters here:** wine is central to Georgian culture: kvevri wine-making is on UNESCO's list [UNESCO-KVEVRI], Kakheti is the wine region, and the supra (feast) is built around toasts. A casual Match-3 normally aims for a low age rating.

> **Owner decision Q1 (2026-12-03) overrides the audit below:** qvevri, qantsi (kantsi) and the tamada **stay as cultural objects, never shown with wine or drinking**; the Imereti Wine goblet is replaced (proposal: ketsi). Depiction rules: `owner-spec-review.md` §E.

**Content audit — current docs**
| Item | Status | Recommendation |
|---|---|---|
| Grapes, vines, vineyards, harvest (*rtveli*) | fruit/farming | **OK** — no wine words in the copy |
| Churchkhela, tatara, badagi (unfermented grape must) | not alcohol | **OK** — call badagi "grape juice" in en |
| Kvevri (clay vessel) | its only purpose is wine | **AVOID at launch** or show it as an empty clay jar with no wine text — **Team Lead/OWNER** |
| Kvevri UNESCO fun fact | refers to wine-making | **Not used** in the loading tips (none of the 15 tips mention alcohol) |
| Kakhetian mtsvadi sprinkled with wine (georgia.travel) | recipe detail | keep it **out** of player text |
| Chakapuli (often cooked with wine) | recipe detail | alternate only; no wine in its text |
| Chacha, wine glasses, drinking horns, *tamada* (toastmaster), toasts, "გაუმარჯოს" as a toast | alcohol use | **AVOID** |
| Working title *Supra Match* | a supra is a feast; toasting is part of it | OK as a word; keep toast imagery out of the art |

- **Recommendation:** launch with **zero alcohol references**, so the theme does not decide the rating. Wine culture can be told later (an optional, age-gated "cellar" chapter) only if the owner accepts the rating cost. **OWNER O-4.**

---

## §3 Religious and national symbols

**3.1 Christian symbols.** Georgia's churches, crosses (including St Nino's grapevine cross), icons and feast days are sacred to many players. Kakheti's Alaverdi and Svaneti's icons and medieval metalwork are among the region's highlights. [TUITE-SVANS], [WIKI-ALAVERDOBA]
- *Recommendation:* churches may appear **in backgrounds**, drawn with care. **Never** make a cross, icon, church or saint a tile, a breakable blocker, a booster effect, a paid item or a joke. Religious feasts (Alaverdoba) can be named in fun facts but should not become "event" monetisation.

**3.2 Islam in Adjara.** About 40 % of Adjara's people are Muslim (2014 census); in upland Khulo the share is about 95 %. [WIKI-ADJARA]
- *Recommendation:* show Adjara as the mixed region it is; never use "Muslim/Turkish region" as shorthand. **No pork** in the Adjara tile set (done). No mosques or churches as blockers. Women's head and face coverings (*lechaki*, *pecha*, *chadri*; see `adjara.md` §4.2) must be shown respectfully; see §9 for dress-up.

**3.3 National symbols.** The five-cross flag, coat of arms and anthem.
- *Recommendation:* do not use them as tiles, currency, rewards or decoration in levels. A small flag next to the **ka** language option is a UX call (many apps avoid flags for languages). → UX.

**3.4 Ornaments.** *Borjghali* (a rotating solar sign) and other rotating solar ornaments are common in Georgian folk art and carving (Tuite records Svan solar disks). [TUITE-SVANS]
- *Recommendation:* fine as ornament, but **avoid any variant with bent arms that can read as a swastika** to a foreign audience. Painter: run any rotating ornament past `cultural-lead`.

---

## §4 UNESCO, GIs and other names

- **UNESCO emblem:** do not use it. We can say "on UNESCO's list" in a fact; we cannot show the logo (UNESCO controls its emblem; UNVERIFIED detail of the rules → do not use it at all).
- **Registered GIs** (*Acharuli Chlechili*, *Svanuri Sulguni*, *Tushuri Guda*) are used only as dish names. Do not show brand packaging or real producers. That this is legally fine is **UNVERIFIED** → owner/legal if needed.

---

## §5 Weapons in costume

The authentic men's chokha includes a dagger (*khanjali*) on the belt and decorative cartridge holders (*masrebi*); Adjarian sources also list a rifle and bandolier. [GT-CLOTHES], [WIKI-CHOKHA], [ADVANTOUR-AJ]
- *Recommendation:* **masrebi stay** (they are decorative today). **Dagger:** sheathed, as part of the belt, never drawn, never a game mechanic. **Rifle and bandolier: leave out.** **OWNER O-5:** keep the sheathed dagger (authentic) or leave it out (safer for a 4+/PEGI 3 target)?

---

## §6 Stereotypes and communities

- **Regional jokes.** Georgia has a well-known tradition of jokes about people from particular regions, including Svans. (Common knowledge, UNVERIFIED with a source; treat it as a risk anyway.) → **Never** write jokes, voices or characters based on regional character. No "wild/backward mountain people" image of Svans; no blood-feud or vendetta themes; no "Kakhetians drink", "Adjarians are Turkish", etc.
- **Communities living in these regions:** Laz people (Adjara), Muslim Georgians (Adjara), Kists (Pankisi, Kakheti), Azerbaijanis and others (Kakheti, admin.). → Do not erase them or caricature them. Do not use the word "exotic". Pankisi: leave it out at launch. It is a real community, and short game copy cannot do it justice (a precaution, not a sourced claim).
- **Food origin claims.** Several dishes are shared with neighbours: churchkhela-type sweets exist in Armenia, Turkey, Greece and Cyprus; pakhlava/baklava is Ottoman-region; achma and khashlama have neighbours' versions. → Say "a Georgian tradition" or "an Adjarian favourite"; never "invented in Georgia" or "the real/original X".
- **Legends as legends.** The "boat and sun" khachapuri story, "Queen Tamar's bridges" and "warriors carried churchkhela" are popular tales → always frame them as "legend says…" or "it is said…".

---

## §7 Languages

- **Svan** and **Laz** are separate Kartvelian languages (Svan is "definitely endangered" per UNESCO), not "dialects of Georgian". [TUITE-SVANS], [WIKI-SVAN-LANG] → never call them dialects. The **Adjarian** variety *is* a Georgian dialect.
- Svan or Laz words in the game need a native speaker of that language to check them (the naming standard, rule 11). The Svan name of kubdari is already disputed (*kubed* vs *kuptaari*).
- **Tech note for Team Lead → developer/UX:** do **not** apply automatic upper-casing to ka strings. Since Unicode 11 (2018) Georgian has capital (Mtavruli) case mappings, so engines may turn Mkhedruli into Mtavruli, which many fonts lack, or which reads as shouting. (Confidence M, from Unicode knowledge; check against Godot's behaviour.) Mkhedruli has no capital letters in normal writing, so titles stay as written.
- Do not ship a Russian localisation by default (not a cultural rule; a market decision for the **OWNER**, noted because Russian-mediated names are banned by the naming standard).

---

## §8 Colours and meanings in costume

- In Svaneti, mourning colours were **traditionally red** (Tuite); a tour-operator blog says black. [TUITE-SVANS] vs [GEORGIANHOLIDAYS-SVAN]
- *Recommendation:* do not present an all-red Svan outfit as a party/celebration outfit until a native checks it. In general, every outfit's colours go to `cultural-lead` before final art.
- The black chokha has an elite/honour association according to Wikipedia (UNVERIFIED). → Don't make "black chokha" a cheap or joke item.

---

## §9 The dress-up layer itself

- **Mixing pieces.** Free mixing can produce combinations that are disrespectful (e.g. a Svan man's hat on a bride's outfit, a women's veil used as a joke, or a religious head covering on a comic pose). → **Recommendation:** each region's outfit is a **set**; pieces can be swapped **within the same set and gender line** at launch; cross-region mixing is a later, reviewed feature. **OWNER O-6.**
- **Gendered pieces.** Leiden TRC notes the Svan hat was traditionally men-only. [TRC-SVANHAT] → Keep traditional gender lines in authentic sets; a later "modern style" mode could relax this with native input. Part of O-6.
- **Head and face coverings (Adjara).** Removing or adding a woman's head covering is meaningful. → The Adjarian women's set keeps its headscarf; **face coverings are not used** in dress-up (keeps it simple and avoids misuse) — owner to confirm as part of O-6.
- **Selling heritage.** Selling the national costume for real money can feel like selling identity. → **Recommendation:** authentic regional garments are **earned by playing**; paid items, if any, are cosmetic extras (colours of the player's own scarf, frames, etc.). **OWNER O-7.**

---

## §10 Audio and recordings (for audio designer, via Team Lead)

- Georgian polyphony is on UNESCO's list (2008); *Chakrulo* (Kakheti) is on the Voyager record. [WIKI-ICH-GE], [WIKI-CHAKRULO] → Folk tunes may be public domain, but **recordings are not**: no sampling of the Voyager recording or of any ensemble without a licence. Any newly recorded polyphony should be performed by Georgian singers or checked by a specialist.

---

## Owner decisions (summary)

| ID | Decision | My recommendation |
|---|---|---|
| O-1 | English spelling Adjara vs official "Ajara" | keep **Adjara** (recognition; already in all docs) |
| O-2 | How Abkhazia and the Tskhinvali region appear on the map | whole-country outline, both **labelled and greyed, no levels** at launch |
| O-3 | Store markets, knowing the full-borders map | owner's market call; never change the map per market |
| O-4 | Alcohol/wine content | **zero alcohol references** at launch |
| O-5 | Sheathed dagger in the chokha set | keep it sheathed and decorative **if** the target rating allows; else drop it |
| O-6 | Dress-up mixing rules, gender lines, face coverings | sets only at launch; traditional gender lines; no face coverings |
| O-7 | Heritage garments paid or earned | **earned** |

## Sources
| ID | Source | Reliability |
|---|---|---|
| LAW-OCC | Law of Georgia on Occupied Territories (consolidated, Matsne) — https://matsne.gov.ge/en/document/view/19132 | H |
| GOV-AJARA | Government of the Autonomous Republic of Ajara — https://government.ajara.gov.ge/en/ | H |
| FPRI-GAREJA | FPRI (2019) — https://www.fpri.org/article/2019/06/georgia-and-azerbaijans-david-gareja-monastery-conundrum/ | M |
| PEGI | PEGI, "What do the labels mean?" — https://www.pegi.info/what-do-the-labels-mean | H |
| ESRB | ESRB ratings guide — https://www.esrb.org/ratings-guide/ | H |
| APPLE-AGE | Apple Developer News, "Updated age ratings in App Store Connect" (2025) — https://developer.apple.com/news/?id=ks775ehf | H (but the alcohol detail was not found) |
| UNESCO-KVEVRI | https://ich.unesco.org/en/RL/ancient-georgian-traditional-qvevri-wine-making-method-00870 | H |
| TUITE-SVANS | K. Tuite, "Svans", Encyclopedia of World Cultures — https://www.encyclopedia.com/humanities/encyclopedias-almanacs-transcripts-and-maps/svans | H |
| WIKI-ADJARA | https://en.wikipedia.org/wiki/Adjara (2014 census) | M |
| WIKI-ALAVERDOBA | https://en.wikipedia.org/wiki/Alaverdoba | M |
| WIKI-CHOKHA | https://en.wikipedia.org/wiki/Chokha | M |
| WIKI-SVAN-LANG | https://en.wikipedia.org/wiki/Svan_language | M |
| WIKI-ICH-GE / WIKI-CHAKRULO | https://en.wikipedia.org/wiki/Intangible_cultural_heritage_of_Georgia ; https://en.wikipedia.org/wiki/Chakrulo | M |
| GT-CLOTHES | https://georgia.travel/traditional-georgian-clothes | M |
| ADVANTOUR-AJ | https://www.advantour.com/georgia/adjara/culture/clothing.htm | L |
| TRC-SVANHAT | https://trc-leiden.nl/trc/index.php/en/blog/1348-svan-hats (search excerpt) | M |
| GEORGIANHOLIDAYS-SVAN | https://www.georgianholidays.com/blog/svan-clothing-mysticism-georgia | L |
