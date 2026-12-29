# Story Atlas for KOReader

A Kobo EPUB plugin for exploring people, places and changing relationships. Open **Tools → Story Atlas → Explore story so far**, select a name, then tap a linked name to move through the constellation. Tap the centre for the history and source passages. Squares mark places and circles mark people.

## 0.4.2 test build

Every time you open an atlas, Story Atlas checks visible summaries for supported English relationship phrases. For example, a named companion and informant gets a two-way connection. When only a name is available, its entry cites the visible summary. It does not load a future biography. These checks are local and leave the X-Ray cache untouched. They cannot recognise all wording.

A short profile that explicitly introduces its unique longer name can now combine with that entry. Open **Review names** on a profile to see possible matches. Enter only confirmed aliases. Similar spelling or singular and plural forms alone do not prove identity.

## 0.4.1 test build

The directory combines spelling variants in case, spacing and apostrophes. Dated aliases and explicit identity statements can merge entries. To correct other duplicates open the profile you want to keep, tap **Aliases**, enter the other visible names separated by commas and tap **Merge**. For a name containing a comma, enter that full name on its own. **Undo last** reverses the last manual merge in this book. A manual merge applies from your current reading position onwards. Search and dictionary lookup accept merged names.

If a person is missing, search for their exact name with all categories enabled. With no results, tap **Find in read pages**. This checks completed text in the chosen range and saves a person and a passage reference in book settings. It cannot infer a biography or relationships. This search can take time on long books. Use only for people. No AI call is made.

## Using X-Ray

Open the EPUB with X-Ray enabled, then choose **Tools → Story Atlas → Explore story so far**. No second AI scan is required for compatible X-Ray scans. The plugin reads X-Ray’s loaded data in memory. It never edits that cache. Keep existing .atlas.json files in place for passage history and previously saved links.

Only dated snapshots, aliases and links within the reading range are used. Chapter-only data waits until the chapter ends. Undated links and mutable whole-book biographies are skipped. Some older scans may show only a name or no entries. An inaccurate upstream snapshot can still give an inaccurate summary. Use **Build separate atlas using X-Ray AI** only if you want an additional paid scan.

Tap a directory entry for its overview, connections and story arc. Tap the overview for full text. Family shows immediate relatives by generation, two per generation per page. Tap a relative to centre their family. X-Ray page labels are estimated from chapter positions. The original passage jump is available for local atlas notes.

## Install

Download the repository ZIP from GitHub, extract it, and rename the folder containing main.lua to **storyatlas.koplugin**. Copy that folder to **.adds/koreader/plugins/** on your Kobo. Restart KOReader and open a reflowable EPUB.

## Build on the Kobo using X-Ray

1. Install and enable [ultimatejimmy’s X-Ray plugin](https://github.com/ultimatejimmy/xray.koplugin).
2. In Story Atlas choose **Link AI from phone or computer**. This opens X-Ray’s own provider menu. Choose **Set Key from Phone / PC** and follow its QR setup on your phone. If you already configured X-Ray, skip this step.
3. Choose **Build separate atlas using X-Ray AI**. The book text goes to the primary or fallback AI provider configured in X-Ray. API charges may apply. Each request can briefly hold up the reader.
4. Keep the book open while it builds. Closing it pauses after the current request. A checkpoint is saved beside the EPUB after each successful section. Reopen the menu to resume. Browsing the saved atlas works offline.

The integration calls the installed plugin’s provider menu and request helper. X-Ray handles its own setup service and credentials. These are upstream Lua interfaces and could change with X-Ray updates.

## Desktop alternative

Choose **Prepare book for atlas builder** and copy the resulting .atlas-source.json to your computer. Set OPENAI_API_KEY in your environment, then run:

    python3 tools/build_atlas.py "Book.epub.atlas-source.json" --send-to-openai

Copy Book.epub.atlas.json back beside the matching EPUB. One request per non-empty exported page. Rerun against the same export to resume. The source export contains book text and can be deleted after the build.

## Reading position

Facts unlock at the end of their source section. The default cut-off is the start of the current page. **Explore including this page** extends it to the end of that page. Going backwards hides later entries again. On-device sections cover up to three rendered pages, so a new fact can appear a few pages after its first mention. Source jumps take you to the start of that section. AI summaries can make mistakes even when an actual supporting phrase was found.

## Development

Run the reveal tests from the repository root with lua tests/atlas.lua, lua tests/scan.lua and lua tests/ui.lua. Test on a spare copy of a short EPUB before starting a long book. Physical Kobo testing and a live provider run are pending. Recent pages shows sections revealed during the last five completed pages. This chapter uses the current EPUB contents heading. Both filter by the end of each saved section, including when a section straddles the start of the range.

## Explore the map

Choose **Explore recent pages**, **Explore this chapter** or **Explore story so far**. Use **People**, **Places** or **Terms** to narrow the list. Selecting a name still shows all its connections inside the chosen reading range. The large ring marks your selection. Tap another marker to follow its connection, or tap the centre to open its card.

The map legend also filters connections. Tap **People** (circle), **Places** (square) or **Terms** (diamond) to toggle any combination. Counts refer to the selected entry’s connections in the current reading range. The centre stays in place while you filter. The overview fits up to 14 labelled connections. Tap **+** to magnify up to 2.25× and see relationship labels. Drag the enlarged map to move around. Tap **−** to step back or **Fit** to recentre the overview. Larger casts use **Previous** and **Next** in groups of 14. **Profile** opens the selected entry’s reading-range history. Newly built atlases can include named groups, objects and concepts as terms. Older atlases keep their existing entries.

Tap **Light mode** or **Dark mode** at the top right of the constellation to switch its appearance. The map starts in dark mode and remembers your choice across books. Switching keeps your current zoom, position and filters. Profiles and the directory share the map theme.

The directory has a top row of People, Places and Terms toggles. Tap the column control to switch between list, two and three columns. Colour mode uses amber, cyan and pink backgrounds and omits written type labels. Both layout preferences are remembered.

In Floating Dictionary’s small selection menu settings, enable Story Atlas under Other plugins (free one of the five slots if needed). In an EPUB, select a complete name and tap Story Atlas to open the map centred on that entry, showing connections revealed before the current page.

To assign a reader gesture, open an EPUB, open Gesture manager, choose Long-press on corner, pick a corner and select Story Atlas in the reader actions. Enable corner holds if ignored. The action opens Story so far, or the selected entry’s map when text is selected.

For an existing atlas, turn past the passage you want included, then choose **Tools → Story Atlas → Review relationships so far**. X-Ray checks older indexed sections up to the start of that page. Each checked section is saved before continuing, and previously reviewed sections are skipped. Provider charges may apply.
