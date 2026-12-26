Languages of Pinmira
=====================

Each file here is one language: de.json, es.json ... Turkish and English are built in.

To add or improve a language:
1. Copy de.json to the code of your language (for example fr.json) and change "name" to its own name (Français).
2. Translate the right side of each line. The left side is the English text and must not be changed.
3. Keep {0}, {1}, {n} and everything in <...> exactly as it is. A line that lost one of them is not used.
4. What you leave out is shown in English.
5. Put the file into the folder "languages" next to the settings of the app
   (Settings > Language > "Add your own language file" opens it), start the app again and choose it.

Remove "draft": true when a native speaker has read the whole file.
Lessons, examples and the command reference exist in Turkish and English only.

Working on the source code: "node scripts/languages.mjs" lists missing and outdated lines,
"node scripts/languages.mjs --write fr" writes them to a file to fill in.
