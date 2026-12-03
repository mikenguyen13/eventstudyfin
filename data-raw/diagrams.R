# Renders the Graphviz sources in data-raw/diagrams/ to static SVGs used by the
# vignettes, so neither the package nor its vignettes need a diagram package.
ct <- V8::v8()
ct$source(system.file("htmlwidgets/lib/viz/viz.js", package = "DiagrammeR"))
dir.create("vignettes/figures", showWarnings = FALSE)
for (f in list.files("data-raw/diagrams", "\\.gv$", full.names = TRUE)) {
  svg <- ct$call("Viz", paste(readLines(f), collapse = "\n"), "svg")
  # viz.js asks for Helvetica only; fall back to the reader's sans-serif font
  svg <- gsub('font-family="Helvetica,sans-Serif"', 'font-family="Helvetica,Arial,sans-serif"', svg, fixed = TRUE)
  writeLines(svg, file.path("vignettes/figures", sub("\\.gv$", ".svg", basename(f))))
}
