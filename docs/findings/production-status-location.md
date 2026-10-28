# Where the production status and proof logs live

Recorded October 28, 2026.

The CRC production status and the record of corrections sent to the
publisher are kept in Dropbox, not in this repo, under
`Stats Consulting Dropbox/Chester Ismay/prng_2026/production/`:

- `PRODUCTION_CHECKLIST.md` is the project status. Its dated status blocks
  sit below the A, B, and C tables, newest first. The October 27, 2026 block
  covers the first page proofs.
- `proofs_2026-10-26/TRIAGE.md` triages the proofreader's 89 marks.
  Section 7 logs each email sent to the project editor and the exact text of
  the 5 author comments in the returned `_au.pdf`. `add_author_marks.py`
  builds that PDF from the untouched proof.
- `production/checklist/` (a local web app with `state.json`) covers only
  the August 2026 submission. It is not the current status.

Evidence (October 28, 2026): pypdf read of the local `_au.pdf` lists 89
annotations by "PR" and 5 by "Chester Ismay"; the prelims `_au.docx` has one
tracked insertion by "Chester Ismay". The return email went out October 27,
2026, and the project editor acknowledged it October 28.

Schedule: revised proofs on November 19, 2026; the final review is due
November 26, 2026, the last chance for content changes. Each proof round
gets its own `proofs_<date>/` folder and a new status block.

Text changes accepted on the proofs are synced into `book/` here (commit
`ee97d1a` for round 1).

Mail-task briefs for the book can be in two places: `prng_2026/.mail-task.md`
(right-click triage in Mail) and this repo's `.mail-task.md` (morning run,
excluded through `.git/info/exclude`). Check both before archiving, and run
`triage.py archive --dry-run` first: on October 28, 2026, two of the three
listed messages were already out of the inbox.
