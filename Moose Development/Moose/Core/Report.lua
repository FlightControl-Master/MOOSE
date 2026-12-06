--- **Core** - Provides a handy means to create messages and reports.
--
-- ===
--
-- ## Features:
--
--   * Create text blocks that are formatted.
--   * Create automatic indents.
--   * Variate the delimiters between reporting lines.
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
-- @field #table Report The lines of the report.
-- @field #number Indent The number of characters that indented lines start with.
-- @extends Core.Base#BASE

--- Provides a handy means to create messages and reports.
--
-- A REPORT collects lines of text and joins them with a delimiter, which is a line break by default.
-- The optional title is the first line of the text. It is not counted as a line of the report.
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

--- Create a new REPORT.
-- @param #REPORT self
-- @param #string Title (Optional) The title of the report. Default is no title.
-- @return #REPORT self
function REPORT:New( Title )

  local self = BASE:Inherit( self, BASE:New() ) -- #REPORT

  self.Report = {}

  self:SetTitle( Title )
  self:SetIndent( 3 )

  return self
end

--- Check if the REPORT contains lines. The title is not counted.
-- @param #REPORT self
-- @return #boolean If `true`, the report contains at least one line.
function REPORT:HasText() -- R2.1

  return #self.Report > 0
end

--- Set the indent of lines that are added with @{#REPORT.AddIndent}.
-- @param #REPORT self
-- @param #number Indent (Optional) The number of characters that indented lines start with. Default is 3.
-- @return #REPORT self
function REPORT:SetIndent( Indent ) -- R2.1
  self.Indent = Indent or 3
  return self
end

--- Add a new line to a REPORT.
-- @param #REPORT self
-- @param #string Text The text of the line. Other values are converted with `tostring`. A `nil` value adds no line.
-- @return #REPORT self
function REPORT:Add( Text )
  if Text ~= nil then
    self.Report[#self.Report + 1] = tostring( Text )
  end
  return self
end

--- Add a new line to a REPORT, but indented. A separator character can be specified to separate the reported lines visually.
-- Each line of a multi-line text is indented by the same width.
-- @param #REPORT self
-- @param #string Text The report text. Other values are converted with `tostring`. A `nil` value adds no line.
-- @param #string Separator (Optional) The start of each report line can begin with an optional separator character. This can be a "-", or "#", or "*". You're free to choose what you find the best.
--   The separator is followed by at least one space. A separator that is wider than the indent widens the indent of this text. The width counts UTF-8 characters.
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

--- Produces the text of the report, taking into account an optional delimiter, which is \n by default.
-- The title is the first line. Line breaks within lines added with @{#REPORT.AddIndent} are kept.
-- @param #REPORT self
-- @param #string Delimiter (Optional) The text between the title and the lines. Default is "\n".
-- @return #string The report text. This is an empty string if the report has no title and no lines.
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

--- Sets the title of the report.
-- @param #REPORT self
-- @param #string Title (Optional) The title of the report. Other values are converted with `tostring`. Default is no title.
-- @return #REPORT self
function REPORT:SetTitle( Title )
  self.Title = Title ~= nil and tostring( Title ) or ""
  return self
end

--- Gets the amount of report items contained in the report.
-- @param #REPORT self
-- @return #number Returns the number of report items contained in the report. 0 is returned if no report items are contained in the report. The title is not counted for.
function REPORT:GetCount()
  return #self.Report
end
