--- **Core** - Client Menu Management.
--
-- **Main Features:**
--
--    * For complex, non-static menu structures
--    * Lightweight implementation as alternative to MENU
--    * Separation of menu tree creation from the menus on the clients' side
--    * Works with a SET_CLIENT set of clients
--    * Allow manipulation of the shadow tree in various ways
--    * Push to all or only one client
--    * Change entries' menu text
--    * Option to make an entry usable once only across all clients
--    * Auto appends GROUP and CLIENT objects to menu calls
--    * DCS F10 menus are group menus: use one player slot per group
--
-- ===
--
-- ### Author: **applevangelist**
-- 
-- ===
-- 
-- @module Core.ClientMenu
-- @image Core_Menu.JPG
-- last change: Dec 2026

-- TODO
----------------------------------------------------------------------------------------------------------------
--
-- CLIENTMENU
--
----------------------------------------------------------------------------------------------------------------

--- Class CLIENTMENU
-- @type CLIENTMENU
-- @field #string ClassName Class Name
-- @field #string lid Lid for log entries
-- @field #string version Version string
-- @field #string name Text of the menu entry.
-- @field #string groupname Group name (client entries only).
-- @field #table path Menu path of the entry, i.e. the menu texts from the root down to and including this entry.
-- @field #table parentpath Menu path of the parent, nil for root entries.
-- @field #CLIENTMENU Parent Parent entry. Can also be a Core.Menu#MENU_BASE object, or nil for root entries.
-- @field Wrapper.Client#CLIENT client The client of a client entry, nil for generic entries.
-- @field #number GroupID Group ID (client entries only).
-- @field #number ID Entry ID, unique for all CLIENTMENU objects.
-- @field Wrapper.Group#GROUP group The group of a client entry, nil for generic entries.
-- @field #string UUID Unique ID of the entry, the menu path joined with ";".
-- @field #function Function Function called when the command entry is used. nil for sub menus.
-- @field #table Functionargs Function arguments, field `n` holds the number of arguments (incl. nil values). Client entries have GROUP and CLIENT appended.
-- @field #table Children Child entries, keyed by their ID.
-- @field #boolean Once If true, the command entry is removed after being used once.
-- @field #boolean Generic If true, this is a generic entry of the reference tree, which is not shown in any F10 menu.
-- @field #boolean debug Debug switch.
-- @field #CLIENTMENUMANAGER Controller The manager of a client entry created by a CLIENTMENUMANAGER.
-- @field #boolean active If true, the client entry is added to the F10 menu.
-- @field #function CallHandler Handler of a client command entry, called by DCS when the entry is used.
-- @extends Core.Base#BASE

--- *A menu entry for one client, or a generic entry for a CLIENTMENUMANAGER.*
--
-- ===
--
-- ## CLIENTMENU
--
-- A CLIENTMENU object is one entry of a menu tree, either a sub menu or a command with a function.
--
--   * A **client entry** (created with a CLIENT) is added to the F10 menu of the client's group right away.
--   * A **generic entry** (created without a CLIENT) is only a template. It is not shown in any F10 menu until a @{#CLIENTMENUMANAGER} pushes it to the clients.
--
-- Usually the entries are created and managed via the @{#CLIENTMENUMANAGER}, see there for examples.
--
-- @field #CLIENTMENU
CLIENTMENU = {
  ClassName = "CLIENTMENU",
  lid = "",
  version = "0.1.4",
  name = nil,
  path = nil,
  group = nil,
  client = nil,
  GroupID = nil,
  Children = {},
  Once = false,
  Generic = false,
  debug = false,
  Controller = nil,
  groupname = nil,
  active = false,
}

---
-- @field #CLIENTMENU_ID
CLIENTMENU_ID = 0

--- Create a menu entry. A client entry is added immediately to its group's F10 menu. A generic entry serves as a template.
-- @param #CLIENTMENU self
-- @param Wrapper.Client#CLIENT Client (optional) The client used to create the group menu entry. Pass nil to create a template.
-- @param #string Text The required F10 menu label.
-- @param #CLIENTMENU Parent (optional) The parent menu entry. Can also be a Core.Menu#MENU_BASE object. Pass nil for a root entry.
-- @param #function Function (optional) Function called when the command is selected. Pass nil to create a submenu.
-- @param ... (optional) Callback arguments. Nil and false values keep their positions. Client entries append GROUP and CLIENT in that order.
-- @return #CLIENTMENU Entry The new menu entry.
function CLIENTMENU:NewEntry(Client,Text,Parent,Function,...)
  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) -- #CLIENTMENU
  CLIENTMENU_ID = CLIENTMENU_ID + 1
  self.ID = CLIENTMENU_ID
  if Client then
    self.group = Client:GetGroup()
    self.client = Client
    self.GroupID = self.group:GetID()
    self.groupname = self.group:GetName() or "Unknown Groupname"
  else
    self.Generic = true
  end
  self.name = Text or "unknown entry"
  if Parent then
    if Parent:IsInstanceOf("MENU_BASE") then
      self.parentpath = Parent.MenuPath
    else
      self.parentpath = Parent:GetPath()
      Parent:AddChild(self)
    end
  end
  self.Parent = Parent
  self.Function = Function
  -- Store the arguments together with their count, so nil or false arguments keep their position.
  -- GROUP and CLIENT are appended for client entries only (generic entries are templates).
  local args = arg or {}
  local nargs = args.n or #args
  self.Functionargs = {n = nargs}
  for i = 1, nargs do
    self.Functionargs[i] = args[i]
  end
  if not self.Generic then
    self.Functionargs[nargs+1] = self.group
    self.Functionargs[nargs+2] = self.client
    self.Functionargs.n = nargs + 2
  end
  if self.Functionargs and self.debug then
    self:T({"Functionargs",self.Functionargs})
  end
  if not self.Generic and self.active == false then
    if Function ~= nil then
      local ErrorHandler = function( errmsg )
        env.info( "MOOSE Error in CLIENTMENU COMMAND function: " .. tostring( errmsg ) )
        if BASE.Debug ~= nil then
          env.info( BASE.Debug.traceback() )
        end
        return errmsg
      end
      self.CallHandler = function()
      local function MenuFunction()
        return self.Function( unpack( self.Functionargs, 1, self.Functionargs.n ) )
      end
        local Status, Result = xpcall( MenuFunction, ErrorHandler)
        if self.Once == true then
          if self.Controller then
            -- managed entry: remove for all clients and from the generic tree
            self.Controller:_RemoveOnceEntry(self)
          else
            self:Clear()
          end
        end
      end
      self.path = missionCommands.addCommandForGroup(self.GroupID,Text,self.parentpath, self.CallHandler)
      self.active = true
    else
      self.path = missionCommands.addSubMenuForGroup(self.GroupID,Text,self.parentpath)
      self.active = true
    end
  else
    if self.parentpath then
      self.path = UTILS.DeepCopy(self.parentpath)
    else
      self.path = {}
    end
    self.path[#self.path+1] = Text
  end
  self.UUID = table.concat(self.path,";")
  self:T({self.UUID})
  self.Once = false
  -- Log id.
  self.lid=string.format("CLIENTMENU %s | %s | ", self.ID, self.name)
  self:T(self.lid.."Created")
  return self
end

--- Create the UUID an entry with this text would get below the given parent. Nothing is created or registered.
-- @param #CLIENTMENU self
-- @param #CLIENTMENU Parent (optional) The parent entry, nil for a root entry.
-- @param #string Text The menu entry text.
-- @return #string UUID
function CLIENTMENU:CreateUUID(Parent,Text)
  local path = {}
  if Parent and Parent.path then
    path = UTILS.DeepCopy(Parent.path) -- don't alter the parent's path
  end
  path[#path+1] = Text
  local UUID = table.concat(path,";")
  return UUID
end

--- Set the CLIENTMENUMANAGER for this entry.
-- @param #CLIENTMENU self
-- @param #CLIENTMENUMANAGER Controller The controlling object.
-- @return #CLIENTMENU self 
function CLIENTMENU:SetController(Controller)
  self.Controller = Controller
  return self
end

--- Mark a command for removal after its first selection. Selecting it consumes the command even if the callback raises an error.
-- Call this on a generic command before pushing it with a CLIENTMENUMANAGER. When the command is used, the manager
-- removes the reference entry and all installed copies, including those for clients who have left the set.
-- A standalone command removes its own group menu entry.
-- @param #CLIENTMENU self
-- @return #CLIENTMENU self 
function CLIENTMENU:SetOnce()
  self:T(self.lid.."SetOnce")
  self.Once = true
  return self
end

--- Remove an installed entry from its group's F10 menu. Its Lua links to the parent and children are kept.
-- Use @{#CLIENTMENU.Clear}() to remove and unlink a branch. For entries managed by a CLIENTMENUMANAGER,
-- use @{#CLIENTMENUMANAGER.DeleteF10Entry}() to keep the manager's records in sync.
-- @param #CLIENTMENU self
-- @return #CLIENTMENU self 
function CLIENTMENU:RemoveF10()
  self:T(self.lid.."RemoveF10")
  if self.GroupID then
    --self:I(self.lid.."Removing "..table.concat(self.path,";"))
    local function RemoveFunction()
      return missionCommands.removeItemForGroup(self.GroupID , self.path )
    end
    local status, err = pcall(RemoveFunction)
    if not status then
      self:I(string.format("**** Error Removing Menu Entry %s for %s!",tostring(self.name),self.groupname))
    end
    self.active = false
  end
  return self
end

--- Get the menu path table.
-- @param #CLIENTMENU self
-- @return #table Path Menu texts from the root down to and including this entry.
function CLIENTMENU:GetPath()
  self:T(self.lid.."GetPath")
  return self.path 
end

--- Get the UUID.
-- @param #CLIENTMENU self
-- @return #string UUID
function CLIENTMENU:GetUUID()
  self:T(self.lid.."GetUUID")
  return self.UUID
end

--- Link a child entry.
-- @param #CLIENTMENU self
-- @param #CLIENTMENU Child The entry to link as a child.
-- @return #CLIENTMENU self
function CLIENTMENU:AddChild(Child)
  self:T(self.lid.."AddChild "..Child.ID)
  -- Children are keyed by their (unique) ID. NOTE: table.insert/table.remove must not be used on this sparse table.
  self.Children[Child.ID] = Child
  return self
end

--- Remove a child entry.
-- @param #CLIENTMENU self
-- @param #CLIENTMENU Child The entry to remove from the children.
-- @return #CLIENTMENU self
function CLIENTMENU:RemoveChild(Child)
  self:T(self.lid.."RemoveChild "..Child.ID)
  self.Children[Child.ID] = nil
  return self
end

--- Remove all subentries (children) from the F10 menu and unlink them, bottom-up. The entry itself stays.
-- @param #CLIENTMENU self
-- @return #CLIENTMENU self
function CLIENTMENU:RemoveSubEntries()
  self:T(self.lid.."RemoveSubEntries")
  self:T({self.Children})
  for _id,_entry in pairs(self.Children) do
    self:T("Removing ".._id)
    if _entry then
      _entry:RemoveSubEntries()
      _entry:RemoveF10()
    end
    self.Children[_id] = nil
  end
  return self
end

--- Remove this entry and its descendants from the F10 menu. Unlink the entry from its CLIENTMENU parent.
-- For entries managed by a CLIENTMENUMANAGER, use @{#CLIENTMENUMANAGER.DeleteEntry}() to keep the manager's records in sync.
-- @param #CLIENTMENU self
-- @return #CLIENTMENU self
function CLIENTMENU:Clear()
  self:T(self.lid.."Clear")
  self:RemoveSubEntries()
  self:RemoveF10()
  if self.Parent and self.Parent.ClassName == "CLIENTMENU" then
    self.Parent:RemoveChild(self)
  end
  return self
end

-- TODO
----------------------------------------------------------------------------------------------------------------
--
-- CLIENTMENUMANAGER
--
----------------------------------------------------------------------------------------------------------------


--- Class CLIENTMENUMANAGER              
-- @type CLIENTMENUMANAGER
-- @field #string ClassName Class Name
-- @field #string lid Lid for log entries
-- @field #string version Version string
-- @field #string name Name
-- @field Core.Set#SET_CLIENT clientset The set of clients this menu manager is for
-- @field #table flattree Generic entries keyed by UUID.
-- @field #table rootentries Generic root entries (no CLIENTMENU parent).
-- @field #table menutree UUIDs of generic entries per menu depth.
-- @field #table playertree Client entries per player name, keyed by UUID.
-- @field #table groupowner Player name whose menu is built for a group, keyed by group name.
-- @field #table warnedgroups Groups with several players for which a warning has been logged, keyed by group name.
-- @field #number entrycount Number of generic entries registered so far.
-- @field #boolean debug Debug switch.
-- @field #table PlayerMenu Not used.
-- @field #number Coalition Only auto-propagate to players of this coalition, nil for any coalition.
-- @extends Core.Base#BASE

--- *As a child my family's menu consisted of two choices: take it, or leave it.*
--
-- ===
--
-- ## CLIENTMENU and CLIENTMENUMANAGER
-- 
-- Manage menu structures for a SET_CLIENT of clients.
-- 
-- ## Concept
-- 
-- Separate creation of a menu tree structure from pushing it to each client. Create a shadow "reference" menu structure tree for your client pilots in a mission.
-- This can then be propagated to all clients. Manipulate the entries in the structure with removing, clearing or changing single entries, create replacement sub-structures 
-- for entries etc, push to one or all clients.
-- 
-- Many functions can either change the tree for one client or for all clients.
-- 
-- ## Conceptual remarks
-- 
-- There's a couple of things to fully understand: 
-- 
-- 1) **CLIENTMENUMANAGER** manages a set of entries from **CLIENTMENU**, its main purpose is to administer the *shadow menu tree*, ie. a menu structure which is not
-- (yet) visible to any client   
-- 2) The entries are **CLIENTMENU** objects, which are linked in a tree form. There's two ways to create them:   
--          A) in the manager with ":NewEntry()" which initially 
--              adds it to the shadow menu **only**   
--          B) stand-alone directly as `CLIENTMENU:NewEntry()` - here it depends on whether or not you gave a CLIENT object if the entry is created as generic entry or pushed to
--              a **specific** client. **Be aware** though that the entries are not managed by the CLIENTMENUMANAGER before the next step!
-- A generic entry can be added to the manager (and the shadow tree) with `:AddEntry()` - this will also push it to all clients(!) if no client is given, or a specific client only.  
-- 3) Pushing only works for alive clients.   
-- 3a) DCS F10 menus are shared by all players in the **group**. Use one player slot per group with menu-generating classes.
-- If players occupy different units in the same group, the manager builds one shared menu and logs a warning.
-- Commands in that menu receive the GROUP and CLIENT associated with the player for whom the menu was built.
--
-- 4) Live and shadow tree entries are managed via the CLIENTMENUMANAGER object.   
-- 5) `Propagate()` refreshes the menu tree for the set or for a single client.
-- 
-- ## Create a base reference tree and send to all clients
-- 
--            local clientset = SET_CLIENT:New():FilterStart()
--            local function testfunction(text, group, client)
--              MESSAGE:New(text):ToClient(client)
--            end
--
--            local menumgr = CLIENTMENUMANAGER:New(clientset,"Dayshift")
--            local mymenu = menumgr:NewEntry("Top")
--            local mymenu_lv1a = menumgr:NewEntry("Level 1 a",mymenu)
--            local mymenu_lv1b = menumgr:NewEntry("Level 1 b",mymenu)
--            -- next one is a command menu entry, which can only be used once
--            local mymenu_lv1c = menumgr:NewEntry("Action Level 1 c",mymenu, testfunction, "testtext"):SetOnce()
--            
--            local mymenu_lv2a = menumgr:NewEntry("Go here",mymenu_lv1a)
--            local mymenu_lv2b = menumgr:NewEntry("Level 2 ab",mymenu_lv1a)
--            local mymenu_lv2c = menumgr:NewEntry("Level 2 ac",mymenu_lv1a)
--            
--            local mymenu_lv2ba = menumgr:NewEntry("Level 2 ba",mymenu_lv1b)
--            local mymenu_lv2bb = menumgr:NewEntry("Level 2 bb",mymenu_lv1b)
--            local mymenu_lv2bc = menumgr:NewEntry("Level 2 bc",mymenu_lv1b)
--            
--            local mymenu_lv3a = menumgr:NewEntry("Level 3 aaa",mymenu_lv2c)
--            local mymenu_lv3b = menumgr:NewEntry("Level 3 aab",mymenu_lv2a)
--            local mymenu_lv3c = menumgr:NewEntry("Level 3 aac",mymenu_lv2b)
--            
--            menumgr:Propagate() -- propagate **once** to all clients in the SET_CLIENT
--            
-- ## Remove the entries below a submenu (for all clients and from the reference tree)
--
--            menumgr:RemoveSubEntries(mymenu_lv2b)
--
-- ## Remove a single entry and also its subtree (for all clients and from the reference tree)
--
--            menumgr:DeleteEntry(mymenu_lv2c)
-- 
-- ## Add a single entry
-- 
--            local baimenu = menumgr:NewEntry("BAI",mymenu_lv1b)
--            
--            menumgr:AddEntry(baimenu)  
--            
-- ## Add an entry with a function 
-- 
-- The manager appends GROUP and CLIENT after the supplied arguments. Nil and false values keep their positions.
--
--            local function TestFunction(option, text, group, client)
--              MESSAGE:New(text):ToClient(client)
--            end
--
--            local action = menumgr:NewEntry("Task Action", mymenu_lv1b, TestFunction, nil, "Task selected")
--            menumgr:AddEntry(action)
--
-- ## Change the text of a leaf entry in the menu tree for all clients - this replaces the entry, use the 2nd return value for further changes
--
--            local _, newentry = menumgr:ChangeEntryText(mymenu_lv3b,"Attack")
--            
-- ## Reset a single client's menu tree
-- 
--            menumgr:ResetMenu(client)
--            
-- ## Reset all and clear the reference tree
-- 
--            menumgr:ResetMenuComplete()
--            
-- ## Set to auto-propagate for CLIENTs joining the SET_CLIENT **after** the script is loaded - handy if you have a single menu tree.
-- Clients which are alive already need a @{#CLIENTMENUMANAGER.Propagate}().
-- 
--            menumgr:InitAutoPropagation()
--
-- @field #CLIENTMENUMANAGER
CLIENTMENUMANAGER = {
  ClassName = "CLIENTMENUMANAGER",
  lid = "",
  version = "0.1.10",
  name = nil,
  clientset = nil,
  menutree = {},
  flattree = {},
  playertree = {},
  groupowner = {},
  warnedgroups = {},
  entrycount = 0,
  rootentries = {},
  debug = true,
  PlayerMenu = {},
  Coalition = nil,
}

--- Create a new ClientManager instance.
-- @param #CLIENTMENUMANAGER self
-- @param Core.Set#SET_CLIENT ClientSet The set of clients to manage.
-- @param #string Alias (Optional) The name of this manager. Default "Nightshift".
-- @param #number Coalition (Optional) Only auto-propagate (see @{#CLIENTMENUMANAGER.InitAutoPropagation}) to players of this coalition. Default: any coalition, the SET\_CLIENT filter decides.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:New(ClientSet, Alias, Coalition)
  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) -- #CLIENTMENUMANAGER
  self.clientset = ClientSet
  self.PlayerMenu = {}
  self.groupowner = {}
  self.warnedgroups = {}
  self.name = Alias or "Nightshift"
  self.Coalition = Coalition
    -- Log id.
  self.lid=string.format("CLIENTMENUMANAGER %s | %s | ", self.version, self.name)
  if self.debug then
    self:I(self.lid.."Created")
  end
  return self
end

--- [Internal] Event handling
-- @param #CLIENTMENUMANAGER self
-- @param Core.Event#EVENTDATA EventData
-- @param #boolean Retry (Internal) Set when the call is a retry.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:_EventHandler(EventData,Retry)
  self:T(self.lid.."_EventHandler: "..EventData.id)
  --self:I(self.lid.."_EventHandler: "..tostring(EventData.IniPlayerName))
  local coalitionOK = (self.Coalition == nil) or (EventData.IniCoalition == self.Coalition)
  if EventData.id == EVENTS.PlayerLeaveUnit or EventData.id == EVENTS.Ejection or EventData.id == EVENTS.Crash or EventData.id == EVENTS.PilotDead then
    self:T(self.lid.."Leave event for player: "..tostring(EventData.IniPlayerName))
    if EventData.IniPlayerName then
      -- the unit might be dead already, so we cannot go via the (alive) client
      self:_ResetMenuForPlayer(EventData.IniPlayerName)
    else
      local Client = _DATABASE:FindClient( EventData.IniUnitName )
      if Client then
        self:ResetMenu(Client)
      end
    end
  elseif (EventData.id == EVENTS.PlayerEnterAircraft) and coalitionOK then
    if EventData.IniPlayerName and EventData.IniGroup then
      local player = _DATABASE:FindClient( EventData.IniUnitName )
      if (not player) or (not self.clientset:IsIncludeObject(player)) then
        self:T(self.lid.."Client not (yet) in SET: "..EventData.IniPlayerName)
        if not Retry then
          -- try again in 2 secs
          self:ScheduleOnce(2,CLIENTMENUMANAGER._EventHandler,self,EventData,true)
        end
        return self
      end
      --self:I(self.lid.."Join event for player: "..EventData.IniPlayerName)
      self:Propagate(player)
    end
  elseif EventData.id == EVENTS.PlayerEnterUnit and coalitionOK then
    -- special for CA slots
    local grp = EventData.IniGroupName and GROUP:FindByName(EventData.IniGroupName) or nil
    if grp and grp:IsGround() and EventData.IniDCSUnit then
      self:T(string.format("Player %s entered GROUND unit %s!",EventData.IniPlayerName,EventData.IniUnitName))
      local IsPlayer = EventData.IniDCSUnit:getPlayerName()
      if IsPlayer then
        
        local client=_DATABASE.CLIENTS[EventData.IniDCSUnitName] --Wrapper.Client#CLIENT
        
        -- Add client in case it does not exist already.
        if not client then
          
          -- Debug info.
          self:I(string.format("Player '%s' joined ground unit '%s' of group '%s'", tostring(EventData.IniPlayerName), tostring(EventData.IniDCSUnitName), tostring(EventData.IniDCSGroupName)))
        
          client=_DATABASE:AddClient(EventData.IniDCSUnitName)
            
          -- Add player.
          client:AddPlayer(EventData.IniPlayerName)
          
          -- Add player.
          if not _DATABASE.PLAYERS[EventData.IniPlayerName] then
            _DATABASE:AddPlayer( EventData.IniUnitName, EventData.IniPlayerName )
          end
          
          -- Player settings.
          local Settings = SETTINGS:Set( EventData.IniPlayerName )
          Settings:SetPlayerMenu(EventData.IniUnit)
        end
        --local player = _DATABASE:FindClient( EventData.IniPlayerName )
        -- only for clients matching the SET_CLIENT filter
        if client and self.clientset:IsIncludeObject(client) then
          self:Propagate(client)
        end
      end
    end
  end
  
  return self
end

--- Push the current reference tree when a player joins an eligible aircraft or Combined Arms ground unit.
-- Call @{#CLIENTMENUMANAGER.Propagate}() for players already in their slots and to rebuild their menus after later template edits.
-- The manager removes a player's installed menu on slot exit, ejection, crash or pilot death. If another player stays in that group,
-- call `manager:Propagate(remainingClient)` to rebuild the shared menu for that player.
-- @param #CLIENTMENUMANAGER self
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:InitAutoPropagation()
  -- Priority 6: process player events after the listeners with the default priority 5. Events with reversed order (Crash, PlayerLeaveUnit)
  -- are processed before them. The priority applies to subscriptions made after it is set.
  self:SetEventPriority(6)
  -- Player Events
  self:HandleEvent(EVENTS.PlayerLeaveUnit, self._EventHandler)
  self:HandleEvent(EVENTS.Ejection, self._EventHandler)
  self:HandleEvent(EVENTS.Crash, self._EventHandler)
  self:HandleEvent(EVENTS.PilotDead, self._EventHandler)
  self:HandleEvent(EVENTS.PlayerEnterAircraft, self._EventHandler)
  self:HandleEvent(EVENTS.PlayerEnterUnit, self._EventHandler)
  return self 
end

--- Create a new entry in the **generic** structure.
-- @param #CLIENTMENUMANAGER self
-- @param #string Text Text of the F10 menu entry.
-- @param #CLIENTMENU Parent (optional) The parent menu entry, can also be a Core.Menu#MENU_BASE object. Leave as nil for a root entry.
-- @param #function Function (optional) Function to call when the entry is used. Without a function, the entry is a sub menu.
-- @param ... (optional) Arguments for the Function, comma separated. nil and false values are kept. GROUP and CLIENT are appended when the entry is pushed to a client.
-- @return #CLIENTMENU Entry
function CLIENTMENUMANAGER:NewEntry(Text,Parent,Function,...)
  self:T(self.lid.."NewEntry "..(Text or "None"))
  local entry = CLIENTMENU:NewEntry(nil,Text,Parent,Function,unpack(arg,1,arg.n))
  self:_RegisterEntry(entry)
  return entry
end

--- [Internal] Register a generic entry in the reference tree.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The generic entry.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:_RegisterEntry(Entry)
  self.entrycount = self.entrycount + 1
  -- Root entries have no CLIENTMENU parent (no parent at all, or a MENU_BASE parent).
  if not (Entry.Parent and Entry.Parent.ClassName == "CLIENTMENU") then
    self.rootentries[self.entrycount] = Entry
  end
  local depth = #Entry.path
  if not self.menutree[depth] then self.menutree[depth] = {} end
  table.insert(self.menutree[depth],Entry.UUID)
  self.flattree[Entry.UUID] = Entry
  return self
end

--- [Internal] Resolve the parent of a generic entry for a player's menu tree.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The generic entry.
-- @param #string PlayerName The player name.
-- @return #CLIENTMENU Parent (client entry, generic entry or MENU_BASE), or nil for root entries.
function CLIENTMENUMANAGER:_GetClientParent(Entry, PlayerName)
  local parent = Entry.Parent
  if parent and parent.UUID then
    parent = self.playertree[PlayerName][parent.UUID] or self.flattree[parent.UUID] or parent
  end
  return parent
end

--- [Internal] Create the client entry of a generic entry for a client.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The generic entry.
-- @param Wrapper.Client#CLIENT Client The client.
-- @param #string PlayerName The player name.
-- @return #CLIENTMENU Client entry
function CLIENTMENUMANAGER:_CreateClientEntry(Entry, Client, PlayerName)
  local parent = self:_GetClientParent(Entry, PlayerName)
  local centry = CLIENTMENU:NewEntry(Client,Entry.name,parent,Entry.Function,unpack(Entry.Functionargs,1,Entry.Functionargs.n))
  centry.Once = Entry.Once
  centry:SetController(self)
  self.playertree[PlayerName][Entry.UUID] = centry
  return centry
end

--- [Internal] Check if a player still sits in an alive client of a group of the set.
-- @param #CLIENTMENUMANAGER self
-- @param #string PlayerName The player name.
-- @param #string GroupName The group name.
-- @return #boolean InGroup
function CLIENTMENUMANAGER:_IsPlayerInGroup(PlayerName, GroupName)
  for _,_client in pairs(self.clientset.Set) do
    local client = _client -- Wrapper.Client#CLIENT
    if client and client:IsAlive() and (client:GetPlayerName() or "none") == PlayerName and client:GetGroup():GetName() == GroupName then
      return true
    end
  end
  return false
end

--- [Internal] Claim the F10 menu of the client's group for a player. DCS menus are group menus, so only one player per group gets the menu built.
-- @param #CLIENTMENUMANAGER self
-- @param Wrapper.Client#CLIENT Client The client.
-- @param #string PlayerName The player name.
-- @return #boolean Claimed If false, another player of the group already has the menu.
function CLIENTMENUMANAGER:_ClaimGroup(Client, PlayerName)
  local groupname = Client:GetGroup():GetName()
  local owner = self.groupowner[groupname]
  if owner and owner ~= PlayerName then
    if self:_IsPlayerInGroup(owner, groupname) then
      if not self.warnedgroups[groupname] then
        self.warnedgroups[groupname] = true
        self:E(self.lid..string.format("Group %s has several players, the F10 menu is shared and only built for %s. Use one player slot per group.", groupname, owner))
      end
      return false
    end
    -- The previous owner left the group without a leave event, remove the menu
    self:_ResetMenuForPlayer(owner)
  end
  self.groupowner[groupname] = PlayerName
  return true
end

--- [Internal] An entry with "Once" set has been used - remove it for all clients and from the reference tree.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU ClientEntry The client entry which has been used.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:_RemoveOnceEntry(ClientEntry)
  self:T(self.lid.."_RemoveOnceEntry")
  local generic = self.flattree[ClientEntry.UUID]
  if generic then
    self:DeleteF10Entry(generic)
    self:DeleteGenericEntry(generic)
  end
  -- in case the client is not part of the set (any more)
  if ClientEntry.active then
    ClientEntry:Clear()
  end
  return self
end

--- Check matching entry in the generic structure by UUID.
-- @param #CLIENTMENUMANAGER self
-- @param #string UUID UUID of the menu entry.
-- @return #boolean Exists
function CLIENTMENUMANAGER:EntryUUIDExists(UUID)
  local exists = self.flattree[UUID] and true or false
  return exists
end

--- Find matching entry in the generic structure by UUID.
-- @param #CLIENTMENUMANAGER self
-- @param #string UUID UUID of the menu entry.
-- @return #CLIENTMENU Entry The #CLIENTMENU object found or nil.
function CLIENTMENUMANAGER:FindEntryByUUID(UUID)
  self:T(self.lid.."FindEntryByUUID "..(UUID or "None"))
  if UUID == nil then return nil end
  -- flattree is keyed by UUID
  return self.flattree[UUID]
end

--- [Internal] Check if a UUID is the given parent UUID itself or one of its descendants.
-- UUIDs are menu paths joined by ";", so a plain substring search would also match siblings sharing a prefix (e.g. "Menu;CAS" and "Menu;CAS Enhanced").
-- @param #CLIENTMENUMANAGER self
-- @param #string UUID UUID to check.
-- @param #string ParentUUID UUID of the parent entry.
-- @return #boolean IsSelfOrDescendant
function CLIENTMENUMANAGER:_IsSelfOrDescendant(UUID, ParentUUID)
  if UUID == nil or ParentUUID == nil then return false end
  return UUID == ParentUUID or string.sub(UUID, 1, #ParentUUID + 1) == ParentUUID..";"
end

--- Find matching entries in the generic structure by the menu text.
-- @param #CLIENTMENUMANAGER self
-- @param #string Text Text or partial text of the menu entry to find (plain text, no pattern).
-- @param #CLIENTMENU Parent (Optional) Only find entries under this parent entry. The parent itself is included if its text matches.
-- @return #table Table of matching UUIDs of #CLIENTMENU objects
-- @return #table Table of matching #CLIENTMENU objects
-- @return #number Number of matches
function CLIENTMENUMANAGER:FindUUIDsByText(Text,Parent)
  self:T(self.lid.."FindUUIDsByText "..(Text or "None"))
  local matches = {}
  local entries = {}
  local n = 0
  for _uuid,_entry in pairs(self.flattree) do
    local Entry = _entry -- #CLIENTMENU
    if Parent then
      if Entry and string.find(Entry.name,Text,1,true) and self:_IsSelfOrDescendant(Entry.UUID,Parent.UUID) then
        table.insert(matches,_uuid)
        table.insert(entries,Entry )
        n=n+1
      end
    else
      if Entry and string.find(Entry.name,Text,1,true) then
        table.insert(matches,_uuid)
        table.insert(entries,Entry )
        n=n+1
      end
    end
  end
  return matches, entries, n
end

--- Find matching entries in the generic structure by the menu text.
-- @param #CLIENTMENUMANAGER self
-- @param #string Text Text or partial text of the F10 menu entry (plain text, no pattern).
-- @param #CLIENTMENU Parent (Optional) Only find entries under this parent entry. The parent itself is included if its text matches.
-- @return #table Table of matching #CLIENTMENU objects.
-- @return #number Number of matches
function CLIENTMENUMANAGER:FindEntriesByText(Text,Parent)
  self:T(self.lid.."FindEntriesByText "..(Text or "None"))
  local matches, objects, number = self:FindUUIDsByText(Text, Parent)
  return objects, number
end

--- Find all entries under a parent in the generic structure. The parent itself is included.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Parent Find entries under this parent entry.
-- @return #table Table of matching UUIDs of #CLIENTMENU objects
-- @return #table Table of matching #CLIENTMENU objects
-- @return #number Number of matches
function CLIENTMENUMANAGER:FindUUIDsByParent(Parent)
  self:T(self.lid.."FindUUIDsByParent")
  local matches = {}
  local entries = {}
  local n = 0
  for _uuid,_entry in pairs(self.flattree) do
    local Entry = _entry -- #CLIENTMENU
    if Parent then
      if Entry and self:_IsSelfOrDescendant(Entry.UUID,Parent.UUID) then
        table.insert(matches,_uuid)
        table.insert(entries,Entry )
        n=n+1
      end
    end
  end
  return matches, entries, n
end

--- Find all entries in the generic structure under a parent. The parent itself is included.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Parent Find entries under this parent entry.
-- @return #table Table of matching #CLIENTMENU objects.
-- @return #number Number of matches
function CLIENTMENUMANAGER:FindEntriesByParent(Parent)
  self:T(self.lid.."FindEntriesByParent")
  local matches, objects, number = self:FindUUIDsByParent(Parent)
  return objects, number
end

--- Replace an entry in the reference tree with a new label and UUID. Use the returned entry for later changes.
-- The replacement keeps the callback, arguments and once setting and is appended under the same parent. Any descendants are removed from the reference tree.
-- With a client, its F10 menu is updated immediately and other clients pick up the replacement at their next @{#CLIENTMENUMANAGER.Propagate}().
-- Without a client, all installed copies of the old entry are removed and the replacement is pushed to the alive clients in the set.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The menu entry.
-- @param #string Text New Text of the F10 menu entry.
-- @param Wrapper.Client#CLIENT Client (optional) The client for whom to alter the F10 entry, if nil done for all clients.
-- @return #CLIENTMENUMANAGER self
-- @return #CLIENTMENU The new entry replacing `Entry`.
function CLIENTMENUMANAGER:ChangeEntryText(Entry, Text, Client)
  self:T(self.lid.."ChangeEntryText "..(Text or "None"))
  self:DeleteF10Entry(Entry,Client)
  self:DeleteGenericEntry(Entry)
  local args = Entry.Functionargs or {}
  local newentry = self:NewEntry(Text,Entry.Parent,Entry.Function,unpack(args,1,args.n or #args))
  newentry.Once = Entry.Once
  self:AddEntry(newentry,Client)
  return self, newentry
end

--- Rebuild the managed F10 menus from the reference tree for the alive clients in the set or for the specified alive client.
-- Parents are created before their children and siblings are created in registration order. Each group receives one shared menu.
-- @param #CLIENTMENUMANAGER self
-- @param Wrapper.Client#CLIENT Client (optional) If given, propagate only for this client.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:Propagate(Client)
  self:T(self.lid.."Propagate")
  --self:I(UTILS.PrintTableToLog(Client,1))
  local knownunits = {} -- track so we can ID multi seated
  local Set = self.clientset.Set
  if Client then
    Set = {Client}
  end
  self:ResetMenu(Client)
  -- Build level by level, so parents exist before their children. The levels can have gaps (e.g. below a MENU_BASE parent),
  -- hence neither pairs() (order) nor # (border) are used for the levels.
  local maxlevel = table.maxn(self.menutree)
  for _,_client in pairs(Set) do
    local client = _client -- Wrapper.Client#CLIENT
    if client and client:IsAlive() then
      local playerunit = client:GetName()
      local playername = client:GetPlayerName() or "none"
      if knownunits[playerunit] then
        -- group menus are shared, menu for this unit is already built - skip this one, but not the remaining clients
        self:I("Player in multi seat unit: "..playername)
      elseif self:_ClaimGroup(client, playername) then
        knownunits[playerunit] = true
        if not self.playertree[playername] then
          self.playertree[playername] = {}
        end
        for level=1,maxlevel do
          local branch = self.menutree[level]
          if branch then
            self:T("Building branch:" .. level)
            for _,leaf in ipairs(branch) do
              self:T("Building leaf:" .. leaf)
              local entry = self.flattree[leaf]
              if entry then
                self:T("Found generic entry:" .. entry.UUID)
                self:_CreateClientEntry(entry, client, playername)
              else
                self:T("NO generic entry for:" .. leaf)
              end
            end
          end
        end
      end
    end
  end
  return self
end

--- Push a single generic entry to the alive clients in the set or to the specified alive client.
-- A parent entry must already be present in the target F10 menu. A standalone template created with
-- `CLIENTMENU:NewEntry(nil, ...)` is also registered in the reference tree.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The generic entry to add.
-- @param Wrapper.Client#CLIENT Client (optional) If given, make this change only for this client.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:AddEntry(Entry,Client)
  self:T(self.lid.."AddEntry")
  if not Entry then
    self:T("NO generic entry given")
    return self
  end
  -- Register stand-alone generic entries in the reference tree
  if Entry.Generic and not self.flattree[Entry.UUID] then
    self:_RegisterEntry(Entry)
  end
  local Set = self.clientset.Set
  local knownunits = {}
  if Client then
    Set = {Client}
  end
  for _,_client in pairs(Set) do
    local client = _client -- Wrapper.Client#CLIENT
    if client and client:IsAlive() then
      local playername = client:GetPlayerName() or "none"
      local unitname = client:GetName()
      if knownunits[unitname] then
        -- group menus are shared - skip this one, but not the remaining clients
        self:I("Player in multi seat unit: "..playername)
      elseif self:_ClaimGroup(client, playername) then
        knownunits[unitname] = true
        self:T("Adding generic entry:" .. Entry.UUID)
        if not self.playertree[playername] then
          self.playertree[playername] = {}
        end
        self:_CreateClientEntry(Entry, client, playername)
      end
    end
  end
  return self
end

--- Remove the managed F10 menu for the specified alive client or for the alive clients in the set.
-- Also removes installed roots that have already been deleted from the reference tree. The reference tree is retained for later rebuilds.
-- @param #CLIENTMENUMANAGER self
-- @param Wrapper.Client#CLIENT Client (optional) If given, remove only for this client.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:ResetMenu(Client)
  self:T(self.lid.."ResetMenu")
  local Set = self.clientset.Set
  if Client then
    Set = {Client}
  end
  for _,_client in pairs(Set) do
    if _client and _client:IsAlive() then
      self:_ResetMenuForPlayer(_client:GetPlayerName() or "none")
    end
  end
  return self
end

--- Remove all installed F10 entries managed by this instance, including entries for clients who have left the set.
-- Also clear the reference tree.
-- @param #CLIENTMENUMANAGER self
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:ResetMenuComplete()
  self:T(self.lid.."ResetMenuComplete")
  -- Remove all installed menus, also of clients which are no longer in the set.
  for _playername,_ in pairs(self.playertree) do
    self:_ResetMenuForPlayer(_playername)
  end
  self.playertree = {}
  self.groupowner = {}
  self.warnedgroups = {}
  self.rootentries = {}
  self.menutree = {}
  self.flattree = {}
  return self
end

--- [Internal] Remove the menu of a player, e.g. when leaving the unit. Works without an alive client.
-- @param #CLIENTMENUMANAGER self
-- @param #string PlayerName The player name.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:_ResetMenuForPlayer(PlayerName)
  self:T(self.lid.."_ResetMenuForPlayer "..tostring(PlayerName))
  local tree = PlayerName and self.playertree[PlayerName]
  if tree then
    -- Remove the installed root entries (no client parent), their sub entries go with them.
    for _,_centry in pairs(tree) do
      local parent = _centry.Parent
      if not (parent and parent.ClassName == "CLIENTMENU" and not parent.Generic) then
        _centry:Clear()
      end
    end
    self.playertree[PlayerName] = nil
  end
  -- Release the group(s) of this player
  for _groupname,_owner in pairs(self.groupowner) do
    if _owner == PlayerName then
      self.groupowner[_groupname] = nil
    end
  end
  return self
end

--- Remove the entry and its descendants. Without a client, remove all installed copies and the reference branch.
-- This includes copies for clients who have left the set. With a client, remove only its F10 copy and retain the reference branch for later rebuilds.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry to remove
-- @param Wrapper.Client#CLIENT Client (optional) If given, make this change only for this client's F10 menu.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:DeleteEntry(Entry,Client)
  self:T(self.lid.."DeleteEntry")
  self:DeleteF10Entry(Entry,Client)
  if not Client then
    self:DeleteGenericEntry(Entry)
  end
  return self
end

--- Remove the descendants of the given entry and keep the entry itself. Without a client, remove the descendants from
-- all installed copies and from the reference tree, including installed copies for clients who have left the set.
-- With a client, remove only the descendants in its F10 menu and retain the reference tree for later rebuilds.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry where to start. This entry stays.
-- @param Wrapper.Client#CLIENT Client (optional) If given, make this change only for this client's F10 menu.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:RemoveSubEntries(Entry,Client)
  self:T(self.lid.."RemoveSubEntries")
  self:RemoveF10SubEntries(Entry,Client)
  if not Client then
    self:RemoveGenericSubEntries(Entry)
  end
  return self
end

--- [Internal] Remove a client entry and its sub entries from the F10 menu of a player and forget them.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The (generic) entry to remove.
-- @param #string PlayerName The player name.
-- @param #boolean KeepEntry If true, only remove the entries below `Entry`.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:_DeleteF10EntryForPlayer(Entry, PlayerName, KeepEntry)
  local tree = PlayerName and self.playertree[PlayerName]
  if tree then
    local centry = tree[Entry.UUID] -- #CLIENTMENU
    if centry then
      if KeepEntry then
        centry:RemoveSubEntries()
      else
        centry:Clear()
      end
    end
    -- forget the client entries of this branch
    for _uuid,_ in pairs(tree) do
      if self:_IsSelfOrDescendant(_uuid, Entry.UUID) and not (KeepEntry and _uuid == Entry.UUID) then
        tree[_uuid] = nil
      end
    end
  end
  return self
end

--- Remove the entry and all entries below the given entry from the clients' F10 menus. The generic tree is not changed.
-- Without a client, this is done for all clients the entry is installed for, also for clients which are no longer in the set.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry to remove
-- @param Wrapper.Client#CLIENT Client (optional) If given, make this change only for this client.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:DeleteF10Entry(Entry,Client)
  self:T(self.lid.."DeleteF10Entry")
  if Client then
    if Client:IsAlive() then
      self:_DeleteF10EntryForPlayer(Entry, Client:GetPlayerName() or "none")
    end
  else
    -- All installed menus, also of clients which are no longer in the set.
    for _playername,_ in pairs(self.playertree) do
      self:_DeleteF10EntryForPlayer(Entry, _playername)
    end
  end
  return self
end

--- Remove the entry and all entries below the given entry from the generic tree. Clients' F10 menus are not changed.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry to remove
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:DeleteGenericEntry(Entry)
  self:T(self.lid.."DeleteGenericEntry")
  local uuid = Entry.UUID
  -- Remove backwards without leaving gaps, so new entries are appended and the creation order is kept.
  for _,branch in pairs(self.menutree) do
    for _id = #branch, 1, -1 do
      local _uuid = branch[_id]
      if self:_IsSelfOrDescendant(_uuid,uuid) then
        table.remove(branch,_id)
        self.flattree[_uuid] = nil
      end
    end
  end
  -- Unlink
  for _key,_entry in pairs(self.rootentries) do
    if _entry == Entry then
      self.rootentries[_key] = nil
    end
  end
  if Entry.Parent and Entry.Parent.ClassName == "CLIENTMENU" then
    Entry.Parent:RemoveChild(Entry)
  end
  return self
end

--- Remove all entries below the given entry from the generic tree. Clients' F10 menus are not changed.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry where to start. This entry stays.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:RemoveGenericSubEntries(Entry)
  self:T(self.lid.."RemoveGenericSubEntries")
  local uuid = Entry.UUID
  for _,branch in pairs(self.menutree) do
    for _id = #branch, 1, -1 do
      local _uuid = branch[_id]
      if _uuid ~= uuid and self:_IsSelfOrDescendant(_uuid,uuid) then
        table.remove(branch,_id)
        self.flattree[_uuid] = nil
      end
    end
  end
  Entry.Children = {}
  return self
end

--- Remove all entries below the given entry from the clients' F10 menus. The generic tree is not changed.
-- Without a client, this is done for all clients the entry is installed for, also for clients which are no longer in the set.
-- @param #CLIENTMENUMANAGER self
-- @param #CLIENTMENU Entry The entry where to start. This entry stays.
-- @param Wrapper.Client#CLIENT Client (optional) If given, make this change only for this client.
-- @return #CLIENTMENUMANAGER self
function CLIENTMENUMANAGER:RemoveF10SubEntries(Entry,Client)
  self:T(self.lid.."RemoveF10SubEntries")
  if Client then
    if Client:IsAlive() then
      self:_DeleteF10EntryForPlayer(Entry, Client:GetPlayerName() or "none", true)
    end
  else
    -- All installed menus, also of clients which are no longer in the set.
    for _playername,_ in pairs(self.playertree) do
      self:_DeleteF10EntryForPlayer(Entry, _playername, true)
    end
  end
  return self
end

----------------------------------------------------------------------------------------------------------------
--
-- End ClientMenu
--
----------------------------------------------------------------------------------------------------------------
