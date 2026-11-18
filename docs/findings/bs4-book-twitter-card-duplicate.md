# bs4_book hard-codes a second twitter:card tag

Found November 18, 2026.

## Finding

bookdown 0.47's bs4_book template always writes this tag, with no option to
change it:

```
$ grep -n "twitter:card" .../bookdown/templates/bs4_book.html
21:  <meta name="twitter:card" content="summary" />
```

`book/head_custom.html` adds `<meta name="twitter:card" content="summary_large_image">`
so the 1200x630 og-image shows as a large preview. Before the fix, every page
had both tags (live Welcome page, lines 14 and 31). Which one X honors with two
present was not tested.

## Fix

Commit 24177dc adds a step to `.github/workflows/build-book.yml` after the
render. It deletes the template's `summary` tag from `_book/*.html`, then fails
the build if any page lacks `summary_large_image` or still has `summary`.

Evidence: a dry run on a copy of the local `_book` left exactly one
`twitter:card` on all 16 pages; after the deploy, the live Welcome,
`ch-intro.html`, and `404.html` pages each show only `summary_large_image`.

## If it breaks

A failure at "Remove the duplicate twitter:card tag" means a bookdown update
changed the template's tag. Adjust the perl pattern rather than remove the
check. A custom bs4_book template was the road not taken: more to maintain
across bookdown updates.
