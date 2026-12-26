---
tags: [design, items]
game: "Real or Fake"
date: 2026-12-25
status: all 47 models built, 30 in the game, 17 wait as weekly drops
---
# Real or Fake: Item List
Back to [[Game Plan]] · Look → [[Style Guide]] · Done and left → [[Change Log - Real or Fake]]

**47 items in 10 families,** each built from photos of a real collectible, with its own name and its own signs. Every model has studs, moves a little and has a fake version. 30 are for launch, the other 17 come as four weekly drops: teddies, cameras, watches, crowns.

| Family | Common | Rare | Epic | Legendary | Mythic | Total | When |
|---|---|---|---|---|---|---|---|
| Robots | 1 | 1 | 1 | 1 | 1 | 5 | launch |
| Cards | 1 | 1 | 1 | 1 | 1 | 5 | launch |
| Sneakers | 1 | 1 | 1 | 1 | 1 | 5 | launch |
| Cars | - | - | 2 | 4 | 1 | 7 | launch |
| Ducks | 2 | 1 | 1 | - | - | 4 | launch |
| Handheld games | 2 | 1 | 1 | - | - | 4 | launch |
| Teddies | 1 | 1 | 1 | 1 | - | 4 | drop 1 |
| Cameras | 1 | 1 | 1 | 1 | - | 4 | drop 2 |
| Watches | - | 1 | 2 | 1 | 1 | 5 | drop 3 |
| Crowns | - | 1 | 1 | 1 | 1 | 4 | drop 4 |
| **All** | **9** | **9** | **12** | **11** | **6** | **47** | |

**How a drop works (built 2026-12-25):**
1. Write its date into `Config.DROPS` in `Studio/Game/Shared/Config.luau`, for example `date = "2027-01-15"`. The dates have to go up from line to line.
2. **Publish the game some days before this date.** The date is part of the published code. A server that started earlier does not know it.
3. The rest comes by itself. At midnight UTC of that day the family comes into the game, on every server at once. Customers bring it, the stalls sell it, the Guidebook has its new pages. Everybody gets a message, and for one week the newspaper starts with NEW: TEDDIES!

## 1. All items
| # | Item | Family | Level | Normal price | Where it comes from |
|---|---|---|---|---|---|
| 1 | **Boltbot** | Robots | Common | 100 | customers, stalls |
| 2 | **Winklo** | Cards | Common | 100 | customers, stalls |
| 3 | **Sky Hoopster 1** | Sneakers | Common | 100 | customers, stalls |
| 4 | **Aibark** | Robots | Rare | 400 | customers, daily special place, auction |
| 5 | **Splashtle** | Cards | Rare | 400 | customers, daily special place, auction |
| 6 | **Yeti 350** | Sneakers | Rare | 400 | customers, daily special place, auction |
| 7 | **Grimjaw** | Robots | Epic | 1,500 | customers, daily special place, auction |
| 8 | **Blazard** | Cards | Epic | 1,500 | customers, daily special place, auction |
| 9 | **Timberlog** | Sneakers | Epic | 1,500 | customers, daily special place, auction |
| 10 | **Golden Boltbot** | Robots | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 11 | **Midnight Lotus** | Cards | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 12 | **Dasher Wings** | Sneakers | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 13 | **Machino Man** | Robots | **Mythic** | 20,000 | **only** the special item at the auction |
| 14 | **Winklo Painter** | Cards | **Mythic** | 20,000 | **only** the special item at the auction |
| 15 | **Nite Mag** | Sneakers | **Mythic** | 20,000 | **only** the special item at the auction |
| 16 | **Mustank** | Cars | Epic | 1,500 | customers, daily special place, auction |
| 17 | **Manxter** | Cars | Epic | 1,500 | customers, daily special place, auction |
| 18 | **Velocari 250** | Cars | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 19 | **Bugnotti Noir** | Cars | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 20 | **Seagull 300** | Cars | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 21 | **Rolls-Choice Zero** | Cars | **Mythic** | 20,000 | **only** the special item at the auction |
| 22 | **Ruba Duck** | Ducks | Common | 100 | customers, stalls |
| 23 | **Captain Duckworth** | Ducks | Common | 100 | customers, stalls |
| 24 | **Floaty '92** | Ducks | Rare | 400 | customers, daily special place, auction |
| 25 | **Disco Ducky** | Ducks | Epic | 1,500 | customers, daily special place, auction |
| 26 | **Theodore 1902** | Teddies | Common | 100 | customers, stalls |
| 27 | **Farnel Flyer** | Teddies | Rare | 400 | customers, daily special place, auction |
| 28 | **Build-It Bear** | Teddies | Epic | 1,500 | customers, daily special place, auction |
| 29 | **Beany Princess** | Teddies | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 30 | **Snappo** | Cameras | Common | 100 | customers, stalls |
| 31 | **Nikonaut** | Cameras | Rare | 400 | customers, daily special place, auction |
| 32 | **Rolliflip** | Cameras | Epic | 1,500 | customers, daily special place, auction |
| 33 | **Hasselblast** | Cameras | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 34 | **Bleepo** | Handheld games | Common | 100 | customers, stalls |
| 35 | **Tamagotcha** | Handheld games | Common | 100 | customers, stalls |
| 36 | **Bleepo Grape** | Handheld games | Rare | 400 | customers, daily special place, auction |
| 37 | **Game & Clock** | Handheld games | Epic | 1,500 | customers, daily special place, auction |
| 38 | **Walthum** | Watches | Rare | 400 | customers, daily special place, auction |
| 39 | **Rollo Submarino** | Watches | Epic | 1,500 | customers, daily special place, auction |
| 40 | **Royal Acorn** | Watches | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 41 | **Patrick Grandmaster** | Watches | **Mythic** | 20,000 | **only** the special item at the auction |
| 42 | **Tin Crown of Lombardo** | Crowns | Rare | 400 | customers, daily special place, auction |
| 43 | **Empress Eugenia** | Crowns | Epic | 1,500 | customers, daily special place, auction |
| 44 | **Nine Dragon Crown** | Crowns | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 45 | **Henry's Lost Crown** | Crowns | **Mythic** | 20,000 | **only** the special item at the auction |
| 46 | **Bugnotti Charon** | Cars | Legendary | 6,000 | Corner Shop customers, daily special place, auction |
| 47 | **Grand Sekai** | Watches | Epic | 1,500 | customers, daily special place, auction |

"Auction" means the special item. When players send in fewer than 4 items, the game adds Common and Rare ones. Players can also put up a Mythic that they have won. When a Mythic comes up (15%), each one has the same chance. One certain Mythic then shows up in a server about every 2 hours and 40 minutes at launch (4 Mythics), and every 4 hours when all 6 are out.

## 2. Real or fake?
In every box: **real** / fake. You can check the first four columns with your eyes, and all of them are built into the models. The last three need the Scale, the UV Lamp and the Serial Book. You buy them at the TOOLS stall.

### Robots (wind-up toys)
![[Items Robots.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Robots.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Boltbot** | teal wind-up robot with a red pan as a hat, wrench hands and a key in its side | **6 big rivets in the top row** / 5 | **left eye red** / orange | **BOLTBOT** / BOLTB0T | **straight fold on the chest** / crooked | **120 g** / 80 g | **star, left foot** / none or right foot | **B** / 8 |
| **Aibark** | silver robot puppy with a glass face and blue eyes, wags its tail | **3 toes on each paw** / one front paw has 2 | **gold plate around the chest button** / gray | **AIBARK** / AIBRAK | **3 straight grooves in each ear** / the middle one is crooked | **180 g** / 130 g | **bone, belly** / none or on the back | **A** / 4 |
| **Grimjaw** | gray robot dinosaur, snaps its big jaw | **5 plates on the back** / 4 | **gold toes** / gray | **GRIMJAW** / GRIMJAV | **two even red bars on the leg labels** / smeared | **350 g** / 260 g | **claw, tail** / none or on a leg | **GJ** / CJ |
| **Golden Boltbot** | the robot from the fountain in deep gold, with a small crown and gears in its chest | **8 rivets in the top row** / 6 | **left eye red** / orange | **BOLTBOT GOLD** / BOLTBOT G0LD | **clean gold** / worn patches, teal shines through | **900 g** / 120 g | **crown, left foot** / star | **G** / 6 |
| **Machino Man** | big red tin robot in a coat, gears turn behind its chest window | **7 gears** / 6 | **both ear lamps amber** / one white | **MACHINO MAN** / MACHINO MEN | **all gears turn each other** / one is only painted on | **95 g** / 120 g | **ring, inside the chest** / ring on the outside | **00** / OO |

### Cards (in a clear case)
![[Items Cards.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Cards.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Winklo** | yellow card, a pink one-eyed monster waves and winks | **3 gold stars in the upper row** / 2 | **red 40** / black | **WINKLO** / WINKL0 | **sharp picture** / blue and pink shadow beside the monster | **30 g** / 22 g | **eye, top left** / none or top right | **W** / VV |
| **Splashtle** | blue shiny card, a water snail with a fountain on its striped shell | **5 drops** / 4 | **yellow border** / white | **SPLASHTLE** / SPLASHTEL | **border even on both sides** / wider on the right | **32 g** / 24 g | **drop, bottom left** / none or bottom right | **SP** / SB |
| **Blazard** | red shiny card, a hopping lizard whose collar burns like a camp fire | **4 flame signs** / 3 | **gold bar under the picture** / silver | **BLAZARD** / BLAZZARD | **shiny streaks run left to right** / top to bottom | **36 g** / 27 g | **flame, back** / none or on the front | **BZ** / B2 |
| **Midnight Lotus** | card in a stone frame, a night-blue flower in front of the full moon | **7 petals** / 6 | **black border** / white | **MIDNIGHT LOTUS** / MIDNIGHT LOTIS | **very round corners** / nearly square | **40 g** / 30 g | **full moon, back** / half moon | **M** / N |
| **Winklo Painter** | silver card, Winklo with a beret paints with a big brush | **4 screws** / 3 | **gold title plate** / flat lemon yellow | **signed "Wim"** / "Vim" | **brush touches the top edge of the picture** / a gap above it | **44 g** / 30 g | **handprint, back** / eye | **001** / OO1 |

### Sneakers (single shoe)
![[Items Sneakers.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Sneakers.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Sky Hoopster 1** | red, white and black basketball high-top with a bolt on the side | **4 black lace bars** / 3 | **black collar** / blue | **SKY HOOPSTER** / SKY HOOPSTERR | **two straight stitch rows at the ankle** / jump out of line | **400 g** / 320 g | **bolt, tongue** / none or on the heel | **SH** / 5H |
| **Yeti 350** | ice-blue knitted runner on a fat ribbed sole, with a snowflake | **6 arms on the snowflake** / 5 | **milky white sole** / yellowed | **YETI 350** / YETI 530 | **2 seams down the toe** / 1 | **380 g** / 300 g | **snowflake, sole** / none or on the tongue | **Y** / V |
| **Timberlog** | fat wheat-colored work boot with rope laces and a thick sole | **7 lace rings per side** / 6 | **red-brown sole** / black | **TIMBERLOG** / TIMBERLOGG | **six-sided lace rings** / round | **520 g** / 430 g | **bee, heel** / none or on the toe | **TL** / TI |
| **Dasher Wings** | gold high-top, both wings on the heel beat slowly | **5 long feathers per wing** / 4 | **gold wings** / silver | **DASHER WINGS** / DASHER WINGZ | **whole dark line around every feather** / line with gaps | **450 g** / 360 g | **star map, sole** / one star | **DW** / OW |
| **Nite Mag** | very high gray boot from the future, laces itself, windows in the sole glow | **3 colored lights in the heel** / 2 | **aqua glow** / violet | **1 OF 100** / 1 0F 100 | **speckled sole** / plain gray | **700 g** / 410 g | **bolt, inside the sole** / bolt on the tongue | **X** / K |

### Cars (big collector's models, as long as the counter mat)
![[Items Cars.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Cars.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Mustank** | red muscle car with two white stripes, rocks as if the engine is running | **3 red bars in each tail light** / 2 | **white stripes** / cream | **MUSTANK** / MUSTANC | **stripes run on over the roof** / stop at the glass | **2.4 kg** / 1.7 kg | **horseshoe, hood** / none or on the roof | **MK** / NK |
| **Manxter** | orange beach buggy with fat tires and an open engine | **5 spokes in each wheel** / 6 | **tail lights orange and red** / all red | **MANXTER** / MANXTOR | **deep tire tread** / flat, only printed | **2.1 kg** / 1.5 kg | **sun, under the floor** / none or on the seat | **MX** / NX |
| **Velocari 250** | red racing classic with a long nose, wire wheels and the number 62 | **3 half-moon openings in the nose** / 2 | **silver wire wheels** / gold | **VELOCARI 250** / VELOCARI 205 | **doors close without a gap** / wide gap | **3.2 kg** / 2.2 kg | **comet, trunk** / none or on the hood | **V** / U |
| **Bugnotti Noir** | black hypercar with a silver line down the middle | **6 exhaust pipes** / 5 | **blue brakes** / red | **BUGNOTTI** / BUGNOTI | **red light band in one piece** / dark gap in the middle | **2.8 kg** / 2.0 kg | **owl, roof** / none or on a door | **BN** / BM |
| **Seagull 300** | silver classic, both doors open upward like wings | **2 chrome bars on each side vent** / 3 | **red leather** / orange | **SEAGULL 300** / SEAGUL 300 | **doors in one piece** / yellow line of glue across them | **4.5 kg** / 2.1 kg | **two wings, hood** / one wing | **SG** / SC |
| **Bugnotti Charon** | hypercar in two blues, a big silver C on each side, the back wing rises | **4 lamps in each headlight** / 3 | **silver C** / gold | **BUGNOTTI** / BUGNOTI | **the two blues meet at the silver line** / dark blue runs over onto the door | **2.9 kg** / 2.1 kg | **oar, under the wing** / none or on the hood | **CH** / GH |
| **Rolls-Choice Zero** | open car in mother of pearl, built once, its wooden deck opens like two wings | **12 bars in the grille** / 10 | **violet seats** / blue | **ROLLS-CHOICE 0/1** / ROLLS-CHOICE 1/1 | **paint shimmers like pearl** / plain white | **3.9 kg** / 2.6 kg | **ghost, driver seat** / ghost on the hood | **RC** / PC |

### Ducks (bath toys)
![[Items Ducks.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Ducks.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Ruba Duck** | round yellow bath duck, squeaks now and then | **3 round feathers at the end of each wing** / 2 | **orange beak** / red | **RUBA DUCK** / RUBBA DUCK | **eyes at the same height** / one is lower | **60 g** / 40 g | **wave, bottom** / none or on the wing | **RD** / RO |
| **Captain Duckworth** | duck in a white captain's jacket, lifts its cap to say hello | **2 gold stripes on each sleeve** / 3 | **blue scarf** / green | **DUCKWORTH** / DUCKWROTH | **anchor stands straight** / tilted | **75 g** / 50 g | **anchor, bottom** / none or on the hat | **CD** / CO |
| **Floaty '92** | plastic duck bleached by sun and sea, seaweed around its neck | **5 seaweed leaves** / 4 | **pale yellow** / pure white | **FLOATY 92** / FLOATY 29 | **rough from the salt** / smooth and shiny | **90 g** / 65 g | **wave map, bottom** / none or on the back | **92** / 29 |
| **Disco Ducky** | duck made of mirror tiles with heart-shaped glasses, turns on a small stage | **8 big mirrors around the neck** / 7 | **pink glasses** / red | **DISCO DUCKY** / DISKO DUCKY | **tiles in even rows** / two rows jump up and down | **240 g** / 150 g | **music note, bottom** / none or on the beak | **DD** / OD |

### Teddies
![[Items Teddies.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Teddies.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Theodore 1902** | slim old teddy with very long arms, a worn snout and a red silk bow | **4 claws on each hand** / 3 | **red bow** / pink | **THEODORE** / THEODOR | **mouth sewn like an upside-down V** / one straight line | **300 g** / 220 g | **paw, left foot** / none or right foot | **T** / I |
| **Farnel Flyer** | pilot bear with leather helmet, goggles and a white scarf | **4 patches on the jacket** / 3 | **amber goggles** / blue | **FARNEL** / FARMEL | **zipper in the middle** / to one side | **340 g** / 250 g | **propeller, back** / none or on the belly | **FF** / EF |
| **Build-It Bear** | bear sewn from colored patches, gives a small hug | **9 squares on the belly** / 8 | **green ears** / blue | **BUILD-IT** / BIULD-IT | **cross stitches** / straight ones | **380 g** / 280 g | **needle, left ear** / none or right ear | **BB** / 8B |
| **Beany Princess** | purple bean bag bear with a white rose and a gold name tag | **4 leaves under the rose** / 3 | **purple fur** / blue | **BEANY PRINCESS** / BEANY PRINCES | **shiny double gold edge on the tag** / flat yellow one | **600 g** / 300 g | **rose, back** / paw | **BP** / 8P |

### Cameras
![[Items Cameras.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Cameras.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Snappo** | flat family camera, a flash tower rises out of its top | **5 light rings in the lens** / 4 | **red badge** / orange | **SNAPPO** / SNAPO | **even squares in the left window** / crooked | **250 g** / 180 g | **eye, bottom** / none or on the lens | **S** / 5 |
| **Nikonaut** | black diving camera with orange rubber and a huge round lens | **4 screws on the flash shoe** / 3 | **orange panels** / deep red | **NIKONAUT** / NIKONUAT | **straight grooves in the panels** / wavy | **310 g** / 230 g | **fish, bottom** / none or on the strap | **NK** / MK |
| **Rolliflip** | tall black camera with two lenses, one above the other | **8 ridges at the name plate** / 7 | **both lenses blue** / one is green | **ROLLIFLIP** / ROLLYFLIP | **leather grain** / smooth | **480 g** / 350 g | **two eyes, back** / one eye | **RF** / PF |
| **Hasselblast** | silver camera that "flew to the moon", its lens ring turns | **4 arrows on the sticker** / 3 | **orange sticker** / yellow | **HASSELBLAST** / HASELBLAST | **5 small crosses on the glass** / missing | **700 g** / 420 g | **rocket, inside the lid** / rocket on the bottom | **HB** / H8 |

### Handheld games
![[Items Handheld games.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Handheld games.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Bleepo** | gray brick with a green screen, a small ghost walks across it | **2 round buttons** / 3 | **berry-red buttons** / orange | **BLEEPO** / BLEEP0 | **6 even slots at the speaker** / uneven | **150 g** / 110 g | **ghost, back** / none or on the front | **BL** / 8L |
| **Tamagotcha** | red egg on a chain, a small creature lives behind the star frame | **3 buttons** / 2 | **white buttons** / yellow | **TAMAGOTCHA** / TAMAGOCHA | **star frame is even** / wider on the right | **50 g** / 35 g | **small ghost, back** / none or on the ring | **TG** / TC |
| **Bleepo Grape** | see-through purple Bleepo, you see chips, speaker and batteries | **4 chips on the board** / 3 | **green board** / blue | **BLEEPO GRAPE** / BLEEPO GARPE | **raised copper lines** / flat and pale | **140 g** / 105 g | **ghost, on a chip** / none or on the case | **BG** / BC |
| **Game & Clock** | orange case with two screens, opens like a powder box | **2 hinges** / 1 | **orange case** / yellow | **GAME & CLOCK** / GAME & CLOK | **screens exactly above each other** / upper one shifted | **280 g** / 200 g | **two ghosts, inside** / one ghost | **GC** / CG |

### Watches
![[Items Watches.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Watches.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Walthum** | old silver pocket watch with an open lid and blue hands | **11 Roman numerals** / 10, the IX is missing | **blue hands** / black | **WALTHUM** / WALTHUN | **round badge on the lid** / narrow oval | **110 g** / 75 g | **gear, lid** / none or on the back | **WA** / VA |
| **Rollo Submarino** | steel diving watch, its black ring clicks around | **6 marks on the ring** / 5, the 40 is missing | **black ring** / blue | **SUBMARINO** / SUBMARINA | **glowing dot at 4 o'clock sits straight** / crooked | **190 g** / 130 g | **shell, back** / none or on the strap | **RS** / PS |
| **Grand Sekai** | steel watch with a deep blue dial full of waves, its hand glides without ticking | **11 hour bars** / 10 | **dark blue dial** / blue-green | **Grand Sekai** / Grand Sekia | **waves run sideways** / up and down | **112 g** / 80 g | **wave, back** / none or on the strap | **SK** / ZK |
| **Royal Acorn** | eight-sided steel watch without a dial, you see the wheels turn | **8 screws on the ring** / 7 | **ruby-red stones** / blue | **ROYAL ACORN** / ROYAL ACRON | **all wheels touch** / the big one hangs free and stands still | **160 g** / 115 g | **acorn, back** / leaf | **RA** / PA |
| **Patrick Grandmaster** | very thick rose-gold watch with two faces, its case turns between the straps | **4 buttons at the side** / 3 | **brown strap** / black | **PATRICK** / PATRIK | **laurel leaves follow the ring** / some point the wrong way | **230 g** / 160 g | **arrow to the left, second face** / arrow to the right | **99** / 66 |

### Crowns
![[Items Crowns.jpg]]

Left the real one, right the fake with its four mistakes (a few are on a side you do not see here):
![[Real or fake Crowns.jpg]]

| Item | Looks like | Count | Color | Label | Print, seams | Weight | UV mark | Serial starts with |
|---|---|---|---|---|---|---|---|---|
| **Tin Crown of Lombardo** | broad gold ring with green fields, flowers and stones | **4 flowers around the front stone** / 3 | **dark red stones** / pink | **LOMBARDO** / LOMBARDI | **every flower a little different** / all the same | **200 g** / 140 g | **nail, inside** / none or outside | **TC** / IC |
| **Empress Eugenia** | gold crown carried by eight birds, with rows of diamond leaves | **8 birds** / 6 | **green stones** / blue | **EUGENIA** / EUGENA | **feathers in rows** / smooth wings, all birds look the same way | **420 g** / 300 g | **eagle, inside** / none or outside | **EE** / EF |
| **Nine Dragon Crown** | blue and green crown full of gold dragons, birds and hanging pearls | **9 dragons** / 8 | **green cap** / blue | **9** / 6 | **clouds with gold edges** / flat, only painted | **980 g** / 610 g | **dragon eye, inside** / scale | **ND** / MD |
| **Henry's Lost Crown** | gold crown with pearls and a purple cap, one lily is broken off | **5 crosses** / 4 | **light blue stones** / dark blue | **no stamp at all** / GOLD on the front | **the break is rough** / cut off clean | **1,300 g** / 700 g | **map, inside** / plain cross | **no number, only a line** / a number |

## 3. What moves
Slow and small, always fitting the real thing. In a shop only the biggest movements are left, because the light copy stands there.
![[All items in motion.mp4]]

| Item | Movement |
|---|---|
| Boltbot | turns its head, swings its arms, the key in its side turns |
| Aibark | wags its tail, blinks, tilts its head, moves its ears |
| Grimjaw | snaps its jaw, swings tail and arms, the eyes light up |
| Golden Boltbot | two gears run in its chest, small sparks jump, the antenna sways |
| Machino Man | gears run behind the window, the shoulder wheels turn, the lamps glow |
| Winklo | waves and winks, the stars wiggle, light slides over the case |
| Splashtle | rocks on the waves, its fountain rises and falls |
| Blazard | hops, its collar burns, tail and arms swing |
| Midnight Lotus | the flower opens and closes, the moon glows, mist drifts by |
| Winklo Painter | paints and winks, the sheets of paper sway |
| Sky Hoopster 1 | light runs over the leather, tongue and lace ends move |
| Yeti 350 | breathes, the heel loop wiggles, the ice shimmers |
| Timberlog | the laces sway, the metal rings flash one after the other |
| Dasher Wings | both wings beat slowly |
| Nite Mag | laces itself: laces and strap pull tight, the sole glows |
| Mustank | rocks as if the engine is running, smoke puffs from the exhaust |
| Manxter | the wheels roll, the body bounces, the engine shakes |
| Velocari 250 | the wire wheels roll, the body leans a little, the headlights breathe |
| Bugnotti Noir | a wave of light runs through the red band, the front wheels steer, the edge of the tail tips up |
| Seagull 300 | both doors swing a little, the steering wheel turns, light slides over the paint |
| Bugnotti Charon | the back wing rises, the front wheels steer, the lamps glow |
| Rolls-Choice Zero | the wooden deck opens like two wings, the wheels roll, the paint shimmers |
| Ruba Duck | bobs, looks around, opens its beak |
| Captain Duckworth | rocks, lifts its cap, the scarf flutters |
| Floaty '92 | floats on waves, the seaweed swings, a drop falls |
| Disco Ducky | turns on its stage, nods to the beat, spots of light flash |
| Theodore 1902 | breathes, looks around, lifts one arm |
| Farnel Flyer | looks around, the scarf flutters, light flashes over the goggles |
| Build-It Bear | gives a small hug, tilts its head, its paper tag swings |
| Beany Princess | breathes, tilts its head, the gold tag swings |
| Snappo | the flash tower rises, the lever goes down, the flash fires |
| Nikonaut | the pointer and the knob turn, light wanders through the lens |
| Rolliflip | the lens board slides out, the focus knob and the crank turn, the lid nods a little |
| Hasselblast | the lens ring turns, the dial ticks, the strip of cloth swings |
| Bleepo | the ghost walks across the screen, the buttons press themselves |
| Tamagotcha | the creature hops and blinks, the chain swings |
| Bleepo Grape | the ghost walks and changes its color, the chips light up |
| Game & Clock | the ghost carries things in four pictures, the dots of the clock blink, the lid moves |
| Walthum | the second hand ticks, the lid and the bow swing |
| Rollo Submarino | the second hand glides, the black ring clicks around, the marks glow |
| Grand Sekai | the gold hand glides without ticking, light runs over the waves |
| Royal Acorn | all wheels turn, the balance swings, on the back the rotor swings |
| Patrick Grandmaster | the case turns between the straps, the moon moves, the stars glow |
| Tin Crown of Lombardo | turns slowly from side to side, the stones light up one by one |
| Empress Eugenia | the eight birds lift their wings, the diamonds sparkle, the ball turns |
| Nine Dragon Crown | the strings of stones swing, the front dragon nods, the flaps behind wave |
| Henry's Lost Crown | turns slowly from side to side, the rubies glow, a loose pearl dangles |

## 4. Rules for the list
- A fake mixes mistakes from the first four columns: Lazy 3-4, Decent 2, Good 1. Weight, UV mark and serial number can be wrong on top of that. A Perfect fake is only wrong in the last three columns.
- **Factory Error** (Common and Rare only): one mistake from the first four columns, but the UV mark is right. It is real. When you have proven it, it is worth 20 times as much.
- The Guidebook shows the **real** side of every item, also for Mythics.
- Nobody has to know a word: every label mistake can be compared with the Guidebook.
- **Cars are models, not real cars.** They lie on the mat like everything else, so the same checks and tools work. A big copy in front of the shop can come later as a trophy.
- A family counts as complete when you have found a real one of every item in it: sold (in your shop or at the auction) or won at the auction. Mythics are extra. Then people pay 5% more for this family in your shop.
- Two swapped letters or numbers must be easy to tell apart on a phone. The test on a real phone is still open. Look at 0 and O, 5 and S, W and VV there. If the font makes them look the same, change the mistake.
- **Based on, not copied.** The real item gives the shape, the colors and the reason why people want it. Names, signs, creatures and prints are our own. Never use real logos, real brand names or characters. Which real item each one comes from is in a note on the PC only ([[Item Sources]]). The photos stay on the PC too.
- Some names are close to the real ones, because you wanted that. **They are not checked by a lawyer.** The riskiest are Tamagotcha, Mustank, Timberlog, Rolls-Choice Zero, Hasselblast, Rolliflip, Nite Mag and Rollo Submarino. A new name is quick: it stands in two files, the builder file of its family (`Studio/Builder/Items...`) and `Studio/Game/Shared/Catalog.luau`. A test compares them. The word that is printed on the item stands in both files too. On Tamagotcha, Timberlog, Hasselblast and Rolliflip this word is a shape, so its shapes have to be uploaded again. Never change the short name in small letters (`tamagotcha`), saved games use it.

## 5. Where you see them on the map now
These are the examples that you see in the building mode. When you press Play, the game puts its own goods on the stalls and its own item into the tent. A shop keeps its examples until a player moves in. The Mythics always stay in their show windows.
- **Stalls:** only Common items for sale, as planned (the big sign on the ANTIQUES roof is a Rare one, the Walthum). In four stalls a real one stands beside its fake: Boltbot, Sky Hoopster 1, Theodore 1902 and Bleepo
- **Player shops:** every shop shows the family of its theme on shelves and roof, with a car or a watch on the stand
- **Auction:** the six Mythics stand in the show windows beside the stage. Two of them come with a weekly drop: Patrick Grandmaster (drop 3) and Henry's Lost Crown (drop 4). Until then their plates say COMING SOON
- **Fake of the Day:** Captain Duckworth with two mistakes. In the game a new item comes every day at midnight UTC

## 6. New families for later
The first goods on the map had more kinds than we have families: vase, globe, snow globe, rocket, radio, lamp, trophy, gem, book, cap, dino, boat, mask. They are good ideas for weekly drops after these 47.
