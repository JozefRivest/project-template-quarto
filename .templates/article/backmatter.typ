// Back-matter styling for the Typst paper, used by backmatter.lua.
// Typst counterpart of backmatter.tex.

// Prefix of figure, table and equation numbers at this point of the document:
// none in the main text, "A", "B", ... in the appendix, "S" in the supplement.
#let backmatter-prefix = state("backmatter-prefix", none)

// Equation numbers, used by backmatter.lua through Quarto's
// `equation-numbering` variable: (A1), (S1), ...
#let backmatter-equation-numbering(prefix) = n => "(" + prefix + str(n) + ")"

// Equation cross-references read "Equation S1", like "Equation 1" in the
// main text, instead of "Equation (S1)".
#show ref: it => {
  let el = it.element
  if el == none or el.func() != math.equation { return it }
  context {
    let prefix = backmatter-prefix.at(el.location())
    if prefix == none { return it }
    let supplement = if it.supplement == auto { el.supplement } else { it.supplement }
    let n = counter(math.equation).at(el.location()).first()
    link(el.location(), [#supplement~#prefix#n])
  }
}

// Numbering from here on: Figure <prefix>1, Table <prefix>1, (<prefix>1).
// backmatter.lua uses it at each appendix section (A, B, ...) and at the
// start of the supplement (S).
#let backmatter-section(prefix, doc) = {
  backmatter-prefix.update(prefix)
  for kind in ("quarto-float-fig", "quarto-float-tbl", "quarto-float-lst") {
    counter(figure.where(kind: kind)).update(0)
  }
  counter(math.equation).update(0)
  set figure(numbering: n => prefix + str(n))
  doc
}

// Part title: centered, large, bold. `extra` is appended after a colon.
#let backmatter-title(it, extra: none, size: 1.7em) = {
  set par(justify: false)
  align(center, text(size: size, weight: "bold", hyphenate: false, {
    it.body
    if extra != none [: #extra]
  }))
  v(1.5em)
}

// Appendix, from `# Appendix {.appendix}` onwards.
// id = label of the part title, used by [link text](#sec-appendix)
#let start-appendix(id, doc) = {
  // Lettered numbering: sections A, A.1 (figures: see backmatter-section)
  set heading(numbering: "A.1")
  show label(id): it => {
    backmatter-title(it)
    counter(heading).update(0)
  }
  pagebreak(weak: true)
  doc
}

// Supplementary materials, from `# Supplementary Materials {.supplementary}`
// onwards. id = label of the part title, used by [link text](#sec-supplementary),
// paper-title = paper title (none if the document has none)
#let start-supplementary(id, paper-title: none, doc) = {
  // S-prefixed numbering: sections S1, S1.1 (a function, so that
  // cross-references keep the S: Section S1)
  set heading(numbering: (..n) => "S" + n.pos().map(str).join("."))
  // Page numbers restart as S-1, S-2, ...
  pagebreak(weak: true)
  set page(numbering: "S-1")
  counter(page).update(1)
  show label(id): it => {
    backmatter-title(it, extra: paper-title, size: 1.3em)
    counter(heading).update(0)
    // Table of contents covering only the supplementary materials
    outline(
      title: text(size: 0.85em)[Contents],
      target: heading.where(outlined: true).after(label(id), inclusive: false),
    )
    pagebreak()
  }
  doc
}
