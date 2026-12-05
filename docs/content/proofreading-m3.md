# M3 proofreading list (owner, Q22)

Owner: `cultural-lead` · 2026-12-05 · Source: `client/data/i18n/strings.csv` · Spec: `docs/ux/m3-screens.md` §6

How to use: read the Georgian aloud and ask "would a Georgian game say this?" Write OK or a fix in the last column. Rules: informal შენ (Q21). A noun after a number stays singular. No suffix glued to `{n}`, `{time}` or `{max}`. No guilt, no "easy mode", no drinking words. Confidence: H = sure, M = probably fine but check the wording, L = please choose or rewrite.

## Khinkali bar (level list, HUD, popups)
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.khinkali.full | ყველა ოქროს ხინკალი შენთანაა | All Golden Khinkali are yours | M | Is the short form შენთანაა OK, or do you want შენთან არის? | |
| ui.khinkali.next_in | შემდეგი ხინკალი: {time} | Next khinkali in mm:ss | H | | |
| ui.khinkali.new | ახალი ოქროს ხინკალი მოიხარშა! | A new Golden Khinkali is ready! (literally "is boiled") | M | Is the boiling joke clear? It goes with empty.body | |
| ui.khinkali.count_label | ოქროს ხინკალი: {n}, მაქსიმუმ {max} | Golden Khinkali: n, at most max (screen reader only) | L | Better phrasing for "n of max" without a suffix on {max}? | |

## Fail popup (S11)
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.fail.extra_moves_offer | გინდა კიდევ 5 სვლა, რომ დონე დაასრულო? | Want 5 more moves to finish this level? | H | | |
| ui.ad.watch_moves | უყურე რეკლამას: +5 სვლა | Watch an ad: +5 moves | M | უყურე რეკლამას or ნახე რეკლამა? | |
| ui.ad.no_thanks | არა, გმადლობ | No, thanks | M | Informal გმადლობ (matches შენ) or the more usual გმადლობთ? | |
| ui.fail.khinkali_lost **(changed)** | 1 ოქროს ხინკალი დაიხარჯა. | 1 Golden Khinkali was used | M | Was "ამჯერად 1 ოქროს ხინკალი დაკარგე" ("you lost"). Changed to a neutral statement. OK? | |
| ui.fail.first | ეს ყველას ემართება ხოლმე. | It happens to everyone. | H | Warm enough? | |
| ui.ad.moves_added | +5 სვლა | +5 moves (toast) | H | | |

## Pause and leaving (S08, S27)
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.pause.quit_free **(changed)** | ჯერ სვლა არ გაგიკეთებია — თუ ახლა გახვალ, ოქროს ხინკალი არ დაიხარჯება. | You haven't moved yet, so leaving uses no Khinkali | M | Dropped უფასოდ ("for free", sounds like a price). Is „სვლის გაკეთება" natural? | |
| ui.pause.quit_costs **(changed)** | თუ ახლა გახვალ, დონე წაგებულად ჩაითვლება და 1 ოქროს ხინკალი დაიხარჯება. | Leaving now counts as a loss and uses 1 Golden Khinkali | M | წაგებულად ჩაითვლება natural? | |
| ui.quit.confirm_title | დატოვებ დონეს? | Leave the level? | M | Or გინდა დონის დატოვება? | |

## Out of Khinkali (S12) and ads
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.ad.label | რეკლამა | Ad (badge) | H | | |
| ui.ad.watch_khinkali | უყურე რეკლამას: +1 ოქროს ხინკალი | Watch an ad: +1 Golden Khinkali | M | Same verb question as watch_moves | |
| ui.ad.left_today | დღეს კიდევ დარჩა: {n} | Left for today: n | L | Is it clear this counts ad Khinkali? Better wording welcome | |
| ui.ad.daily_done | დღევანდელი დამატებითი ხინკალი უკვე მიიღე. ხვალ ისევ შეძლებ. | You've had today's extra khinkali. More tomorrow. | M | "დამატებითი ხინკალი" as a collective, OK? | |
| ui.ad.failed | რეკლამა ახლა ვერ ჩაიტვირთა. ცოტა ხანში ისევ სცადე. | The ad couldn't load. Try again soon. | H | | |
| ui.ad.not_finished | რეკლამა ბოლომდე არ დასრულდა, ამიტომ ჯილდო არ დაემატა. | The ad didn't finish, so no reward | M | ჯილდო or ბონუსი? | |
| ui.ad.khinkali_added | +1 ოქროს ხინკალი | +1 Golden Khinkali (toast) | H | | |

## Settings (S13)
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.settings.assist | მცირე დახმარება | A little help (switch, on by default) | M | **Decision:** chosen label. Alternative: მეგობრული ხელი ("a friendly hand"). Must not sound like "easy mode" | |
| ui.settings.assist.desc | თამაში ზოგჯერ შეიძლება ოდნავ დაგეხმაროს. გამორთე, თუ გინდა, რომ ყველა დონე ზუსტად ისე ითამაშო, როგორც შეიქმნა. | The game may sometimes help you a little. Turn it off to play every level exactly as made. | M | Length on a phone; "როგორც შეიქმნა" natural? | |
| ui.settings.haptics | ვიბრაცია | Haptics | H | | |
| ui.settings.reduce_motion | ანიმაციის შემცირება | Reduce motion | M | Or მოძრაობის შემცირება? | |
| ui.settings.text_size.normal / .large / .xlarge | ჩვეულებრივი / დიდი / ძალიან დიდი | Normal / Large / Extra large | H | | |

## Other
| Key | Georgian | Meaning | Conf. | Please check | Owner |
|---|---|---|---|---|---|
| ui.resume.toast | გრძელდება დონე {n} | Level n continues | M | Natural for "picking up where you left off"? | |
| ui.error.save_retry | შენახვა ვერ მოხერხდა. ცოტა ხანში ისევ ვცდით. | Couldn't save. We'll retry shortly. | H | | |
| ui.booster.pick_target | შეეხე ფიგურას, რომელიც უნდა გაქრეს. | Tap the piece to remove | H | Developer's copy, kept | |
| ui.booster.none_left **(changed)** | ეს აღარ დაგრჩა. | None of these left | M | Was "ეს დამხმარე აღარ გაქვს"; დამხმარე dropped so boosters and the assist switch don't share a word | |

Unchanged and already checked by cultural-lead: `ui.khinkali.empty.title`, `ui.khinkali.empty.body`.
