# Changelog

What changes in each release of Kronoer, for the people who use it. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html): 0.x releases are Kronoer Preview, and 1.0.0 will be the first stable release.

## [Unreleased]

## [0.2.0] - 2026-11-29

Save what you find in other apps into Kronoer, with a card for its link, and a Settings that is easier to find your way in.

### Added

- The Data page in Settings opens with Storage: how much Kronoer keeps on this phone, split into photos, writing, and what waits in the Trash.
- The writing reminder has its own sound, vibration, and High priority in Notifications. Sound lists the phone's notification sounds and plays the one you pick; Vibration offers Default, Short, Long, and Off. They always show what Android has, so a change in Android's settings shows in Kronoer too.
- Save to Kronoer from other apps: share text, a link, or photos to Kronoer, pick a Book in "Save to" (or make a new one), and the editor opens with a new Entry already holding them. A shared subject, such as an article's title, goes on the first line. Leaving the editor saves the Entry and takes you back to the app you shared from; going back from "Save to" saves nothing. Locked Books are never listed, and App lock is asked first when it is on.
- Link previews: the first link in an Entry gets a card with the page's title, the site's name, and a small picture, under the text and above the photos. Tap it to open the link in the browser; × in the editor removes it for good, and the link stays in the text. Your phone asks the site itself, once, when the link comes into the editor, with no server in between; reading an Entry never goes online. Without a connection the link stays plain, and the card is tried again the next time you edit the Entry. Search finds an Entry by its card's title and site, and the cards go along in Export and Import. Turn it off with Link previews in Settings > Security & privacy; the cards you have stay. For this, Kronoer now has the internet permission.

### Changed

- Settings is a short list of categories, each with its own page: Security & privacy, Theme, Language, Notifications, Data, and About. Each row says what is inside, or the choice in use. Check for a new version is now in About Kronoer.
- New icons in Settings: a key for Security & privacy, a globe for Language, a speaker for Notifications, a pie chart for Data, an alarm clock for the writing reminder, an inbox with an arrow for Export and Import, a bin with a clock for the Trash, and a circle of arrows for Check for a new version.
- In a row with a line under its title, the icon and the switch sit in the middle of the row, not beside the title.
- Menus are larger and easier to read: bigger text, taller rows, and a wider menu even when its items are short.
- Locked Books have their own icon, a book with a lock, on the Locked Books link, in the Trash, and in Import. The link's name now lines up with the names of the Books below it.
- About Kronoer is shorter: one line saying that Kronoer is open source, under AGPL-3.0.
- Welcome is new: a simpler picture, a closed book with tree rings on its cover and a ribbon, in place of the open book on a tree stump; the line "A private place to write things down and keep what you find" under the name; and "Let's begin" on the button. "No account, no password." is gone.
- With no Books yet, the Book list says you can write in your first Book or share links and photos into it from other apps.
- Centered titles and messages, as on empty pages, Welcome, and the lock screen, break into lines of about the same length instead of leaving one word on the last line.
- An Entry you empty while editing it goes to the Trash, with Undo, instead of being deleted for good. A new Entry left empty is still discarded.

### Fixed

- Leaving the editor when the Entry cannot be saved, as when the phone is full, no longer loses what you wrote: the editor stays open, says so, and lets you try again.
- When an Entry cannot be opened for editing, the editor closes and says so instead of staying blank.
- Deleting several Books at once moves all of them to the Trash, or none if something goes wrong.

### Removed

- The menu of the Entry editor, and with it Delete Entry there. Delete an Entry from its page or from a list.

## [0.1.0] - 2026-11-25

First Preview: Kronoer as a trial app, before it comes to the Play Store.

### Added

- Books with a name, a description, and a cover, and Entries of text with up to 20 photos, whose location is removed.
- An Entry date, set by hand or taken from a photo; text styles that show as you type; and saving as you type.
- The Timeline, with every Entry from every Book day by day, search across all Books or in one, and stars.
- The Trash, where deleted Books and Entries wait for a while before they are gone.
- A daily writing reminder, Indonesian and English, and light and dark themes.
- App lock with the phone's own lock, and Locked Books hidden from the rest of the app.
- Export of everything into an Archive, and Import of an Archive.
- Once a day, Kronoer Preview asks GitHub whether a newer Preview is out, and offers to download it. It can be turned off in Settings.

[Unreleased]: https://github.com/kronoer/kronoer/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/kronoer/kronoer/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/kronoer/kronoer/releases/tag/v0.1.0
