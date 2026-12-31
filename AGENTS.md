# AGENTS.md

Guidance for coding agents working in this repository.

## What belongs here

measure.thermal is a technique pack for
[measure](https://github.com/JamesHWade/measure). Core measure owns
curve records, text import, general baselines and peaks, and result
tables. This package owns the work that needs thermal analysis
knowledge: which way a segment runs, the heat-flow sign, the time or
heating-rate basis, mass normalization and what counts as an event. The
reasoning is in [measure
\#44](https://github.com/JamesHWade/measure/issues/44) and [measure
\#52](https://github.com/JamesHWade/measure/issues/52).

- Take a core `measure_record()` as input. Package code, examples and
  articles read files with core readers. A reader for a vendor format
  belongs with [measure
  \#58](https://github.com/JamesHWade/measure/issues/58). A script under
  `tools/` may parse a file that core cannot read yet, for that
  comparison only.
- Do not guess the sign convention, mass, units or heating rate. If one
  is missing, withhold the results that need it and say why.
- Work out heating or cooling from time. Some exports list a cooling
  segment backward, so row order is not evidence.
- Name the temperature you report. A peak temperature is not an onset.
- Compare numerical results with an independent evaluation of measured
  data. State the tolerance before comparing. A constructed curve can
  check the arithmetic, but it is not that comparison.
- Check the license before committing any data. If there is none, fetch
  the file by commit in a script under `tools/` and check its SHA-256
  digest.
- Remove names and email addresses from instrument exports before
  committing them.

## Commands

``` r

devtools::document()
devtools::test()
devtools::check()   # 0 errors, 0 warnings, 0 notes
```

``` bash
air format .
jarl check .
```

## Workflow

- Work on a branch in your own worktree. Only merge commits go to
  `main`.
- Write tests with testthat edition 3, and add a `NEWS.md` bullet for
  each change users will notice.
- List new exports in `_pkgdown.yml` once it has a reference section.
- Examples should plot the signal behind a result, label units and set
  `fig.alt`.
- Open pull requests ready for review. The maintainer merges them.
- Track work for this package in its
  [issues](https://github.com/JamesHWade/measure.thermal/issues). Work
  that spans packages belongs in the [measure
  backlog](https://github.com/JamesHWade/measure/issues) with the
  `area: thermal` label.
