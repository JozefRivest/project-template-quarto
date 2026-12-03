-- With cite-method: biblatex (LaTeX) or Typst's own citations, pandoc ignores
-- the :::{#refs} div. Print the bibliography there; the heading comes from the
-- surrounding markdown.
--
-- Typst: the biblio.typ partial no longer prints the bibliography at the end
-- of the document, so this filter prints it, at the div or, if there is none,
-- at the end. The style is `bibliographystyle` (a Typst style name such as
-- "chicago-author-date", or a .csl file), else `csl` unless it is a URL.

local function typst_bibliography(meta)
  local files = {}
  local bib = meta.bibliography
  if bib == nil then
    return nil
  end
  if bib.t ~= "MetaList" then
    bib = { bib }
  end
  for _, f in ipairs(bib) do
    table.insert(files, '"' .. pandoc.utils.stringify(f) .. '"')
  end

  local style
  if meta.bibliographystyle then
    style = pandoc.utils.stringify(meta.bibliographystyle)
  elseif meta.csl and not pandoc.utils.stringify(meta.csl):match("^https?://") then
    style = pandoc.utils.stringify(meta.csl)
  end

  return pandoc.RawBlock("typst", "#bibliography((" .. table.concat(files, ", ") .. ",), title: none"
    .. (style and (', style: "' .. style .. '"') or "") .. ")")
end

function Pandoc(doc)
  if FORMAT:match("latex") then
    doc.blocks = doc.blocks:walk({
      Div = function(el)
        if el.identifier == "refs" then
          return pandoc.RawBlock("latex", "\\printbibliography[heading=none]")
        end
      end,
    })
    return doc
  end

  if not FORMAT:match("typst") or doc.meta.citeproc then
    return nil
  end
  local printed = false
  local block = typst_bibliography(doc.meta)
  if block == nil then
    return nil
  end
  doc.blocks = doc.blocks:walk({
    Div = function(el)
      if el.identifier == "refs" and not printed then
        printed = true
        return block
      end
    end,
  })
  if not printed then
    local cited = doc.meta.nocite ~= nil
    doc.blocks:walk({ Cite = function() cited = true end })
    if cited then
      doc.blocks:insert(block)
    end
  end
  return doc
end
