# Cultural review of the owner spec (§2 regions, §3 bosses, §4 specials)

Owner: `cultural-lead` · 2026-12-03 · Reviews: [`docs/design/owner-spec.md`](../design/owner-spec.md) against the content bible (`regions/*.md`), `sensitivities.md` and the owner's answers in `docs/OPEN_QUESTIONS.md` (Q1, Q17, Q21, Q28, Q29, Q30, Q32).

**Verdicts:** **OK** = fine as written · **OK + rule** = fine if the depiction rule is followed · **FIX** = change it (replacement + source given) · **UNVERIFIED** = I could not confirm it; native/owner check before it ships · **OWNER** = a call only the owner can make.
**Confidence:** H = official/academic · M = reputable secondary (georgia.travel, referenced Wikipedia) · L = travel blog/shop. Source IDs → list at the bottom (plus the existing lists in `regions/kakheti.md`, `adjara.md`, `svaneti.md`).
Georgian names below are the final player-facing forms; they are also in [`client/data/i18n/strings.csv`](../../client/data/i18n/strings.csv).

---

## A. Launch region 1 — Kakheti · კახეთი

### Cities (all four are in Kakheti — OK)
| City | ka | In region? | Map-reveal landmark (ka) | Conf. | Source |
|---|---|---|---|---|---|
| Sagarejo | საგარეჯო | OK | **Ujarma Fortress** · უჯარმის ციხე (medieval fortress-town on the Iori, Sagarejo municipality). **Not Davit Gareji**: it is in Sagarejo municipality but sits on the disputed border (sensitivities §1.3). | M | [WIKI-UJARMA] |
| Gurjaani | გურჯაანი | OK | **Gurjaani Kvelatsminda** · გურჯაანის ყველაწმინდა (8th–9th c., Georgia's only surviving two-domed church) | M | [WIKI-GKVEL] |
| Sighnaghi | სიღნაღი | OK | **Sighnaghi town walls** · სიღნაღის გალავანი (towers on the hill above the Alazani Valley) | M | [LP-KAKHETI], [WIKIVOYAGE-K] |
| Telavi | თელავი | OK | **Batonis Tsikhe** · ბატონის ციხე (the royal fortress-palace of Erekle II) | M | [WIKI-BATONIS] |

### Items
| Owner item | Verdict | Georgian | Notes |
|---|---|---|---|
| Churchkhela | **OK** | ჩურჩხელა | Kakhetian churchkhela is national heritage (H) [ORD-2015-305]. |
| Mtsvadi | **OK + rule** | მწვადი | Pan-Georgian, Kakhetian style famous (M). Never mention the "sprinkled with wine" detail [GT-MTSVADI]. |
| Kakhetian Shoti bread | **OK** | შოთის პური | Kakhetian bread (dedas puri) is national heritage (H) [ORD-2015-305]. |
| Kakhetian hat | **OK** (looks UNVERIFIED) | კახური ქუდი | Heritage-listed (H); shape/colour still UNVERIFIED (kakheti.md §4.1). Painter: placeholder only until owner review. |
| Kantsi (drinking horn) | **OK + rule** (owner Q1) | ყანწი | Spelling: ყ = q, so the romanization is **qantsi** (the spec's "Kantsi" is kept only as the code id `kantsi`). Depiction rule → §E. |
| Chokha belt | **OK** | ჩოხის ქამარი | Narrow black leather belt with silver plaques (M) [WIKI-CHOKHA], [GT-CLOTHES]. |
| Obstacle: Grapevine | **OK + rule** | ვაზი | Leaves, tendrils, unripe/ripe bunches are fine. **No wine, no cross-shaped vine** (St Nino's cross is made of vine — sensitivities §3). |

---

## B. Launch region 2 — Kartli · ქართლი

### Cities
| City | ka | In region? | Map-reveal landmark (ka) | Conf. | Source |
|---|---|---|---|---|---|
| Kaspi | კასპი | OK (Shida Kartli) | **Samtavisi Cathedral** · სამთავისის ტაძარი (11th c., near Igoeti). That Igoeti is in Kaspi municipality: UNVERIFIED in this pass (I'm fairly sure). | M / UNVERIFIED (municipality) | [WIKI-SAMTAVISI] |
| Gori | გორი | OK | **Gori Fortress** · გორის ციხე (on the hill in the town centre). Alternative: Uplistsikhe rock-cut town · უფლისციხე. **Avoid the Stalin Museum** in any form. | M | [WIKI-GORIFORT] |
| Khashuri | ხაშური | OK | **Surami Fortress** · სურამის ციხე (Khashuri municipality). Do not retell the legend of the boy walled into the fortress (dark material for a casual game). | M | [GT-SURAMI] |
| Mtskheta | მცხეთა | **OWNER note** | **Svetitskhoveli Cathedral** · სვეტიცხოველი (owner's own example; UNESCO site). | M | [WIKI-SVETI] |

**Mtskheta — city in the "wrong" region?** Administratively Mtskheta is the **capital of the Mtskheta-Mtianeti *mkhare***, not of Shida/Kvemo Kartli. Historically it was the **ancient capital of Kartli**, so as a *historical* region (კუთხე, which is what we use) the spec is defensible. **Recommendation: keep Mtskheta in Kartli** (historically right, and Kartli ends nicely on its holiest city), but the owner should know that players may look for it under Mtskheta-Mtianeti. Swap alternative: Mtskheta → Mtskheta-Mtianeti and add Kareli or Tsalka/Tetritskaro to Kartli. → **OWNER**.

### Items
| Owner item | Verdict | Georgian | Notes |
|---|---|---|---|
| Khabizgina | **OK** (spelling UNVERIFIED) | ხაბიზგინა | Potato-and-cheese khachapuri of **Ossetian origin**, popular in Shida Kartli (M) [GT-OSSKHACH], [GR-KHABIDZ]. Fact copy must say "of Ossetian origin, loved in Kartli" — a respectful nod to a community that lives here, never "Georgian invention". Variant spelling ხაბიძგინა (khabidzgina) seen in sources → native check. |
| Chakapuli | **OK + rule** | ჩაქაფული | Spring lamb-and-tarragon stew, pan-Georgian (L) [CT-FOOD in kakheti.md]. Many recipes add wine → never in copy or art (no bottle). Kartli link is weak (L) but acceptable. |
| Gori apple | **OK** (UNVERIFIED source) | გორული ვაშლი | Shida Kartli/Gori is Georgia's best-known apple area — common knowledge, not sourced in this pass. Safe, no alcohol. |
| Kartlian dress | **OK** | ქართული კაბა | The classic long dress started in Kartli-Kakheti (M) [GT-CLOTHES]. ka uses the established garment name ქართული კაბა ("Georgian dress"); ქართლური კაბა is not a fixed term. Colours UNVERIFIED (kakheti.md §4.2). |
| Chikhtikopi headdress | **OK** | ჩიხტიკოპი | Velvet forehead band + veil (M) [GT-CLOTHES]. Written as one word in ka (hyphenated variant ჩიხტი-კოპი) — native check. |
| Dagger | **OK + rule** (owner Q18) | ხანჯალი | Always **sheathed**, hanging from a belt; never drawn, never pointed at anything (sensitivities §5). |
| Obstacle: Clay Qvevri | **OK + rule** (owner Q1) | თიხის ქვევრი | Depiction rule → §E. Name clash with the **Qvevri Bomb** special (same object twice on the board) → designer/painter must make them look clearly different (see §D). |

---

## C. Launch region 3 — Mtskheta-Mtianeti · მცხეთა-მთიანეთი

Note: this is an **administrative** region (*mkhare*) that covers several historical regions (Mtiuleti, Khevi, Khevsureti, Pshavi, Tianeti…). Fine for the game; its items mostly come from Khevsureti/Pshavi, which are in Dusheti municipality — consistent.

### Cities (all three are in Mtskheta-Mtianeti — OK)
| City | ka | Map-reveal landmark (ka) | Conf. | Source |
|---|---|---|---|---|
| Dusheti | დუშეთი | **Ananuri Fortress** · ანანურის ციხე (on the Aragvi / Zhinvali reservoir) | M | [WIKI-ANANURI] |
| Tianeti | თიანეთი | **Bochorma Fortress** · ბოჭორმის ციხე (Tianeti municipality; 10th c. church in the walls — show the fortress, not the church) | M | [GT-BOCHORMA] |
| Stepantsminda | სტეფანწმინდა | **Gergeti Trinity Church under Mount Kazbegi** · გერგეტის სამება / მყინვარწვერი. The mountain alone is a fine secular alternative. | M | [WIKI-GERGETI] |

### Items
| Owner item | Verdict | Georgian | Notes |
|---|---|---|---|
| Khinkali | **OK** | ხინკალი | Mountain dish of the eastern highlands (M) [WIKI-KHINKALI]. Also the life unit (Golden Khinkali) — fine; the tile and the life icon must look different (tile = plain dough colour, life = gold). |
| Mkhlovana | **OK, rename spelling** (UNVERIFIED) | მხლოვანი | Correct form is **mkhlovani** (მხლოვანი), a beet-leaf/greens-and-cheese pie of the eastern mountains (L) [CT-KHACH], [SAVEUR-KHACH]. Not confirmed for Khevsureti/Pshavi specifically; easy to confuse with *chakhragina/pkhlovana* (Ossetian). Native check. |
| Kalti cheese | **FIX** | → **დამბალხაჭო** (dambalkhacho) | *Kalti* is a **Tushetian** whey cheese (M) [DMO-KALTI] — Tusheti is administratively in **Kakheti** (Akhmeta), not Mtskheta-Mtianeti. **Replace with dambalkhacho**, a soft mould-ripened curd cheese from **Pshavi and Tianeti**, national intangible heritage since 25 Sep 2014 (M/H) [GT-DAMBAL], [WIKI-ICH-GE], [SLOWFOOD-DAMBAL]. Bonus: it ties to the launch city Tianeti. Looks: small rough rounds/balls with a grey-white mould crust (UNVERIFIED — painter needs photo refs). |
| Khevsureti Talavari outfit | **OK + rule** | ტალავარი | The Khevsur name for their dress; short tunic of homespun wool with dense embroidery, beads and coins (M) [GT-CLOTHES], [ENC-KHEVSUR]. **Cross motifs are authentic** — keep them small and part of the embroidery pattern; the tile's silhouette must be the garment, never a cross. Native review. |
| Shield | **OK + rule** | ფარი | Khevsur round buckler (*pari*) of metal or hide, often with encircled-cross ornament (L/M) [KOGEN-PARI], [ENC-KHEVSUR]. Same cross rule as above. Show it alone, not in a fight. |
| Papakha hat | **OK** | ფაფახი | Worn in Pshavi, Khevi, Mtiuleti, Tusheti (M) [WIKI-PAPAKHI]. Romanization **papakhi** (naming standard rule 5); code id stays `papakha`. Duplicate with Adjara → §F. |
| Obstacle: River Cobblestone | **OK** | რიყის ქვა | "Riqis kva" = rounded river stone; Aragvi/Tergi valleys. No issue. |

---

## D. Specials, boosters, lives, bosses (§3–§5)

| Owner name | Verdict | Georgian (final) | Notes |
|---|---|---|---|
| 4-in-a-row "Dagger" | **FIX** (owner Q29) | **Option 1 (recommended): შამფური** (*shampuri*, the grill skewer) · Option 2: **ისარი** (*isari*, arrow) · Option 3: **ოკლავი** (*oklavi*, rolling pin) | Skewer = a straight line through the board, food-themed, not a weapon. Painter: an **empty**, shining skewer, so it doesn't look like the mtsvadi tile. Arrow is the genre-standard metaphor but still a weapon. Rolling pin is homely (khinkali dough) — ოკლავი is the everyday word; native check. |
| 2×2 "Falcon (Mimino)" | **OK, gloss fix** | მიმინო | მიმინო is the **sparrowhawk** (*Accipiter nisus*), not a falcon (falcon = შევარდენი). Keep მიმინო (beloved word, the Danelia film); change the internal en gloss to "Sparrowhawk (Mimino)". Common knowledge, M. |
| L/T "Qvevri Bomb" | **OK + rule** | ქვევრ-ბომბი | Clay jar that bursts into clay dust and shards — no liquid. Must look clearly different from the Kartli Clay Qvevri obstacle (e.g. glowing ornament band). Native check of the compound. |
| 5-in-a-row "Feast Tamada" | **OK + rule** (owner Q1) | თამადა | Depiction rule → §E. |
| Chokha Whip | **OK** | მათრახი | Riding whip (*matrakhi*). Longer flavour name if wanted: ჩოხოსნის მათრახი ("the chokha-wearer's whip"). |
| Mountain Wind | **OK** | მთის ქარი | |
| Golden Khinkali | **OK** | ოქროს ხინკალი | |
| Kakhetian Tamada boss (§3) | **OK + rule** | თამადა | §E. Order text uses "შეაგროვე…", never toasts. |
| Svan hunter boss | **OK + rule** | — | Not launch. No rifle aimed at animals; show him with a staff/hat. |
| Boss order "20 Kantsi horns" | **OK** | — | Collecting horns as objects is fine. |

## E. Depicting Kantsi, Qvevri and the Tamada without drinking (owner Q1)

**Common rules:** no liquid of any kind in or near the object; no glasses, bottles, jugs or grapes *with* these objects; no tilting to a mouth; no toasting gestures or words (no „გაუმარჯოს!", no „დალიე"); no red/purple stains; no "cheers" sound. Applies to art, animation, VFX, audio and copy. **IARC/App Store questionnaires** still need an honest answer about the cultural objects — Team Lead runs them early (owner Q1).

- **Kantsi · ყანწი:** an empty horn shown **on its own**, in profile, with its silver mount, chain and ornament — a craft object, like a museum piece. Open end shows a dark empty interior. Never in a hand, never on a set table, never pointed upward at a mouth. Fact copy talks about horn-and-silver craft, not about drinking.
- **Qvevri · ქვევრი:** egg-shaped unglazed terracotta, standing or half-set in earth, **empty**, lid optional. Breaking = clay shards + dust. Fact copy: "clay vessels shaped by hand", the pottery of Vardisubani (kakheti.md §5), no wine-making. Don't quote the UNESCO title in player text (it contains "wine-making").
- **Tamada · თამადა (special and Kakheti boss):** a warm, dignified elder host at the head of a feast table **laid with food** (bread, churchkhela, fruit, khinkali). Hands: open welcome gesture, or holding bread. No vessel anywhere on screen. Lines are about hospitality, food and stories ("მობრძანდი, სტუმარო!"). The special's icon is the host's face/hat, not a raised horn.

---

## F. Regions after launch — quick flags

| Region | Cities | Items | Obstacle |
|---|---|---|---|
| **Samtskhe-Javakheti** | **FIX**: Vardzia is a cave monastery, not a city → use **Aspindza** (Vardzia lies in Aspindza municipality) and keep Vardzia as Aspindza's landmark. **Sensitivity**: Akhalkalaki's population is mostly **ethnic Armenian**; a Meskhetian-only tile set must not erase them — research needed before this update. | Tatarberagi, Apokhti, Kada, Meskhetian hat: **UNVERIFIED** (not researched). Lechaki: OK (pan-Georgian). **Clay jug: OK + rule** — show it as a water/milk jug (დოქი), never a wine jug. | Rock Slab: OK |
| **Imereti** | OK (all four in Imereti); Kutaisi landmark Bagrati (owner example) | Imeretian khachapuri: OK [GT-IMKHACH]. Mchadi: OK. Kupati: UNVERIFIED (also Megrelian). **Papanaki cap: UNVERIFIED** — no source found for ფაფანაკი; native check. Cloak: UNVERIFIED (which cloak?). **Wine goblet: FIX → კეცი (ketsi)**, the round clay baking dish set on embers for Imeretian khachapuri ("ketsi khachapuri") and cornbread (M) [GT-IMKHACH], [RFERL-KETSI]. Ties to two dishes in the same set and to the Cheese Layer obstacle; no alcohol. | Cheese Layer: OK |
| **Racha-Lechkhumi** | OK | Lobiani, lori: OK (pork fine here). Shkmeruli: OK (named after Shkmeri village — UNVERIFIED in this pass). Gudastviri: OK. **Wooden barrel: OK + rule** — Racha is a wine region (Khvanchkara); show a lidded food barrel, never a wine cask. "Ham barrel" as a concept: UNVERIFIED (Rachian ham is smoked, not barrel-aged). | Ham Barrel: see left |
| **Guria** | OK | Ghvezeli (Gurian Christmas pie with egg): OK [GT-VEGGIE]. Janjukha: OK. **Kvatsarakhi: UNVERIFIED** — the only source calls it a bean dish with walnut sauce, with no Gurian link [GT-VEGGIE]. Chakura: OK (shared with Adjara). Kabalakhi: OK (shared). **Krimanchuli horn: FIX.** კრიმანჭული is **not a horn** — it is the high, yodel-like top voice of western Georgian (esp. Gurian) polyphonic singing (H/M) [POLY-KRIM], [WIKI-KRIM], [UNESCO-POLY]. **Replace with the Lelo ball · ლელოს ბურთი**: the heavy leather ball of *lelo burti*, the Easter field game still played in **Shukhuti, Lanchkhuti** (a Guria city in the spec); national intangible heritage (2014 per most sources, 2019 per one list) (M) [WIKI-LELO], [WIKI-ICH-GE], [OCM-LELO]. Show only the ball (and maybe a crowd); leave out the grave ritual. Keep krimanchuli as a **loading-tip fact and an audio idea**. | Tea Bush: OK |
| **Samegrelo** | OK | Elarji, gebzhalia, Megrelian adjika: OK. Chonguri: OK. Kabalakhi and Chokha: OK but **duplicates** (Kabalakhi ×3 regions, Chokha ×2) — consider a Megrelian-specific item later. | Chili Pepper: OK |
| **Adjara** | OK | Adjarian khachapuri, sinori: OK (adjara.md). Baklava → name it **ფახლავა** (pakhlava), "shared with Turkish cuisine" (adjara.md §2.12). Chakura, chiboni: OK. **Papakha: UNVERIFIED for Adjara** (my research documents the qabalakhi hood, not papakhi) and duplicates Mtskheta-Mtianeti. | Sea Wave: OK |
| **Abkhazia** | OK (all in the Autonomous Republic of Abkhazia) | Whole set **UNVERIFIED**; needs its own research, including the **Abkhaz people's culture** (e.g. "abista" is an Abkhaz word), and a separate sensitivity review before production (sensitivities §1). Chokha, kabalakhi: duplicates. | Mandarin Crate: OK |
| **Svaneti** | OK (Lentekhi = Lower Svaneti; Ushguli is a village community, fine as a stop) | Kubdari, tashmijabi, Svan salt, Svan hat, chuniri: OK (H, Order 2/34 of 2015 — svaneti.md). Tower stone: OK. | Ice and Snow: OK |
| **Tbilisi** | OK (Mtatsminda, Avlabari, Old Tbilisi · ძველი თბილისი) | Mix of all regions — review when designed. | — |

---

## G. UNVERIFIED items from this review (native/owner check)
1. Kakhetian hat — looks. 2. Igoeti/Samtavisi in Kaspi municipality. 3. Khabizgina ka spelling (ხაბიზგინა vs ხაბიძგინა). 4. Gori apple — source. 5. Kartlian dress colours. 6. Chikhtikopi one word vs hyphen. 7. Mkhlovani — spelling and home region. 8. Dambalkhacho — looks. 9. Talavari details/colours. 10. ქვევრ-ბომბი compound. 11. ოკლავი (rolling-pin option). 12. Tatarberagi/apokhti/kada/Meskhetian hat. 13. Kupati region. 14. Papanaki cap. 15. Imeretian cloak. 16. Shkmeruli–Shkmeri. 17. "Ham barrel" concept. 18. Kvatsarakhi. 19. Papakha for Adjara. 20. Abkhazia set (whole region). 21. Kalti ka spelling (only matters if the owner keeps it).
Plus the earlier bible items (kakheti.md §8, adjara.md, svaneti.md) and every string marked `needs native proofread`.

## H. Decisions for the owner
1. **Game title** — `title.option_1..3` in strings.csv (recommended: **სტუმრად საქართველოში**).
2. **4-in-a-row special** — შამფური (recommended) / ისარი / ოკლავი.
3. **Kalti → dambalkhacho**, **Wine goblet → ketsi**, **Krimanchuli → Lelo ball**, **Vardzia → Aspindza**.
4. **Mtskheta** stays in Kartli (recommended) or moves to Mtskheta-Mtianeti.

## Sources (new in this review)
| ID | Source | Rel. |
|---|---|---|
| WIKI-UJARMA | https://en.wikipedia.org/wiki/Ujarma_fortress | M |
| WIKI-GKVEL | https://en.wikipedia.org/wiki/Gurjaani_Kvelatsminda_Church ; https://georgia.travel/gurjaani-kvelatsminda | M |
| WIKI-BATONIS | https://en.wikipedia.org/wiki/Batonis_Tsikhe | M |
| WIKI-SAMTAVISI | https://en.wikipedia.org/wiki/Samtavisi | M |
| WIKI-GORIFORT | https://en.wikipedia.org/wiki/Gori_Fortress | M |
| GT-SURAMI | https://georgia.travel/surami-fortress | M |
| WIKI-SVETI | https://en.wikipedia.org/wiki/Svetitskhoveli_Cathedral | M |
| WIKI-ANANURI | https://en.wikipedia.org/wiki/Ananuri | M |
| GT-BOCHORMA | https://georgia.travel/bochorma-fortress ; https://georgianencyclopedia.ge/en/form_eng/480 | M |
| WIKI-GERGETI | https://en.wikipedia.org/wiki/Gergeti_Trinity_Church | M |
| GT-OSSKHACH | https://georgia.travel/ossetian-khachapuri | M |
| GR-KHABIDZ | https://georgianrecipes.net/2014/03/21/khabidzgina/ | L |
| WIKI-KHINKALI | https://en.wikipedia.org/wiki/Khinkali | M |
| CT-KHACH | https://theculturetrip.com/asia/georgia/articles/a-regional-guide-to-georgian-khachapuri | L |
| SAVEUR-KHACH | https://www.saveur.com/khachapuri-style-guide | L |
| DMO-KALTI | https://dmo.ge/en/news/top-five-least-known-georgian-cheese | L/M |
| GT-DAMBAL | https://georgia.travel/dambalkhacho | M |
| SLOWFOOD-DAMBAL | https://www.fondazioneslowfood.com/en/ark-of-taste-slow-food/dambalkhacho/ | M |
| WIKI-ICH-GE | https://en.wikipedia.org/wiki/Intangible_cultural_heritage_of_Georgia | M |
| ENC-KHEVSUR | https://www.encyclopedia.com/humanities/encyclopedias-almanacs-transcripts-and-maps/khevsur | H |
| GT-CLOTHES | https://georgia.travel/traditional-georgian-clothes | M |
| KOGEN-PARI | https://kogenbudo.org/?p=1535 | L |
| WIKI-PAPAKHI | https://en.wikipedia.org/wiki/Papakhi | M |
| POLY-KRIM | https://polyphony.ge/?p=266 (International Research Center for Traditional Polyphony) ; https://zenodo.org/records/5608208 | H |
| WIKI-KRIM | https://en.wikipedia.org/wiki/Krimanchuli | M |
| UNESCO-POLY | https://en.unesco.org/silkroad/silk-road-themes/intangible-cultural-heritage/georgian-polyphonic-singing | H |
| WIKI-LELO | https://en.wikipedia.org/wiki/Lelo_burti | M |
| OCM-LELO | https://oc-media.org/?p=8821 | M |
| GT-IMKHACH | https://georgia.travel/imeretian-khachapuri | M |
| RFERL-KETSI | https://www.rferl.org/a/best-rfe-rl-stories-week-38/30833884.html | M |
| GT-VEGGIE | https://georgia.travel/a-guide-to-vegetarian-georgian-food | M |
