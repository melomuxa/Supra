# M3 phone run-sheet (owner, Q13) — სუფრა

Owner: `qa-tester` · 2026-12-05 · Build: M3 (Golden Khinkali, save, resume, settings, stub ads). No tools needed, only the phone and a watch. Tick **P** (pass) or **F** (fail) and write what you saw. **[PHONE]** = only a phone can answer it.

**Read first.** (1) Ads are a **stub**: pressing the ad button gives the reward at once, with no real ad. Airplane mode does not change it (real offline handling arrives with the ad SDK, M5). (2) The two `DEV:` buttons on the list (English text) exist only in debug builds; a release build has none. (3) Khinkali = ხინკალი. A full set is 3. Start on a fresh install (delete the app first) with the phone clock on automatic.

| # | Steps | You should see | P / F |
|---|---|---|---|
| 1 | Open the app the first time. | List with three full golden dumplings top left and ყველა ოქროს ხინკალი შენთანაა; gear top right; nothing hidden under the notch / Dynamic Island. | ☐ ☐ |
| 2 | Open any level, play to the goal. | Win popup დონე გავლილია! with stars; Khinkali still 3. | ☐ ☐ |
| 3 | Open a level, let the moves run out (or play badly). | Popup სვლები ამოიწურა with the button უყურე რეკლამას: +5 სვლა and არა, გმადლობ. Khinkali still 3 at this point. | ☐ ☐ |
| 4 | Tap არა, გმადლობ. | Popup now shows 2 solid and 1 dashed dumpling, text 1 ოქროს ხინკალი დაიხარჯა., countdown შემდეგი ხინკალი: 20:00 (or just under), buttons კიდევ სცადე and რუკაზე დაბრუნება. | ☐ ☐ |
| 5 | Fail again, this time tap უყურე რეკლამას: +5 სვლა. | Popup closes, +5 სვლა toast, 5 more moves; Khinkali not taken. Fail a second time: goes straight to the result popup, one Khinkali taken (once). | ☐ ☐ |
| 6 | Open a level, do **not** move. პაუზა, read the caption, დონის დატოვება. | Caption says leaving costs no Khinkali; leaves at once; count unchanged. | ☐ ☐ |
| 7 | Open a level, make one move. პაუზა, read the caption, დონის დატოვება. | Caption says it counts as a loss and costs 1; a confirm დატოვებ დონეს? appears; გაგრძელება stays; confirming takes exactly 1 Khinkali. | ☐ ☐ |
| 8 | **[PHONE]** Open a level, make 2-3 moves, note the board and score. Swipe the app away (kill). Reopen. | Straight onto the same board, same score and moves, toast გრძელდება დონე N; Khinkali count unchanged. Leaving now costs 1 as in case 7. | ☐ ☐ |
| 9 | **[PHONE]** Lose until 0 Khinkali (3 fails). Tap a level; tap the dumplings. | Popup ოქროს ხინკალი აღარ დაგრჩა with countdown, an ad button (+1, labelled რეკლამა, with დღეს კიდევ დარჩა: 5) and რუკაზე დაბრუნება / X always work. Ad button gives +1 and the popup becomes თამაში. | ☐ ☐ |
| 10 | **[PHONE]** With fewer than 3 Khinkali note the countdown (e.g. 17:30). Close the app completely for 2 minutes, reopen. | Countdown is about 2 min lower (15:30, +-10 s). It never restarts at 20:00. | ☐ ☐ |
| 11 | **[PHONE]** With 2 Khinkali: Settings > Date & Time, switch **off** automatic, set the clock **1 day back**. Open the app. Then set it back to automatic. | No free Khinkali at any point; the wait never exceeds about 20 min. (Known and accepted: setting the clock **forward** refills Khinkali.) Turn automatic time back on after. | ☐ ☐ |
| 12 | **[PHONE]** Look at the list and a level on your phone (notch / Dynamic Island, home bar). | Khinkali countdown and gear fully visible below the island; the booster buttons and bottom buttons do not touch the home bar. | ☐ ☐ |
| 13 | პარამეტრები (gear). Turn off მცირე დახმარება; set ტექსტის ზომა to დიდი; turn off ვიბრაცია. Kill the app, reopen, open the settings. | All three kept; text is larger; nothing cut off or unreachable. Then try ძალიან დიდი: **known problem (bug 013)**: gear may be off-screen; write what you see. Set back to ჩვეულებრივი. | ☐ ☐ |
| 14 | **[PHONE]** Airplane mode on, fail a level. | Same as case 3 (stub ad answers anyway). Write down anything odd; this case only becomes real in M5. | ☐ ☐ |
| 15 | **[PHONE]** Rotation lock off, turn the phone sideways on the list and in a level. | Game stays portrait and nothing breaks. | ☐ ☐ |
| 16 | **[PHONE]** In a level (after a move) get a phone call or a notification banner, then return. | Board, score, moves and Khinkali unchanged; no move lost or doubled; a missed call during a cascade finishes it. | ☐ ☐ |
| 17 | **[PHONE]** Home button mid-level, wait 1 min, return. Then lock the screen and unlock. | Same board; the level is not lost. | ☐ ☐ |

**Report back:** phone model, iOS / Android version, build (debug / release), the P/F list, any screenshot of a wrong screen, and the exact time you changed the clock in case 11. QA files bugs from it. Not covered here: real ads (M5), purchases (none), low storage, Georgian text proofreading by a native reader.
