# UsernameGenerator

A small, private username generator for iPhone, iPad, Mac and Apple Vision Pro.

Pick how many words, a separator, the capitalization, and whether to add digits. You get five options at once, like `QuietOtter4821` or `brave-falcon-07`. Tap one to copy it. On iPhone you feel a tap when it's copied.

- **Themes:** animals, nature, space, food, ocean, weather, music, colors, fantasy, sports, spooky, tech, mythology or gems vocabularies. Pick several to mix them.
- **Made-up words:** switch *Vocabulary* to *Made-up* for pronounceable words that aren't in any dictionary, like `Vorak` or `Telum`. They are built on your device from syllables, and checked against the word filter.
- **Spelling:** *Leetspeak* turns `Otter` into `0tt3r`, and *No vowels* turns it into `Ottr`. You can pick several.
- **Your own word:** type a word and it goes at the start or end of every username, like `cole-BraveBadger`.
- **Initials:** add up to three letters next to the words, like `cb.QuietOtter`. Unlike your own word, they don't take a word slot.
- **Keep a word:** press and hold a username (right-click on Mac) and choose *Keep “otter”* to hold that word while the rest are rerolled.
- **Hide a word:** in the same menu, choose *Never Use “otter”* and it won't come up again anywhere: the app, widget, Safari extension, Control Center and Shortcuts. See them all, and bring them back, under *Word filter → Words you hid*.
- **Gamer style:** wraps the username like `xX_QuietOtter_Xx`.
- **Numbers first:** put the digits at the start, like `4821QuietOtter`.
- **Avoid lookalikes:** leaves out characters that are easy to mix up, `0` and `O`, and `1`, `l` and `I`. Your own word and initials are kept, but stay lowercase if a capital would add one of these. A theme with too few clear words gets extra words from the full list.
- **Easy to say:** each username is marked *Easy to say*, *Sayable* or *Hard to say*, a rough guess from its letters for reading it out loud.
- **Read aloud:** press and hold a username (right-click on Mac) and choose *Read Aloud* to hear it, with the digits read one at a time.
- **Patterns:** *Adjective + noun* gives names like `BraveBadger`, and *Alliterate* makes every word start with the same letter.
- **Surprise Me:** picks a random style for you, like a theme, separator and capitalization. Your word, initials, *Avoid lookalikes*, site rules and word filter stay as they are.
- **Reset:** *Reset Options* puts everything back to the defaults. Words you hid stay hidden.
- **Strength meter:** shows how many usernames your current settings can produce.
- **Control Center:** add the *New Username* control to copy a fresh username in one tap.
- **Widgets:** a new username every hour on the Home Screen, desktop or Lock Screen. Tap *Another* on the Home Screen, or the widget itself on the Lock Screen, for a new one without opening the app.
- **Menu bar (Mac):** five usernames from the menu bar. Click one to copy it. Turn it off under *Menu bar*.
- **Site rules:** cap the length (6–30) or allow letters and numbers only. If a limit is tight, digits and then words are dropped so every result fits.
- **Shortcuts, Siri and Spotlight:** a *Generate Username* action with all the same options.
- **Keyboard (iPhone and iPad):** add *Username Keyboard* in Settings → General → Keyboard → Keyboards, then tap a username to type it into any app. It has its own quick options (1–3 words, digits, a length limit). It never asks for *Allow Full Access*, so it can't use the network. It has no letter keys and never reads the text around the cursor.
- **Safari extension:** click the toolbar button for five usernames. Click one to copy it and fill the text field you're in. On Mac you can also right-click a field and choose *Generate Username*. Turn it on in Safari's Extensions settings.

## Privacy

- Everything runs on your device. No accounts, analytics, ads or network access.
- Generated usernames are never saved. Only your option choices are remembered, including the word you type under *Your word*, your initials and the words you hide. A word you keep from a result is forgotten when you close the app.
- Where an app store age law applies (California, Texas, Utah, Louisiana, Alabama), the app asks the system for your age range at launch, at most once a year. The answer is ignored: nothing is blocked, and only the date it last asked is saved.
- The keyboard does not request Full Access. Apple then keeps it offline and sandboxed, and it can't read your options from the app, so it remembers its own few settings.
- The Safari extension has no access to websites until you click it (`activeTab`). It only writes into the focused text field, and never reads page content.
- Randomness comes from `SystemRandomNumberGenerator`, the system's cryptographically secure source.

## Support

Help, bug reports and answers to common questions are on the [support page](https://colebraswell.com/projects/username-generator/support/).

## Building

1. Open `UsernameGenerator.xcodeproj` in Xcode 27 or newer.
2. Select the **UsernameGenerator** target → **Signing & Capabilities** → choose your own Team.
3. Pick a device or simulator (or *My Mac*) and press Run.

Run the tests with ⌘U.

## Word filter

The EFF list was made for passwords, which nobody else sees, so it includes words you wouldn't want in a public username (crude, violent, medical, religious and so on). [`UsernameGenerator/blocked_words.txt`](UsernameGenerator/blocked_words.txt) lists the ones the generator skips. To block another word, add it on its own line and rebuild. The tests catch typos.

## Credits

Words come from the [EFF Large Wordlist](https://www.eff.org/dice) by Joseph Bonneau for the Electronic Frontier Foundation, used under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The EFF doesn't endorse this app.

Changed from the original: the dice numbers were removed, and so were the hyphens in words like `t-shirt`. [`blocked_words.txt`](UsernameGenerator/blocked_words.txt) lists the words the generator leaves out by default. [`adjectives.txt`](UsernameGenerator/adjectives.txt), [`nouns.txt`](UsernameGenerator/nouns.txt) and the files in [`themes/`](UsernameGenerator/themes) are hand-picked subsets of the list. The app can also respell words (leetspeak, no vowels).

The word list files (`eff_large_wordlist.txt`, `adjectives.txt`, `nouns.txt`, `blocked_words.txt` and `themes/*.txt`) are under CC BY 4.0, not the license below.

## License

[MIT](LICENSE), except the word lists described under Credits, which stay under CC BY 4.0.
