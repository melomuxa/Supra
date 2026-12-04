# Naming & romanization standard v0

Owner: `cultural-lead` · Last updated: 2026-12-03 (v1: owner decisions Q1, Q17, Q21, Q29, Q32 applied; launch terms added) · Applies to: every doc, string, asset name and line of code that writes a Georgian word in Latin letters.

> **Players see only Georgian (owner Q32).** Mkhedruli in `client/data/i18n/strings.csv` (`ka` column) is the only player-facing form. Latin forms below are for the team: docs, the internal `en` column, asset names and code ids. Where this file says "en UI", read "internal English reference".

## 1. Rules

1. **Mkhedruli is the source of truth.** Every Georgian term has one canonical Mkhedruli spelling (table below). The Latin forms are derived from it, never the other way round.
2. **Romanization system: the Georgian National System of Romanization** (made in 2002 by the State Department of Geodesy and Cartography and the Institute of Linguistics; approved by Presidential Decree No. 109 of 24 Feb 2011; adopted by BGN/PCGN in 2009). Letter table in §3. Sources: [UK-PCGN], [WIKI-ROM].
3. **Two Latin forms per term:**
   - **Full form**: the national system *with* the apostrophe that marks ejective consonants (კ k', პ p', ტ t', წ ts', ჭ ch', ყ q'). Used in this table, in VO/pronunciation notes and in linguistic discussion.
   - **Display form**: the full form **with the apostrophes removed**. Used in **all player-facing English text, asset names, file names and code IDs**.
   - *Why (decision):* apostrophes look like typos to players, break search and IDs, and clash with English possessives. We lose the ejective/aspirate contrast (e.g. *k* vs *k'*), so the full form is kept here as the reference. Owner may overrule.
4. **Exonym exceptions (English only).** Where a place or people has an established English name, the en UI uses it: **Georgia** (not Sakartvelo), **Abkhazia**, **Tskhinvali region** (wording from the Law of Georgia on Occupied Territories; see `sensitivities.md` §1), **Adjara**.
   - **Adjara decision:** the en display name is **Adjara**, adjective **Adjarian**. This is the most widely recognised English spelling, and the project already uses it. Variants: **Ajara** (official spelling of the regional government and georgia.travel) and **Achara** (strict national system; used in Sakpatenti GI registrations). Dish names still use the national system: *acharuli khachapuri*, glossed "Adjarian khachapuri". → **Decided (owner Q17): "Adjara" everywhere.**
5. **No Russian-mediated forms.** Not: Tiflis, Adzharia/Ajaria, Kakhetia, Svanetia, Mingrelia (→ Samegrelo), papakha (→ papakhi), gazyri (→ masrebi), cherkeska (→ chokha), suluguni (→ sulguni), khachapuri-po-adjarski, etc.
6. **External titles are quoted as written.** **Qvevri exception (v1):** the national system gives *kvevri* (ქ = k), but the owner spec and UNESCO both use **qvevri**, so the team's Latin form is **qvevri** (ids: `clay_qvevri`, `qvevri_bomb`), treated like an exonym.
6a. **Code-id aliases (v1).** Tile ids follow the owner-spec item names so they match the designer's `client/data/tiles.json`, even where the romanization differs: `kantsi` (correct: *qantsi*), `papakha` (correct: *papakhi*), `mkhlovana` (correct: *mkhlovani*). In docs, write the correct form; never show either to players. GI registrations keep their registered Latin form (Acharuli Chlechili, Tushuri Guda, Svanuri Sulguni), which matches our display form anyway.
7. **Capitalisation (en):** proper nouns are capitalised (Kakheti, Lamproba, Chakrulo); dish and garment names are lower case in running text (khachapuri, chokha) and title case only on cards and buttons.
8. **Plurals (en):** Georgian food and garment names do not take an English -s ("Collect 5 churchkhela", "3 chokha"). English nouns (grapes, mandarins, tea leaves) take normal English plurals, which requires `.one` / `.other` string keys (see `strings.csv` notes).
9. **Italics:** in docs, Georgian words are italic on first use. In the game UI they are not italic (font coverage).
10. **IDs (v1):** lower-case ASCII snake_case, `<region>.<item>` as in `client/data/tiles.json` (`kakheti.churchkhela`, `mtskheta_mtianeti.khinkali`). String keys: `tile.<region>.<item>`, `special.*`, `booster.*`, `obstacle.*`, `region.<id>`, `city.<id>`, `landmark.<city>`, `title.option_N`, `ui.*`. Aliases: rule 6a.
11. **ka text** uses standard literary Georgian spelling. Svan, Laz and dialect words appear in ka text only after a native speaker of that language/dialect has checked them, marked like this: „კუბედ" (სვან.).
12. **One spelling per term.** Variants found in sources are listed in the Variants column so people can search for them, but they are never used in the game.
13. A Mkhedruli spelling marked **UNVERIFIED** must not ship until a native speaker confirms it.

## 2. Canonical spelling table

Columns: **Mkhedruli · full (national) · display (en) · English gloss · variants / notes.** Status: blank = OK, **UNV** = Mkhedruli or meaning unverified, **AVOID** = do not use in game copy (see sensitivities).

### 2.1 Country, regions, places

| Mkhedruli | Full | Display | Gloss | Variants / notes |
|---|---|---|---|---|
| საქართველო | sakartvelo | Sakartvelo | Georgia (country) | en UI uses "Georgia" |
| კახეთი | k'akheti | Kakheti | region in the east | |
| აჭარა | ach'ara | **Adjara** (exonym, rule 4) | Autonomous Republic in the south-west | Ajara (gov't), Achara (national) |
| აჭარული | ach'aruli | acharuli | Adjarian (adj.) | en adjective "Adjarian" |
| სვანეთი | svaneti | Svaneti | region in the north-west | not "Svanetia" |
| ზემო სვანეთი | zemo svaneti | Zemo Svaneti | Upper Svaneti | en UI: "Upper Svaneti" |
| ქვემო სვანეთი | kvemo svaneti | Kvemo Svaneti | Lower Svaneti | en UI: "Lower Svaneti" |
| სამეგრელო | samegrelo | Samegrelo | region (future world) | not "Mingrelia" |
| თუშეთი | tusheti | Tusheti | highland region (admin. in Kakheti) | |
| აფხაზეთი | apkhazeti | Abkhazia (exonym) | Autonomous Republic of Abkhazia | sensitivities §1 |
| ცხინვალის რეგიონი | tskhinvalis regioni | Tskhinvali region | per Law on Occupied Territories | sensitivities §1; don't use "South Ossetia" as a stand-alone label |
| თბილისი | tbilisi | Tbilisi | capital | |
| თელავი | telavi | Telavi | Kakheti's centre | |
| სიღნაღი | sighnaghi | Sighnaghi | Kakhetian hill town | |
| ალავერდი | alaverdi | Alaverdi | monastery, Kakheti | |
| ალაზანი | alazani | Alazani | river/valley, Kakheti | "Alazani Valley" |
| ლაგოდეხი | lagodekhi | Lagodekhi | protected area, Kakheti | |
| ვარდისუბანი | vardisubani | Vardisubani | pottery village, Kakheti | |
| დავით გარეჯი | davit gareji | Davit Gareji | monastery complex, Kakheti | David Gareja/Gareji; sensitivities §1 |
| პანკისი | p'ank'isi | Pankisi | gorge, Kakheti | |
| ბათუმი | batumi | Batumi | Adjara's capital | |
| ქობულეთი | kobuleti | Kobuleti | Adjarian coast town | |
| ჩაქვი | chakvi | Chakvi | tea village, Adjara | |
| ხულო | khulo | Khulo | Upper Adjara | |
| ბეშუმი | beshumi | Beshumi | Shuamtoba venue | |
| მახუნცეთი | makhuntseti | Makhuntseti | bridge/waterfall, Adjara | |
| მწვანე კონცხი | mts'vane k'ontskhi | Mtsvane Kontskhi | Green Cape (botanical garden) | |
| მესტია | mest'ia | Mestia | Svaneti's centre | |
| უშგული | ushguli | Ushguli | Svan village community | |
| ჩაჟაში | chazhashi | Chazhashi | UNESCO core village | |
| შხარა | shkhara | Shkhara | Georgia's highest peak | |
| ლენტეხი | lent'ekhi | Lentekhi | Lower Svaneti | |
| კუთხე | k'utkhe | kutkhe | region (historical-ethnographic) | **ka UI word for "region"** |
| მხარე | mkhare | mkhare | administrative region | not used in UI |

### 2.2 Food & drink

| Mkhedruli | Full | Display | Gloss | Variants / notes |
|---|---|---|---|---|
| ჩურჩხელა | churchkhela | churchkhela | nuts on a string coated in thickened grape juice | |
| ჯანჯუხა | janjukha | janjukha | west-Georgian churchkhela (hazelnut, corn flour) | **UNV** Mkhedruli |
| თათარა | tatara | tatara | grape-must pudding | |
| ბადაგი | badagi | badagi | boiled grape must | |
| შოთის პური | shotis p'uri | shotis puri | crescent tone bread | shoti, shotti |
| დედას პური | dedas p'uri | dedas puri | "mother's bread" (Kakhetian name) | dedis puri / დედის პური (georgia.travel) |
| თონე | tone | tone | cylindrical clay bread oven | tonis puri / თონის პური = tone bread |
| მწვადი | mts'vadi | mtsvadi | grilled skewered meat | not "shashlik" |
| წალამი | ts'alami | tsalami | vine cuttings for the fire | |
| ხაშლამა | khashlama | khashlama | boiled meat | |
| ყურძენი | q'urdzeni | qurdzeni | grapes | en UI: "grapes" |
| საფერავი | saperavi | saperavi | dark grape variety | |
| რქაწითელი | rkats'iteli | rkatsiteli | white grape variety | |
| ფხალი | pkhali | pkhali | greens with walnut paste | pan-Georgian |
| ნიგოზი | nigozi | nigozi | walnut | en UI: "walnuts" |
| თუშური გუდა | tushuri guda | tushuri guda | Tushetian sack-ripened cheese (AO No. 14) | en UI: "guda cheese" |
| ჩაქაფული | chakapuli | chakapuli | lamb-tarragon stew | alternate only (wine) |
| ქვევრი | kvevri | **qvevri** (rule 6) | egg-shaped clay vessel | owner Q1: allowed as an **empty** clay object, never with wine |
| თიხის ქვევრი | tikhis kvevri | tikhis qvevri | Clay Qvevri — Kartli obstacle | |
| ქვევრ-ბომბი | kvevr-bombi | qvevri bomb | L/T special | **UNV** compound |
| რთველი | rtveli | rtveli | grape harvest | |
| სუფრა | supra | supra | feast / laid table | |
| ხაჭაპური | khach'ap'uri | khachapuri | cheese bread | |
| აჭარული ხაჭაპური | ach'aruli khach'ap'uri | acharuli khachapuri | Adjarian (boat) khachapuri | "adjaruli", "ajaruli" — not used |
| ბორანო | borano | borano | cheese fried in clarified butter | |
| სინორი | sinori | sinori | rolled thin dough with curd & butter | |
| იუხა | iukha | iukha | thin dough sheets for sinori | **UNV** Mkhedruli |
| ჩირბული | chirbuli | chirbuli | Adjarian egg dish | |
| აჭარული ჩლეჩილი | ach'aruli chlechili | acharuli chlechili | Adjarian rope cheese (GI No. 7) | en UI: "chlechili cheese" |
| აჩმა | achma | achma | layered cheese pie | |
| ყაიმაღი | q'aimaghi | qaimaghi | mountain cream | kaimaghi (georgia.travel) |
| ერბო | erbo | erbo | clarified butter | |
| იაღი | iaghi | iaghi | clarified/salted butter (Adjara) | **UNV** Mkhedruli |
| მჭადი | mch'adi | mchadi | cornbread | |
| ქაფშია | kapshia | kapshia | Black Sea anchovy | ქაფშა kapsha |
| მანდარინი | mandarini | mandarini | mandarin | en UI: "mandarin(s)" |
| ჩაი | chai | chai | tea | en UI: "tea leaves" |
| მაჯუნი | majuni | majuni | wedding sweet (rice, honey, pepper) | **UNV** Mkhedruli |
| ფახლავა | pakhlava | pakhlava | baklava-type sweet | shared with Turkish cuisine |
| — | — | burme | rolled syrup pastry (Adjara) | **UNV** Mkhedruli |
| კუბდარი | k'ubdari | kubdari | Svan meat pie | Svan *kubed* (order) vs *kuptaari* (georgia.travel) — **UNV** |
| ფეტვიანი ხაჭაპური | pet'viani khach'ap'uri | petviani khachapuri | Svan millet khachapuri | Svan *petvraali* — **UNV** Mkhedruli |
| ფეტვი | pet'vi | petvi | millet | |
| თაშმიჯაბი | tashmijabi | tashmijabi | potato-cheese mash | 2015 order: თაშმჯაბი; "Svan elarji" |
| ელარჯი | elarji | elarji | Megrelian cornmeal-cheese dish | |
| სვანური მარილი | svanuri marili | svanuri marili | Svan salt | en UI: "Svan salt" |
| უცხო სუნელი | utskho suneli | utskho suneli | blue fenugreek | |
| გიცრული | gitsruli | gitsruli | Svan mountain herb (identity debated) | **UNV** Mkhedruli |
| სულგუნი | sulguni | sulguni | stretched-curd cheese | not "suluguni" |
| სვანური სულგუნი | svanuri sulguni | svanuri sulguni | Svan sulguni (GI No. 11) | |
| შებოლილი | shebolili | shebolili | smoked | |
| ჭვიშტარი | ch'visht'ari | chvishtari | cornbread with cheese | |
| თაფლი | tapli | tapli | honey | en UI: "honey" |
| კარტოფილი | k'art'opili | kartopili | potato | |
| ჭაჭა | ch'ach'a | chacha | grape spirit | **AVOID** |
| თამადა | tamada | tamada | feast host / toastmaster | allowed (owner Q1): 5-in-a-row special + Kakheti boss, **never with drinking or toasts** (owner-spec-review §E) |
| ხაბიზგინა | khabizgina | khabizgina | potato-and-cheese khachapuri of Ossetian origin (Kartli) | **UNV** spelling; variant ხაბიძგინა |
| ვაშლი | vashli | vashli | apple | |
| გორული ვაშლი | goruli vashli | goruli vashli | Gori apple (Kartli tile) | |
| ხინკალი | khink'ali | khinkali | dumplings (Mtskheta-Mtianeti tile) | |
| ოქროს ხინკალი | okros khink'ali | okros khinkali | **Golden Khinkali** — the life unit | |
| მხლოვანი | mkhlovani | mkhlovani | greens-and-cheese pie, eastern mountains | **UNV**; spec "Mkhlovana" (id alias) |
| დამბალხაჭო | dambalkhach'o | dambalkhacho | mould-ripened curd cheese, Pshavi/Tianeti | proposed replacement for kalti |
| ყალთი | q'alti | qalti | Tushetian whey cheese ("Kalti") | **UNV** spelling; FIX proposed (Tushetian, not Mtskheta-Mtianeti) |
| კეცი | k'etsi | ketsi | clay baking dish (Imereti) | proposed replacement for the Wine goblet |
| შამფური | shampuri | shampuri | grill skewer | 4-in-a-row special, option 1 (recommended) |
| ოკლავი | ok'lavi | oklavi | rolling pin | 4-in-a-row special, option 3; **UNV** register (colloquial) |
| ღვეზელი | ghvezeli | ghvezeli | pie (Gurian Christmas pie) | post-launch |
| კვაწარახი | — | kvatsarakhi | (spec: Gurian dish) | **UNV** Mkhedruli and meaning |

### 2.3 Clothing

| Mkhedruli | Full | Display | Gloss | Variants / notes |
|---|---|---|---|---|
| ჩოხა | chokha | chokha | men's long wool coat | not "cherkeska" |
| ახალუხი | akhalukhi | akhalukhi | inner garment under the chokha | arkhalukhi, arkhalig |
| მასრები | masrebi | masrebi | cartridge holders on the chokha | "gazyri" (Russian) — not used; **UNV** term |
| ფაფახი | papakhi | papakhi | tall fur hat | "papakha" — not used |
| ქუდი | kudi | kudi | hat | |
| კახური ქუდი | k'akhuri kudi | kakhuri kudi | Kakhetian felt hat | |
| სვანური ქუდი | svanuri kudi | svanuri kudi | Svan felt hat | en UI: "Svan hat" |
| ნაბადი | nabadi | nabadi | felt cloak | "burka" (Russian) — not used |
| ქამარი | kamari | kamari | belt (men's) | |
| სარტყელი | sart'q'eli | sartqeli | belt, sash | "sartkeli" — not used |
| ხანჯალი | khanjali | khanjali | dagger | "kinjal" — not used; sensitivities §5 |
| ქალამანი | kalamani | kalamani | soft rawhide shoes | |
| ყულაჯა | q'ulaja | qulaja | men's fitted upper garment (noble) | kulaja (museum) |
| ჩიხტი-კოპი | chikht'i-k'op'i | chikhti-kopi | women's velvet forehead band | |
| ლეჩაქი | lechaki | lechaki | women's veil / headscarf | |
| ქართული კაბა | kartuli k'aba | kartuli kaba | women's long dress | |
| ოქრომკედი | okromk'edi | okromkedi | gold-thread embroidery | |
| ყაბალახი | q'abalakhi | qabalakhi | hood | kabalakhi, "bashlyk" — not used |
| ზუბუნი | zubuni | zubuni | inner coat / long dress (Adjara) | |
| ჩაქურა | chakura | chakura | Adjarian chokha | **UNV** Mkhedruli |
| პერანგი | p'erangi | perangi | shirt | |
| შარვალი | sharvali | sharvali | trousers | |
| ფეშტემალი | pesht'emali | peshtemali | apron (Adjara) | |
| სამოსი | samosi | samosi | garment, attire | |
| ჩიხტიკოპი | chikht'ik'op'i | chikhtikopi | (= ჩიხტი-კოპი above) Kartli tile spelling | **v1: one word in ka**; hyphen variant — **UNV** which is standard |
| ჩოხის ქამარი | chokhis kamari | chokhis kamari | Chokha belt — Kakheti tile | |
| ყანწი | q'ants'i | **qantsi** | drinking horn — Kakheti tile | spec "Kantsi" (id alias); owner Q1: empty horn, never with drink |
| ტალავარი | t'alavari | talavari | Khevsur traditional dress | |
| ფარი | pari | pari | shield (Khevsur round buckler) | |
| მათრახი | matrakhi | matrakhi | whip — Chokha Whip booster | flavour name: ჩოხოსნის მათრახი |
| ჩოხოსანი | chokhosani | chokhosani | man wearing a chokha | |

### 2.4 Culture, music, festivals

| Mkhedruli | Full | Display | Gloss | Variants / notes |
|---|---|---|---|---|
| ჩაკრულო | chak'rulo | Chakrulo | Kakhetian polyphonic song | |
| მრავალხმიანობა | mravalkhmianoba | mravalkhmianoba | polyphony | |
| ალავერდობა | alaverdoba | Alaverdoba | feast at Alaverdi | |
| თათარაობა | tataraoba | Tataraoba | tatara-making custom | **UNV** Mkhedruli |
| ბადაგობა | badagoba | Badagoba | grape-must festival | **UNV** Mkhedruli |
| ხორუმი | khorumi | Khorumi | Adjarian war dance | |
| შუამთობა | shuamtoba | Shuamtoba | Upper Adjarian summer festival | |
| ლაზური | lazuri | Lazuri | Laz (language) | |
| ლამპრობა | lamp'roba | Lamproba | Svan torch festival | |
| ჭუნირი | ch'uniri | chuniri | Svan bowed string instrument | |
| ჩანგი | changi | changi | harp | |
| კოშკი | k'oshk'i | koshki | tower | en UI: "tower" |
| მაჩუბი | machubi | machubi | Svan dwelling | **UNV** |
| ბორჯღალი | borjghali | borjghali | solar ornament | sensitivities §3 |
| კრიმანჭული | k'rimanch'uli | krimanchuli | yodel-like top voice in Gurian/western polyphony | **not a horn**; loading-tip/audio only |
| ლელოს ბურთი | lelos burti | lelos burti | the Lelo ball (Shukhuti, Guria) | proposed replacement for "Krimanchuli horn" |
| ისარი | isari | isari | arrow | 4-in-a-row special, option 2 |
| მიმინო | mimino | Mimino | **sparrowhawk** (not falcon = შევარდენი) | 2x2 special |
| მთის ქარი | mtis kari | mtis kari | Mountain Wind booster | |
| ვაზი | vazi | vazi | grapevine — Kakheti obstacle | |
| რიყის ქვა | riq'is kva | riqis kva | river cobblestone — Mtskheta-Mtianeti obstacle | |
| ფიგურა | pigura | pigura | a board piece (tile) in player text | **UNV**; colloquial ფიშკა avoided |
| დონე | done | done | level / round | owner says "round"; ka games say დონე |
| სვლა | svla | svla | move | |
| ქულა | kula | kula | score, points | |
| მიზანი | mizani | mizani | target / goal | |
| ალბომი | albomi | albomi | collection album | |

### 2.5 Launch regions, cities and landmarks (v1)

| Mkhedruli | Full | Display | Gloss | Notes |
|---|---|---|---|---|
| ქართლი | kartli | Kartli | historical region, launch region 2 | |
| მცხეთა-მთიანეთი | mtskheta-mtianeti | Mtskheta-Mtianeti | admin. region, launch region 3 | |
| საგარეჯო | sagarejo | Sagarejo | city, Kakheti | |
| გურჯაანი | gurjaani | Gurjaani | city, Kakheti | |
| კასპი | k'aspi | Kaspi | city, Kartli | |
| გორი | gori | Gori | city, Kartli | |
| ხაშური | khashuri | Khashuri | city, Kartli | |
| მცხეთა | mtskheta | Mtskheta | city, Kartli (admin.: Mtskheta-Mtianeti) | owner note, review §B |
| დუშეთი | dusheti | Dusheti | city, Mtskheta-Mtianeti | |
| თიანეთი | tianeti | Tianeti | city, Mtskheta-Mtianeti | |
| სტეფანწმინდა | st'epants'minda | Stepantsminda | city, Mtskheta-Mtianeti | not "Kazbegi" for the town |
| უჯარმის ციხე | ujarmis tsikhe | Ujarma Fortress | landmark, Sagarejo | |
| გურჯაანის ყველაწმინდა | gurjaanis q'velats'minda | Gurjaani Kvelatsminda | landmark, Gurjaani | |
| სიღნაღის გალავანი | sighnaghis galavani | Sighnaghi walls | landmark, Sighnaghi | |
| ბატონის ციხე | bat'onis tsikhe | Batonis Tsikhe | landmark, Telavi | |
| სამთავისის ტაძარი | samtavisis t'adzari | Samtavisi Cathedral | landmark, Kaspi | |
| გორის ციხე | goris tsikhe | Gori Fortress | landmark, Gori | |
| სურამის ციხე | suramis tsikhe | Surami Fortress | landmark, Khashuri | |
| სვეტიცხოველი | svet'itskhoveli | Svetitskhoveli | landmark, Mtskheta | |
| ანანურის ციხე | ananuris tsikhe | Ananuri Fortress | landmark, Dusheti | |
| ბოჭორმის ციხე | boch'ormis tsikhe | Bochorma Fortress | landmark, Tianeti | |
| გერგეტის სამება | gergetis sameba | Gergeti Trinity | landmark, Stepantsminda | |
| მყინვარწვერი | mq'invarts'veri | Mkinvartsveri | Mount Kazbegi | |
| ასპინძა | asp'indza | Aspindza | proposed city instead of Vardzia | post-launch |

### 2.6 Game title options (owner Q31)
| Mkhedruli | Gloss |
|---|---|
| სტუმრად საქართველოში | A Guest in Georgia (recommended) |
| საქართველოს გემო და ფერი | Taste and Colour of Georgia |
| სუფრიდან სუფრამდე | From Table to Table |

## 3. Letter table (national system, for reference)

ა a · ბ b · გ g · დ d · ე e · ვ v · ზ z · თ t · ი i · კ k' · ლ l · მ m · ნ n · ო o · პ p' · ჟ zh · რ r · ს s · ტ t' · უ u · ფ p · ქ k · ღ gh · ყ q' · შ sh · ჩ ch · ც ts · ძ dz · წ ts' · ჭ ch' · ხ kh · ჯ j · ჰ h
Display form = drop every apostrophe.

## Sources
- [UK-PCGN] UK PCGN, "Romanization of Georgian" (Jan 2025) — https://assets.publishing.service.gov.uk/media/67990616636f8db3c2707143/ROMANIZATION_OF_GEORGIAN_Jan_25.pdf — H
- [WIKI-ROM] Wikipedia, "Romanization of Georgian" — https://en.wikipedia.org/wiki/Romanization_of_Georgian — M
- Regional spellings: see the source lists in `regions/*.md` (GI specifications, heritage orders, georgia.travel).
