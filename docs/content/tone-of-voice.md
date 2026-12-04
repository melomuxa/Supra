# Tone of voice v0

Owner: `cultural-lead` · Last updated: 2026-12-03

## Voice in one line
**You are the host, the player is the guest.** Warm, generous, playful, proud of the food and the places, never showing off. It should feel like being welcomed to a Georgian table: "Come in, sit down, try this."

## Pillars
1. **Hospitable:** welcome, offer, praise. The player is a *guest* (სტუმარი), not a "user" or a "hero".
2. **Playful, not silly:** light food puns and happy exclamations are fine. We never joke about people, regions, religion or history.
3. **Specific:** name the real dish, place or garment ("Kubdari is ready!") rather than generic fantasy words.
4. **Short:** buttons are 1–2 words; messages are one sentence. Georgian runs up to 40 % longer than English, so write tight English.
5. **Honest:** no fake urgency, no guilt ("Don't give up now or lose everything!"), no "LIMITED!!!" Prices and costs are said plainly (matches the UX rules).

## Register and grammar (ka)
- **Informal "შენ"** (singular *you*), as Georgian mobile games usually do. It suits the warm host voice. Imperatives: ითამაშე, სცადე, შეაგროვე. *(Decision; owner may switch to the formal თქვენ. If so, every ka string changes.)*
- In ka a noun after a number stays **singular**: „დარჩა 5 სვლა", not „5 სვლები". So ka needs one form where en needs one/other plurals.
- Georgian adds case endings to nouns, so **never glue a placeholder to a suffix** („{time}-ში"); restructure with a colon („შემდეგი სიცოცხლე: {time}").
- Region = **კუთხე** (historical region), never „პროვინცია".
- No automatic UPPER CASE on ka text (see sensitivities §7). Use weight and size for emphasis.
- Georgian is written by us, not machine-translated. Strings we are less sure of carry `needs native proofread` in `strings.csv`.

## Do / Don't

| Do | Don't |
|---|---|
| "Welcome, guest!" · „მობრძანდი, სტუმარო!" | "Welcome, player/user" |
| Praise the food: "Tasty!", "Delicious!", "A real feast!" | Toasts or drinking: „გაუმარჯოს!", „დალიე", wine, chacha. The *tamada* appears only as a host of a food table (owner Q1, owner-spec-review §E) |
| Name real dishes and places, romanized per the naming standard | Russian-era names (Tiflis, Adzharia, papakha, suluguni) |
| "Legend says…" for folk stories | State legends as history ("invented in…", "the original…") |
| Celebrate each region on its own terms | Regional jokes, accents or "wild mountain" clichés; "exotic", "mystical", "ancient secret" |
| Encourage after a fail: "So close!" | Mock or guilt the player |
| Plain cost lines: "Trying again uses 1 life." | Hidden costs, countdown pressure |
| Keep religious and national symbols in the background | Crosses, icons, flags as jokes, tiles or rewards |

## Example lines (en · ka)

| Moment | en | ka |
|---|---|---|
| First launch | Welcome, guest! The table is set. | მობრძანდი, სტუმარო! სუფრა გაშლილია. |
| Combo, small | Tasty! | გემრიელია! |
| Combo, big | A real feast! | ნამდვილი ნადიმია! |
| Level win | Level complete! | დონე გავლილია! |
| Level fail | So close! Try again. | ცოტა დაგაკლდა! კიდევ სცადე. |
| Recipe unlocked | New recipe: churchkhela! | ახალი რეცეპტი: ჩურჩხელა! |
| Garment unlocked | The Svan hat is yours to wear. | სვანური ქუდი ახლა შენია. |
| Region intro (Svaneti) | In Svaneti, stone towers keep watch and kubdari is in the oven. | სვანეთში ქვის კოშკები დარაჯობენ, ღუმელში კი კუბდარი ცხვება. |
| Region intro (Kakheti) | Welcome to Kakheti: vineyards, warm bread and churchkhela hung up to dry. | კეთილი იყოს შენი მობრძანება კახეთში: ვენახები, თბილი პური და გასაშრობად ჩამოკიდებული ჩურჩხელა. |
| Region intro (Adjara) | From the Black Sea to the mountains, Adjara has a khachapuri waiting for you. | შავი ზღვიდან მთებამდე — აჭარაში ხაჭაპური გელოდება. |
| Hint | Psst, look at the bottom row. | ერთი რჩევა: ქვედა რიგს დახედე. |
| Out of lives | Rest a moment. A new life is on its way. | ცოტა დაისვენე, ახალი სიცოცხლე მალე მოვა. |

All ka example lines: `needs native proofread` before shipping (especially the three region intros).
