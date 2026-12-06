--- **Core** - Builds formatted text for messages and reports.
--
-- ===
--
-- ## Features:
--
--   * Collect entries under an optional title.
--   * Indent entries and add optional prefixes.
--   * Choose a delimiter between entries.
--
-- ===
--
-- ### Authors: FlightControl : Design & Programming
--
-- @module Core.Report
-- @image Core_Report.JPG

---
-- @type REPORT
-- @field #string Title The title of the report. An empty string means no title.
-- @field #table Report The report entries in insertion order. Each entry can contain line breaks.
-- @field #number Indent The number of columns reserved before the text in entries added with AddIndent().
-- @extends Core.Base#BASE

--- Collects entries and renders them as formatted text.
--
-- Entries appear in insertion order, with a line break between entries by default.
-- The optional title appears before the entries. An entry can span several lines and counts as one entry.
--
-- # Example
--
--     local Report = REPORT:New( "Status:" )
--     Report:Add( "Group Alpha" )
--     Report:AddIndent( "2 units alive\nfuel 60%", "-" )
--     MESSAGE:New( Report:Text(), 15 ):ToAll()
--
-- This shows the text:
--
--     Status:
--     Group Alpha
--     -  2 units alive
--        fuel 60%
--
-- @field #REPORT
REPORT = {
  ClassName = "REPORT",
  Title = "",
}

--- Create a report with a default indent of 3.
-- @param #REPORT self
-- @param #string Title (Optional) The title of the report. An omitted or empty title gives a report without a title.
-- @return #REPORT The new report.
function REPORT:New( Title )

  local self = BASE:Inherit( self, BASE:New() ) -- #REPORT

  self.Report = {}

  self:SetTitle( Title )
  self:SetIndent( 3 )

  return self
end

--- Check whether the report contains any entries.
-- @param #REPORT self
-- @return #boolean True if at least one entry exists, including an explicitly added empty entry.
function REPORT:HasText() -- R2.1

  return #self.Report > 0
end

--- Set the indent for subsequent calls to @{#REPORT.AddIndent}.
-- @param #REPORT self
-- @param #number Indent (Optional) The number of columns before the text. Default is 3. Use 0 to start at the left margin when no prefix is supplied.
-- @return #REPORT self
function REPORT:SetIndent( Indent ) -- R2.1
  self.Indent = Indent or 3
  return self
end

--- Append a report entry, which can contain line breaks.
-- @param #REPORT self
-- @param #string Text The entry text. Other values are converted with `tostring`. A `nil` value is skipped and an empty string adds a blank entry.
-- @return #REPORT self
function REPORT:Add( Text )
  if Text ~= nil then
    self.Report[#self.Report + 1] = tostring( Text )
  end
  return self
end

--- Append an indented report entry.
-- The optional prefix appears on the first line. Continuation lines start at the same indent as the text on the first line.
-- @param #REPORT self
-- @param #string Text The entry text. Other values are converted with `tostring`. A `nil` value is skipped.
-- @param #string Separator (Optional) A prefix such as `"-"` or `"•"`. Its width is counted in UTF-8 code points.
--   The indent grows for this entry when needed to fit the prefix and at least one following space.
-- @return #REPORT self
function REPORT:AddIndent( Text, Separator )

  if Text == nil then
    return self
  end

  -- The first line starts with the separator, which is followed by at least one space.
  -- The width of the separator counts UTF-8 characters, so that a marker like "•" takes one column.
  local Width = self.Indent
  local Prefix
  if Separator then
    Separator = tostring( Separator )
    local SeparatorWidth = #( Separator:gsub( "[\128-\191]", "" ) )
    Width = math.max( Width, SeparatorWidth + 1 )
    Prefix = Separator .. string.rep( " ", Width - SeparatorWidth )
  else
    Prefix = string.rep( " ", Width )
  end

  -- Following lines of a multi-line text start at the same column as the first line.
  local Lines = tostring( Text ):gsub( "\n", "\n" .. string.rep( " ", Width ) )

  self.Report[#self.Report + 1] = Prefix .. Lines
  return self
end

--- Render the report as a single string.
-- Line breaks within entries are preserved. A report containing only a title returns the title by itself.
-- @param #REPORT self
-- @param #string Delimiter (Optional) Text placed between entries and between the title and the first entry when both exist. Defaults to `"\n"`.
-- @return #string The report text, or an empty string when the report has no title or entries.
function REPORT:Text( Delimiter )
  Delimiter = Delimiter or "\n"

  local ReportText = table.concat( self.Report, Delimiter )

  -- Only separate the title from lines that follow it.
  if self.Title ~= "" and #self.Report > 0 then
    ReportText = self.Title .. Delimiter .. ReportText
  elseif self.Title ~= "" then
    ReportText = self.Title
  end

  return ReportText
end

--- Set or clear the report title.
-- @param #REPORT self
-- @param #string Title (Optional) The title of the report. Pass `nil` or an empty string to clear it. Other values are converted with `tostring`.
-- @return #REPORT self
function REPORT:SetTitle( Title )
  self.Title = Title ~= nil and tostring( Title ) or ""
  return self
end

--- Get the number of report entries.
-- @param #REPORT self
-- @return #number The entry count. The title is excluded, and each entry counts once even if it spans multiple lines.
function REPORT:GetCount()
  return #self.Report
end
