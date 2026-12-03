-- Back-matter parts, styled in backmatter.tex (LaTeX) or backmatter.typ (Typst):
--   `# Appendix {.appendix}`                     -> \startappendix{<title>}{<id>}
--   `# Supplementary Materials {.supplementary}` -> \startsupplementary{<title>}{<id>}{<paper title>}
-- In Typst, the heading is kept (unnumbered) and preceded by
--   #show: start-appendix.with("<id>")
--   #show: start-supplementary.with("<id>", paper-title: [<paper title>])
-- and each appendix section (and the supplement) starts its own figure,
-- table and equation numbers with #show: backmatter-section.with("<prefix>").
-- Headings inside a part are promoted by one level, so `## Proofs` becomes
-- section A (or S1), `###` becomes A.1 (or S1.1), etc. Any other level-1
-- heading (e.g. `# References`) ends the part.
local is_typst = FORMAT:match("typst") ~= nil

local function write(inlines, format)
  local out = pandoc.write(pandoc.Pandoc({ pandoc.Plain(inlines) }), format)
  return (out:gsub("%s+$", ""))
end

-- Typst: number figures, tables and equations as <prefix>1, <prefix>2, ...
local function typst_section(prefix)
  return pandoc.RawBlock("typst",
    '#let equation-numbering = backmatter-equation-numbering("' .. prefix .. '")\n'
    .. '#show: backmatter-section.with("' .. prefix .. '")')
end

-- Blocks that start a part, in place of its level-1 heading.
local function start_part(kind, block, paper_title)
  if not is_typst then
    local cmd = "\\start" .. kind .. "{" .. write(block.content, "latex") .. "}{" .. block.identifier .. "}"
    if kind == "supplementary" then
      cmd = cmd .. "{" .. (paper_title and write(paper_title, "latex") or "") .. "}"
    end
    return { pandoc.RawBlock("latex", cmd) }
  end

  if block.identifier == "" then
    block.identifier = "sec-" .. kind
  end
  local blocks = pandoc.List()
  if kind == "appendix" then
    blocks:insert(pandoc.RawBlock("typst", '#show: start-appendix.with("' .. block.identifier .. '")'))
  else
    blocks:insert(pandoc.RawBlock("typst", '#show: start-supplementary.with("' .. block.identifier .. '"'
      .. (paper_title and (", paper-title: [" .. write(paper_title, "typst") .. "]") or "") .. ")"))
    blocks:insert(typst_section("S"))
  end
  block.classes = pandoc.List({ "unnumbered" })
  blocks:insert(block)
  return blocks
end

function Pandoc(doc)
  local part = nil       -- "appendix", "supplementary" or nil
  local sections = 0     -- numbered sections so far in the appendix
  local paper_title = doc.meta.title
  local blocks = pandoc.List()
  for _, block in ipairs(doc.blocks) do
    if block.t == "Header" and block.level == 1 then
      if block.classes:includes("appendix") then
        part = "appendix"
        blocks:extend(start_part(part, block, paper_title))
      elseif block.classes:includes("supplementary") then
        part = "supplementary"
        blocks:extend(start_part(part, block, paper_title))
      else
        part = nil
        blocks:insert(block)
      end
    else
      if part and block.t == "Header" then
        block.level = block.level - 1
        if is_typst and part == "appendix" and block.level == 1
            and not block.classes:includes("unnumbered") then
          sections = sections + 1
          blocks:insert(typst_section(string.char(64 + sections)))
        end
      end
      blocks:insert(block)
    end
  end
  doc.blocks = blocks
  return doc
end
