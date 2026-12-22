## What's new in 1.11.1

**Linen & Leaf is the default colours.** SpecForge opens in its light colours (cream top bar, leaf-green buttons)
whatever the computer's own setting. **Help** (?) → **Colours** still offers **Dark**, and **Match this computer**,
which follows the computer's light or dark setting; the choice is remembered in each browser.

Everything in 1.11.0 is included: error codes named Application code + Repository + Error code, with a code for each
basic rule of a field and the error code mapping; text in English, Thai, Bahasa Indonesia, Malay, Chinese (Simplified)
and Vietnamese; Duplicate candidates as a tree; and the semantic analysis running only when asked.

**Upgrading**: stop the old SpecForge (`bin/specforge stop`), then copy its `data/` folder into the new bundle (and
any settings you changed into its `conf/specforge.yml`). From 1.10.x, the database is updated (two new migrations in 1.11.0, columns only)
when the new version starts: keep a copy of `data/` until you have checked it. From 1.11.0, nothing in the database changes.
