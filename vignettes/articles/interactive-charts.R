# Sourced by the website's pages: every ggplot a chunk prints becomes an
# interactive plotly chart. Title, subtitle and caption go in HTML around the
# chart because plotly drops subtitles and captions, and fig.alt names the
# figure for screen readers. A chart plotly cannot convert cleanly stays a
# static image.
if (requireNamespace("plotly", quietly = TRUE)) {
  registerS3method("knit_print", "ggplot", function(x, options, ...) {
    labs <- ggplot2::get_labs(x)
    lab <- function(n) if (is.character(labs[[n]]) && any(nzchar(labs[[n]]))) labs[[n]]
    w <- tryCatch(
      plotly::ggplotly(x + ggplot2::labs(title = NULL, subtitle = NULL, caption = NULL)),
      error = function(e) NULL, warning = function(w) NULL
    )
    if (is.null(w)) {
      return(knitr::normal_print(x))
    }
    # ggplotly centres text labels on their points, so place each one as
    # its hjust and vjust did
    built <- ggplot2::ggplot_build(x)
    side <- function(v, lo, mid, hi) ifelse(is.na(v) | abs(v - 0.5) < 0.1, mid, ifelse(v < 0.5, lo, hi))
    txt <- do.call(rbind, lapply(seq_along(x$layers), function(i) {
      d <- built$data[[i]]
      if (!inherits(x$layers[[i]]$geom, c("GeomText", "GeomLabel")) || is.null(d$label)) {
        return(NULL)
      }
      hv <- function(a) suppressWarnings(as.numeric(if (is.null(d[[a]])) 0.5 else d[[a]]))
      pos <- paste(side(hv("vjust"), "top", "middle", "bottom"), side(hv("hjust"), "right", "center", "left"))
      data.frame(label = as.character(d$label), pos = pos)
    }))
    for (k in seq_along(w$x$data)) {
      if (!is.null(txt) && identical(w$x$data[[k]]$mode, "text")) {
        w$x$data[[k]]$textposition <- txt$pos[match(w$x$data[[k]]$text, txt$label)]
      }
    }
    w <- plotly::config(w, displaylogo = FALSE, modeBarButtonsToRemove = c("lasso2d", "select2d"))
    w$width <- NULL
    w$height <- 96 * options$fig.height
    w$sizingPolicy$knitr$figure <- FALSE
    w$sizingPolicy$defaultWidth <- "100%"
    head <- if (!is.null(lab("title")) || !is.null(lab("subtitle"))) {
      htmltools::tags$p(
        htmltools::tags$strong(lab("title")), if (!is.null(lab("title"))) htmltools::tags$br(), lab("subtitle")
      )
    }
    tail <- if (!is.null(lab("caption"))) htmltools::tags$p(class = "small text-muted", lab("caption"))
    fig <- htmltools::tags$figure(`aria-label` = options$fig.alt, head, w, tail)
    knitr::knit_print(htmltools::tagList(fig), options = options, ...)
  }, envir = asNamespace("knitr"))
}
