# Full Game Scenario: "Tastes & Colors of Georgia" (Georgian Cultural Match-3)

**Platform:** Mobile (Android / iOS — Vertical Portrait screen)  
**Engine:** Godot 4  
**Visual Strategy:** Initially built using simple test shapes (placeholders) to polish the core gameplay mechanics, followed by replacing them with custom illustrations of Georgian dishes and traditional attire.

---

## 1. Storyline & Main Objective
The player takes on the role of a traveler and culinary explorer tasked with journeying across all 12 historical regions of Georgia. The goal is to collect ancient local recipes and elements of traditional national clothing in each region in order to host a grand **"Festival of Georgia"** in the capital, Tbilisi—featuring a massive traditional feast (Supra) and a cultural costume parade.

* **Map Progression Logic:** The map of Georgia is initially covered in mist (Fog of War). The player follows a route through regions and cities. Clearing each city disperses the mist and reveals that city's main landmark on the map (such as Svetitskhoveli Cathedral, Bagrati Cathedral, Narikala Fortress, or the Ushguli towers).
* **Progress Persistence:** Each city consists of **10 rounds of increasing difficulty**. If a player loses on Round 7, their progress is saved—they do not reset back to Round 1 of that city, but continue directly from Round 7.

---

## 2. Full Map: 12 Regions, Cities & Unique Elements
Each region features **6 core game tiles** (3 local dishes + 3 traditional attire/cultural items) and **1 unique regional obstacle**, giving the game a fresh feel in every new territory:

1. **Kakheti (Starting Region):**
   * *Cities:* Sagarejo → Gurjaani → Sighnaghi → Telavi.
   * *Dishes:* Churchkhela, Mtsvadi, Kakhetian Shoti bread.
   * *Attire/Attributes:* Kakhetian hat, Kantsi (drinking horn), Chokha belt.
   * *Unique Obstacle:* **Grapevine** (grows and covers adjacent tiles every turn if not cut back in time).

2. **Kartli:**
   * *Cities:* Kaspi → Gori → Khashuri → Mtskheta.
   * *Dishes:* Khabizgina, Chakapuli, Gori apple.
   * *Attire/Attributes:* Kartlian dress, Chikhtikopi headdress, Dagger.
   * *Unique Obstacle:* **Clay Qvevri** (requires 2 adjacent matches/explosions to break).

3. **Mtskheta-Mtianeti:**
   * *Cities:* Dusheti → Tianeti → Stepantsminda.
   * *Dishes:* Khinkali, Mkhlovana, Kalti cheese.
   * *Attire/Attributes:* Khevsureti Talavari outfit, Shield, Papakha hat.
   * *Unique Obstacle:* **River Cobblestone** (cannot be broken; must be dropped all the way to the bottom of the board).

4. **Samtskhe-Javakheti:**
   * *Cities:* Borjomi → Akhaltsikhe → Akhalkalaki → Vardzia.
   * *Dishes:* Tatarberagi, Apokhti, Kada.
   * *Attire/Attributes:* Meskhetian hat, Lechaki veil, Clay jug.
   * *Unique Obstacle:* **Rock Slab** (locks a tile in place and opens only when a match is made next to it).

5. **Imereti:**
   * *Cities:* Zestaponi → Tskaltubo → Samtredia → Kutaisi.
   * *Dishes:* Imeretian Khachapuri, Mchadi, Kupati.
   * *Attire/Attributes:* Imeretian Papanaki cap, Cloak, Wine goblet.
   * *Unique Obstacle:* **Cheese Layer** (covers a tile; the cheese must be melted first).

6. **Racha-Lechkhumi:**
   * *Cities:* Tsageri → Ambrolauri → Oni.
   * *Dishes:* Lobiani, Rachian ham (Lori), Shkmeruli.
   * *Attire/Attributes:* Rachian hat, Gudastviri bagpipe, Wooden barrel.
   * *Unique Obstacle:* **Ham Barrel** (a 3-layer durability barrier).

7. **Guria:**
   * *Cities:* Lanchkhuti → Chokhatauri → Ozurgeti.
   * *Dishes:* Gurian pie (Ghvezeli), Janjukha, Kvatsarakhi.
   * *Attire/Attributes:* Gurian Chakura outfit, Kabalakhi hood, Krimanchuli horn.
   * *Unique Obstacle:* **Tea Bush** (covers a 2x2 area and is cleared in stages).

8. **Samegrelo:**
   * *Cities:* Abasha → Senaki → Martvili → Zugdidi.
   * *Dishes:* Elarji, Gebzhalia, Megrelian Adjika.
   * *Attire/Attributes:* Megrelian Kabalakhi, Chokha, Chonguri instrument.
   * *Unique Obstacle:* **Chili Pepper Barrier** (scorches neighboring tiles until cleared).

9. **Adjara:**
   * *Cities:* Kobuleti → Khelvachauri → Khulo → Batumi.
   * *Dishes:* Adjarian Khachapuri, Baklava, Sinori.
   * *Attire/Attributes:* Adjarian Chakura, Papakha, Chiboni bagpipe.
   * *Unique Obstacle:* **Sea Wave** (shifts tile positions across the board every 3 moves).

10. **Abkhazia:**
    * *Cities:* Gali → Ochamchire → Gagra → Sokhumi.
    * *Dishes:* Abista, Mandarin, Adjika-roasted chicken.
    * *Attire/Attributes:* Abkhazian Chokha, Kabalakhi, Silver belt.
    * *Unique Obstacle:* **Mandarin Crate** (can only be opened using special boosters).

11. **Svaneti (High Difficulty):**
    * *Cities:* Lentekhi → Ushguli → Mestia.
    * *Dishes:* Kubdari, Tashmijabi, Svanetian salt.
    * *Attire/Attributes:* Svanetian hat, Chuniri instrument, Tower stone.
    * *Unique Obstacle:* **Ice and Snow** (3 layers of ice freezing the tiles).

12. **Tbilisi (Final Challenge):**
    * *Districts/Locations:* Mtatsminda → Avlabari → Old Tbilisi.
    * *Elements:* A combination of iconic dishes, national attire, and obstacles from all previous regions.

---

## 3. 10-Round City Progression Structure
In every city, the 10 rounds are structured by difficulty and gameplay mechanics as follows:

* **Rounds 1–3 (Warm-up):** The player must reach a target score within a limited number of moves (e.g., 3,500 points in 20 moves).
* **Rounds 4–6 (Ingredient Drop):** Special items (such as Shoti bread or a Chokha) appear at the top of the board and must be brought down to the bottom row by clearing tiles beneath them.
* **Rounds 7–9 (Obstacle Clearance):** Breaking all Clay Qvevris, cutting back grapevines, or melting all ice blocks on the board.
* **Round 10 (Boss Level — The City Host):** The decisive round to complete the city. A colorful local character appears on screen (such as a Kakhetian Tamada or a Svan hunter) with a specific "order"—for example, collecting 30 Churchkhelas, 20 Kantsi horns, and breaking 10 Qvevris within 25 moves.

---

## 4. Special Boosters (Power-Ups)
Matching 4 or 5 tiles creates Georgian-themed super-tiles on the board:

* **4-in-a-row → "Dagger":** Slices and clears an entire horizontal or vertical line.
* **4 in a 2x2 square → "Falcon (Mimino)":** Flies across the board and destroys the single most needed tile for the current objective.
* **5 in an L or T shape → "Qvevri Bomb":** Explodes in a 3x3 radius around itself.
* **5-in-a-row → "Feast Tamada":** The strongest power-up. Swapping it with any tile removes every tile of that type from the entire board.
* **Bottom Bar Helper Boosters (Do not cost a move):**
  * *Chokha Whip:* Destroys any 1 chosen tile.
  * *Mountain Wind:* Shuffles all tiles on the board when no good combinations are visible.

---

## 5. Lives System (Golden Khinkali) & Ads
* **Life Unit:** The player has a maximum of **3 Golden Khinkali**.
* **Consumption Rule:** A Khinkali is lost **only when failing a round**. Winning a round costs zero Khinkali.
* **Regeneration Timer:** 1 Khinkali regenerates every **20 minutes**, meaning all 3 Khinkali fully restore in exactly **1 hour** (the timer continues counting even when the game is closed).
* **Ad-Based Restoration (Rewarded Ads):**
  * When out of Khinkali, the player can watch a short video ad to instantly restore **+1 Khinkali**.
  * When running out of moves near victory, the player can watch an ad to receive **+5 extra moves** (usable once per round).

---

## 6. Step-by-Step Action Plan (Roadmap)
1. **Phase 1 — Core Gameplay (With Placeholders):** Building a mobile-friendly game board using simple test shapes, touch swipe controls, and score tracking.
2. **Phase 2 — Special Boosters & Obstacles:** Adding the Dagger, Falcon, Qvevri Bomb, Tamada, and the unique regional obstacles.
3. **Phase 3 — Khinkali System & Progress Saving:** Building the 3-Khinkali top bar, the 20-minute regeneration timer, and saving progress at the exact round reached.
4. **Phase 4 — 12-Region Map of Georgia:** Creating the full interactive map, city unlocking animations, and balancing the 10-round difficulty curves.
5. **Phase 5 — Art, Audio & Ads:** Replacing test shapes with illustrations of Georgian food and attire, adding authentic Georgian sound effects, and integrating rewarded video ads for restoring lives.