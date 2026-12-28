# Save flextable objects in a Typst file

Writes one or more flextables to a standalone Typst (`.typ`) document.
Images are embedded as base64 (decoded inline at compile time), so the
file is self-contained and compiles offline with `typst compile`.
Equations require the `mitex` Typst package, which is fetched from the
Typst package registry on first compilation.

## Usage

``` r
save_as_typst(
  ...,
  values = NULL,
  path,
  page = "#set page(width: auto, height: auto, margin: 12pt)"
)
```

## Arguments

- ...:

  flextable objects, possibly named.

- values:

  a list of flextable objects. If provided, `...` is ignored.

- path:

  Typst file to be created.

- page:

  a Typst `#set page(...)` rule used as document setup. The default
  produces a tightly cropped page fitting the table(s).

## Value

the path to the generated file, invisibly.

## caption

The caption set with
[`set_caption()`](https://davidgohel.github.io/flextable/dev/reference/set_caption.md)
is written as a Typst figure caption, above the table, with the
formatting of its chunks; with an `autonum`, Typst numbers it and its
bookmark becomes a label (`@bookmark`). The names of the flextables are
not written. In a Quarto document rendered to Typst, the caption is the
one of the chunk (`tbl-cap`), managed by Quarto.

## fonts

Typst looks for a font by its exact name among the fonts installed where
the file is compiled, and ignores the substitutions of the system: with
'Arial' missing, 'Liberation Sans' is not used in its place, the text
falls back to Typst's default font. Install the fonts of the table on
the machine that compiles it, give their folder to Typst (`--font-path`,
or `font-paths` in Quarto), or name a font that is installed there.

## Examples

``` r
ft <- flextable(head(iris))
tf <- tempfile(fileext = ".typ")
save_as_typst(ft, path = tf)
```
