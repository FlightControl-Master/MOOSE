--- **Core** - Manage hierarchical menu structures and commands for players within a mission.
--
-- ===
--
-- ## Features:
--
--   * Setup mission sub menus.
--   * Setup mission command menus.
--   * Setup coalition sub menus.
--   * Setup coalition command menus.
--   * Setup group sub menus.
--   * Setup group command menus.
--   * Manage menu creation intelligently, avoid double menu creation.
--   * Only create or delete menus when required, and keep existing menus persistent.
--   * Update menu structures.
--   * Refresh menu structures intelligently, based on a time stamp of updates.
--     - Delete obsolete menus.
--     - Create new one where required.
--     - Don't touch the existing ones.
--   * Provide a variable amount of parameters to menus.
--   * Update the parameters and the receiving methods, without updating the menu within DCS!
--   * Provide a great performance boost in menu management.
--   * Provide a great tool to manage menus in your code.
--
-- DCS Menus can be managed using the MENU classes.
-- The advantage of using MENU classes is that it hides the complexity of dealing with menu management in more advanced scenarios where you need to
-- set menus and later remove them, and later set them again. You'll find while using use normal DCS scripting functions, that setting and removing
-- menus is not a easy feat if you have complex menu hierarchies defined.
-- Using the MOOSE menu classes, the removal and refreshing of menus are nicely being handled within these classes, and becomes much more easy.
-- On top, MOOSE implements **variable parameter** passing for command menus.
--
-- There are basically two different MENU class types that you need to use:
--
-- ### To manage **main menus**, the classes begin with **MENU_**:
--
--   * @{Core.Menu#MENU_MISSION}: Manages main menus for whole mission file.
--   * @{Core.Menu#MENU_COALITION}: Manages main menus for whole coalition.
--   * @{Core.Menu#MENU_GROUP}: Manages main menus for GROUPs.
--
-- ### To manage **command menus**, which are menus that allow the player to issue **functions**, the classes begin with **MENU_COMMAND_**:
--
--   * @{Core.Menu#MENU_MISSION_COMMAND}: Manages command menus for whole mission file.
--   * @{Core.Menu#MENU_COALITION_COMMAND}: Manages command menus for whole coalition.
--   * @{Core.Menu#MENU_GROUP_COMMAND}: Manages command menus for GROUPs.
--
-- ===
--
-- ### [Demo Missions](https://github.com/FlightControl-Master/MOOSE_Demos/tree/master/Core/Menu)
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions:
--
-- ===
--
-- @module Core.Menu
-- @image Core_Menu.JPG

MENU_INDEX = {}
MENU_INDEX.MenuMission = {}
MENU_INDEX.MenuMission.Menus = {}
MENU_INDEX.Coalition = {}
MENU_INDEX.Coalition[coalition.side.BLUE] = {}
MENU_INDEX.Coalition[coalition.side.BLUE].Menus = {}
MENU_INDEX.Coalition[coalition.side.RED] = {}
MENU_INDEX.Coalition[coalition.side.RED].Menus = {}
MENU_INDEX.Group = {}

function MENU_INDEX:ParentPath( ParentMenu, MenuText )
  local Path = ParentMenu and "@" .. table.concat( ParentMenu.MenuPath or {}, "@" ) or ""
  if ParentMenu then
    if ParentMenu:IsInstanceOf( "MENU_GROUP" ) or ParentMenu:IsInstanceOf( "MENU_GROUP_COMMAND" ) then
      local GroupName = ParentMenu.Group:GetName()
      if not self.Group[GroupName].Menus[Path] then
        BASE:E( { Path = Path, GroupName = GroupName } )
        error( "Parent path not found in menu index for group menu" )
        return nil
      end
    elseif ParentMenu:IsInstanceOf( "MENU_COALITION" ) or ParentMenu:IsInstanceOf( "MENU_COALITION_COMMAND" ) then
      local Coalition = ParentMenu.Coalition
      if not self.Coalition[Coalition].Menus[Path] then
        BASE:E( { Path = Path, Coalition = Coalition } )
        error( "Parent path not found in menu index for coalition menu" )
        return nil
      end
    elseif ParentMenu:IsInstanceOf( "MENU_MISSION" ) or ParentMenu:IsInstanceOf( "MENU_MISSION_COMMAND" ) then
      if not self.MenuMission.Menus[Path] then
        BASE:E( { Path = Path } )
        error( "Parent path not found in menu index for mission menu" )
        return nil
      end
    end
  end

  Path = Path .. "@" .. MenuText
  return Path
end

function MENU_INDEX:PrepareMission()
    self.MenuMission.Menus = self.MenuMission.Menus or {}
end

function MENU_INDEX:PrepareCoalition( CoalitionSide )
    self.Coalition[CoalitionSide] = self.Coalition[CoalitionSide] or {}
    self.Coalition[CoalitionSide].Menus = self.Coalition[CoalitionSide].Menus or {}
end

--- Prepares the menu index of a group. The index is kept by group name, also when the group is not alive.
-- If a group with the same name now has another DCS group ID, for example after a respawn, the menus of the group
-- are moved from the old ID to the new one. The menu objects stay valid.
-- @param #MENU_INDEX self
-- @param Wrapper.Group#GROUP Group
-- @return #boolean True if the menus were moved to a new group ID, i.e. all set menus of the group were just added again.
function MENU_INDEX:PrepareGroup( Group )
  if Group then
    local GroupName = Group:GetName()
    self.Group[GroupName] = self.Group[GroupName] or {}
    local GroupIndex = self.Group[GroupName]
    GroupIndex.Menus = GroupIndex.Menus or {}

    local GroupID = Group:IsAlive() ~= nil and Group:GetID() or nil
    if GroupID and GroupID ~= GroupIndex.GroupID then
      local OldGroupID = GroupIndex.GroupID
      GroupIndex.GroupID = GroupID
      if OldGroupID then
        self:_MoveGroupMenus( GroupIndex, GroupID )
        return true
      end
    end
  end
  return false
end

--- [Internal] Moves the menus of a group index to a new DCS group ID.
-- @param #MENU_INDEX self
-- @param #table GroupIndex The menu index of the group.
-- @param #number GroupID The new DCS group ID.
function MENU_INDEX:_MoveGroupMenus( GroupIndex, GroupID )

  -- Remove the top level items from the old group ID. DCS removes their sub menus with them.
  for Path, Menu in pairs( GroupIndex.Menus ) do
    if not Menu.ParentMenu and Menu.MenuPath then
      missionCommands.removeItemForGroup( Menu.GroupID, Menu.MenuPath )
    end
  end

  for Path, Menu in pairs( GroupIndex.Menus ) do
    Menu.GroupID = GroupID
  end

  -- Add the menus again for the new group ID. The top level menus refresh their sub menus.
  -- Delayed menus that were not set yet stay unset, see MENU_GROUP_DELAYED:Refresh.
  for Path, Menu in pairs( GroupIndex.Menus ) do
    if not Menu.ParentMenu then
      Menu:Refresh()
    end
  end
end

function MENU_INDEX:HasMissionMenu( Path )
  return self.MenuMission.Menus[Path]
end

function MENU_INDEX:SetMissionMenu( Path, Menu )
  self.MenuMission.Menus[Path] = Menu
end

function MENU_INDEX:ClearMissionMenu( Path )
  self.MenuMission.Menus[Path] = nil
end

function MENU_INDEX:HasCoalitionMenu( Coalition, Path )
  return self.Coalition[Coalition].Menus[Path]
end

function MENU_INDEX:SetCoalitionMenu( Coalition, Path, Menu )
  self.Coalition[Coalition].Menus[Path] = Menu
end

function MENU_INDEX:ClearCoalitionMenu( Coalition, Path )
  self.Coalition[Coalition].Menus[Path] = nil
end

--- Returns the menu of a group with the given path. The group does not need to be alive.
-- @param #MENU_INDEX self
-- @param Wrapper.Group#GROUP Group
-- @param #string Path
-- @return #MENU_BASE The menu or nil.
function MENU_INDEX:HasGroupMenu( Group, Path )
  if Group then
    local MenuGroupName = Group:GetName()
    if self.Group[MenuGroupName] and self.Group[MenuGroupName].Menus and self.Group[MenuGroupName].Menus[Path] then
      return self.Group[MenuGroupName].Menus[Path]
    end
  end
  return nil
end

function MENU_INDEX:SetGroupMenu( Group, Path, Menu )
  local MenuGroupName = Group:GetName()
  --Group:F({MenuGroupName=MenuGroupName,Path=Path})
  self.Group[MenuGroupName].Menus[Path] = Menu
end

function MENU_INDEX:ClearGroupMenu( Group, Path )
  local MenuGroupName = Group:GetName()
  self.Group[MenuGroupName].Menus[Path] = nil
end

--- Refreshes the mission and coalition menus and the menus of a group.
-- Only the top level menus are refreshed here. They refresh their sub menus themselves.
-- @param #MENU_INDEX self
-- @param Wrapper.Group#GROUP Group The group whose menus are refreshed.
-- @return #MENU_INDEX self
function MENU_INDEX:Refresh( Group )

  local function RefreshTopMenus( Menus )
    for MenuID, Menu in pairs( Menus or {} ) do
      if not Menu.ParentMenu then
        Menu:Refresh()
      end
    end
  end

  RefreshTopMenus( self.MenuMission.Menus )
  RefreshTopMenus( self.Coalition[coalition.side.BLUE].Menus )
  RefreshTopMenus( self.Coalition[coalition.side.RED].Menus )

  -- A move to a new group ID has just added the group menus again.
  local Moved = self:PrepareGroup( Group )
  local GroupMenus = self.Group[Group:GetName()]
  if GroupMenus and not Moved then
    RefreshTopMenus( GroupMenus.Menus )
  end

  return self
end

do -- MENU_BASE
    ---
  -- @type MENU_BASE
  -- @extends Core.Base#BASE
  --- Defines the main MENU class where other MENU classes are derived from.
  -- This is an abstract class, so don't use it.
  -- @field #MENU_BASE
  MENU_BASE = {
    ClassName = "MENU_BASE",
    MenuPath = nil,
    MenuText = "",
    MenuParentPath = nil,
  }

  --- Constructor
  -- @param #MENU_BASE self
  -- @param #string MenuText The text of the menu.
  -- @param #MENU_BASE ParentMenu (Optional) The parent menu.
  -- @return #MENU_BASE
  function MENU_BASE:New( MenuText, ParentMenu )

    local MenuParentPath = {}
    if ParentMenu ~= nil then
      MenuParentPath = ParentMenu.MenuPath
    end
    local self = BASE:Inherit( self, BASE:New() )

    self.MenuPath = nil
    self.MenuText = MenuText
    self.ParentMenu = ParentMenu
    self.MenuParentPath = MenuParentPath
    self.Path = ( self.ParentMenu and "@" .. table.concat( self.MenuParentPath or {}, "@" ) or "" ) .. "@" .. self.MenuText
    self.Menus = {}
    self.MenuCount = 0
    self.MenuStamp = timer.getTime()
    self.MenuRemoveParent = false

    if self.ParentMenu then
      self.ParentMenu.Menus = self.ParentMenu.Menus or {}
      self.ParentMenu.Menus[MenuText] = self
    end

    return self
  end
  
  function MENU_BASE:SetParentMenu( MenuText, Menu )
    if self.ParentMenu then
      self.ParentMenu.Menus = self.ParentMenu.Menus or {}
      self.ParentMenu.Menus[MenuText] = Menu
      self.ParentMenu.MenuCount = self.ParentMenu.MenuCount + 1
    end
  end
  function MENU_BASE:ClearParentMenu( MenuText )
    if self.ParentMenu and self.ParentMenu.Menus[MenuText] then
      self.ParentMenu.Menus[MenuText] = nil
      self.ParentMenu.MenuCount = self.ParentMenu.MenuCount - 1
      if self.ParentMenu.MenuCount == 0 then
        --self.ParentMenu:Remove()
      end
    end
  end
  --- Sets a @{Menu} to remove automatically the parent menu when the menu removed is the last child menu of that parent @{Menu}.
  -- **Note:** This option is currently stored but has no effect. The parent menu is not removed automatically.
  -- @param #MENU_BASE self
  -- @param #boolean RemoveParent If true, the parent menu is automatically removed when this menu is the last child menu of that parent @{Menu}.
  -- @return #MENU_BASE
  function MENU_BASE:SetRemoveParent( RemoveParent )
    --self:F( { RemoveParent } )
    self.MenuRemoveParent = RemoveParent
    return self
  end

  --- Gets a @{Menu} from a parent @{Menu}
  -- @param #MENU_BASE self
  -- @param #string MenuText The text of the child menu.
  -- @return #MENU_BASE
  function MENU_BASE:GetMenu( MenuText )
    return self.Menus[MenuText]
  end

  --- Sets a menu stamp for later prevention of menu removal.
  -- A `Remove( MenuStamp )` call keeps the menus with this stamp and removes the others.
  -- @param #MENU_BASE self
  -- @param #number MenuStamp The menu stamp, typically the time when the menu structure was built.
  -- @return #MENU_BASE
  function MENU_BASE:SetStamp( MenuStamp )
    self.MenuStamp = MenuStamp
    return self
  end


  --- Gets the menu stamp, which prevents the menu removal with this stamp.
  -- @param #MENU_BASE self
  -- @return #number The menu stamp set by @{#MENU_BASE.SetStamp} or @{#MENU_BASE.SetTime}, by default the creation time.
  function MENU_BASE:GetStamp()
    return self.MenuStamp
  end


  --- Sets a time stamp for later prevention of menu removal. Same as @{#MENU_BASE.SetStamp}.
  -- @param #MENU_BASE self
  -- @param #number MenuStamp The menu stamp, typically the time when the menu structure was built.
  -- @return #MENU_BASE
  function MENU_BASE:SetTime( MenuStamp )
    self.MenuStamp = MenuStamp
    return self
  end

  --- Sets a tag for later selection of menu removal. A `Remove( MenuStamp, MenuTag )` call only removes menus with this tag.
  -- @{#MENU_GROUP.RefreshAndOrderByTag} also uses a numerical tag to order the sub menus.
  -- @param #MENU_BASE self
  -- @param #string MenuTag A Tag or Key that will filter only menu items set with this key.
  -- @return #MENU_BASE
  function MENU_BASE:SetTag( MenuTag )
    self.MenuTag = MenuTag
    return self
  end

end
do 
  ---
  -- MENU_COMMAND_BASE
  -- @type MENU_COMMAND_BASE
  -- @field #function MenuCallHandler
  -- @extends Core.Menu#MENU_BASE

  --- Defines the main MENU class where other MENU COMMAND_
  -- classes are derived from, in order to set commands.
  --
  -- @field #MENU_COMMAND_BASE
  MENU_COMMAND_BASE = {
    ClassName = "MENU_COMMAND_BASE",
    CommandMenuFunction = nil,
    CommandMenuArgument = nil,
    MenuCallHandler = nil,
  }

  --- Constructor
  -- @param #MENU_COMMAND_BASE self
  -- @param #string MenuText The text of the menu.
  -- @param #MENU_BASE ParentMenu (Optional) The parent menu.
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @param #table CommandMenuArguments The arguments passed to the function.
  -- @return #MENU_COMMAND_BASE
  function MENU_COMMAND_BASE:New( MenuText, ParentMenu, CommandMenuFunction, CommandMenuArguments )

    local self = BASE:Inherit( self, MENU_BASE:New( MenuText, ParentMenu ) ) -- #MENU_COMMAND_BASE

    self:SetCommandMenuFunction( CommandMenuFunction )
    self:SetCommandMenuArguments( CommandMenuArguments )
    self.MenuCallHandler = self:_NewCallHandler()

    return self
  end

  --- [Internal] Creates the function that DCS calls when the menu item is selected.
  -- The derived classes call this method again on their final instance, so that the function and arguments
  -- set later with @{#MENU_COMMAND_BASE.SetCommandMenuFunction} and @{#MENU_COMMAND_BASE.SetCommandMenuArguments} are used.
  -- @param #MENU_COMMAND_BASE self
  -- @return #function The call handler.
  function MENU_COMMAND_BASE:_NewCallHandler()

    -- When a menu function goes into error, DCS displays an obscure menu message.
    -- This error handler catches the menu error and displays the full call stack.
    local function ErrorHandler( errmsg )
      env.info( "MOOSE error in MENU COMMAND function: " .. tostring( errmsg ) )
      if BASE.Debug ~= nil then
        env.info( BASE.Debug.traceback() )
      end
      return errmsg
    end

    local Menu = self
    return function()
      local function MenuFunction()
        local Arguments = Menu.CommandMenuArguments or {}
        return Menu.CommandMenuFunction( unpack( Arguments, 1, Arguments.n or #Arguments ) )
      end
      xpcall( MenuFunction, ErrorHandler )
    end
  end

  --- This sets the new command function of a menu,
  -- so that if a menu is regenerated, or if command function changes,
  -- that the function set for the menu is loosely coupled with the menu itself!!!
  -- If the function changes, no new menu needs to be generated if the menu text is the same!!!
  -- @param #MENU_COMMAND_BASE self
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @return #MENU_COMMAND_BASE
  function MENU_COMMAND_BASE:SetCommandMenuFunction( CommandMenuFunction )
    self.CommandMenuFunction = CommandMenuFunction
    return self
  end
  --- This sets the new command arguments of a menu,
  -- so that if a menu is regenerated, or if command arguments change,
  -- that the arguments set for the menu are loosely coupled with the menu itself!!!
  -- If the arguments change, no new menu needs to be generated if the menu text is the same!!!
  -- @param #MENU_COMMAND_BASE self
  -- @param #table CommandMenuArguments The arguments passed to the function.
  -- @return #MENU_COMMAND_BASE
  function MENU_COMMAND_BASE:SetCommandMenuArguments( CommandMenuArguments )
    self.CommandMenuArguments = CommandMenuArguments
    return self
  end
end

do 
  ---
  -- MENU_MISSION
  -- @type MENU_MISSION
  -- @extends Core.Menu#MENU_BASE
  --- Manages the main menus for a complete mission.
  --
  -- You can add menus with the @{#MENU_MISSION.New} method, which constructs a MENU_MISSION object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_MISSION.Remove}.
  -- @field #MENU_MISSION
  MENU_MISSION = {
    ClassName = "MENU_MISSION",
  }

  --- MENU_MISSION constructor. Creates a new MENU_MISSION object and creates the menu for a complete mission file.
  -- @param #MENU_MISSION self
  -- @param #string MenuText The text for the menu.
  -- @param #table ParentMenu The parent menu. This parameter can be ignored if you want the menu to be located at the parent menu of DCS world (under F10 other).
  -- @return #MENU_MISSION
  function MENU_MISSION:New( MenuText, ParentMenu )

    MENU_INDEX:PrepareMission()
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local MissionMenu = MENU_INDEX:HasMissionMenu( Path )
    if MissionMenu then
      return MissionMenu
    else
      local self = BASE:Inherit( self, MENU_BASE:New( MenuText, ParentMenu ) )
      MENU_INDEX:SetMissionMenu( Path, self )

      self.MenuPath = missionCommands.addSubMenu( self.MenuText, self.MenuParentPath )
      self:SetParentMenu( self.MenuText, self )
      return self
    end

  end

  --- Refreshes a radio item for a mission and its sub menus.
  -- @param #MENU_MISSION self
  -- @return #MENU_MISSION
  function MENU_MISSION:Refresh()
    do
      missionCommands.removeItem( self.MenuPath )
      self.MenuPath = missionCommands.addSubMenu( self.MenuText, self.MenuParentPath )

      -- DCS removed the sub menus together with this menu.
      for MenuText, Menu in pairs( self.Menus or {} ) do
        Menu:Refresh()
      end
    end
    return self
  end

  --- Removes the sub menus recursively of this MENU_MISSION. Note that the main menu is kept!
  -- @param #MENU_MISSION self
  -- @param #number MenuStamp (Optional) Sub menus with this time stamp are kept.
  -- @param #string MenuTag (Optional) Only sub menus with this tag are removed.
  -- @return #MENU_MISSION
  function MENU_MISSION:RemoveSubMenus( MenuStamp, MenuTag )

    for MenuID, Menu in pairs( self.Menus or {} ) do
      Menu:Remove( MenuStamp, MenuTag )
    end

  end

  --- Removes the main menu and the sub menus recursively of this MENU_MISSION.
  -- @param #MENU_MISSION self
  -- @param #number MenuStamp (Optional) The menu is kept if it has this time stamp. Sub menus with this stamp are kept as well, and so is the menu as long as it has sub menus.
  -- @param #string MenuTag (Optional) The menu is only removed if it has this tag. The same applies to the sub menus.
  -- @return #nil The menu was removed, or #MENU_MISSION self if it was kept.
  function MENU_MISSION:Remove( MenuStamp, MenuTag )

    MENU_INDEX:PrepareMission()
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local MissionMenu = MENU_INDEX:HasMissionMenu( Path )
    if MissionMenu == self then
      self:RemoveSubMenus( MenuStamp, MenuTag )

      -- DCS removes the sub menus together with this menu. Keep it while the stamp or tag keeps sub menus.
      local SubMenusKept = ( MenuStamp ~= nil or MenuTag ~= nil ) and next( self.Menus or {} ) ~= nil
      if ( not MenuStamp or self.MenuStamp ~= MenuStamp ) and not SubMenusKept then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          self:F( { Text = self.MenuText, Path = self.MenuPath } )
          if self.MenuPath ~= nil then
            missionCommands.removeItem( self.MenuPath )
          end
          MENU_INDEX:ClearMissionMenu( self.Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_MISSION", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText } )
    end

    return self
  end

end
do -- MENU_MISSION_COMMAND

  --- @type MENU_MISSION_COMMAND
  -- @extends Core.Menu#MENU_COMMAND_BASE

  --- Manages the command menus for a complete mission, which allow players to execute functions during mission execution.
  --
  -- You can add menus with the @{#MENU_MISSION_COMMAND.New} method, which constructs a MENU_MISSION_COMMAND object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_MISSION_COMMAND.Remove}.
  --
  -- @field #MENU_MISSION_COMMAND
  MENU_MISSION_COMMAND = {
    ClassName = "MENU_MISSION_COMMAND",
  }

  --- MENU_MISSION_COMMAND constructor. Creates a new radio command item for a complete mission file, which can invoke a function with parameters.
  -- @param #MENU_MISSION_COMMAND self
  -- @param #string MenuText The text for the menu.
  -- @param Core.Menu#MENU_MISSION ParentMenu The parent menu.
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #MENU_MISSION_COMMAND self
  function MENU_MISSION_COMMAND:New( MenuText, ParentMenu, CommandMenuFunction, ... )

    MENU_INDEX:PrepareMission()
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local MissionMenu = MENU_INDEX:HasMissionMenu( Path )
    if MissionMenu then
      MissionMenu:SetCommandMenuFunction( CommandMenuFunction )
      MissionMenu:SetCommandMenuArguments( arg )
      return MissionMenu
    else
      local self = BASE:Inherit( self, MENU_COMMAND_BASE:New( MenuText, ParentMenu, CommandMenuFunction, arg ) )
      self.MenuCallHandler = self:_NewCallHandler()
      MENU_INDEX:SetMissionMenu( Path, self )

      self.MenuPath = missionCommands.addCommand( MenuText, self.MenuParentPath, self.MenuCallHandler )
      self:SetParentMenu( self.MenuText, self )
      return self
    end
  end
  --- Refreshes a radio item for a mission
  -- @param #MENU_MISSION_COMMAND self
  -- @return #MENU_MISSION_COMMAND
  function MENU_MISSION_COMMAND:Refresh()
    do
      missionCommands.removeItem( self.MenuPath )
      self.MenuPath = missionCommands.addCommand( self.MenuText, self.MenuParentPath, self.MenuCallHandler )
    end
    return self
  end

  --- Removes a radio command item for a mission.
  -- @param #MENU_MISSION_COMMAND self
  -- @param #number MenuStamp (Optional) The item is kept if it has this time stamp.
  -- @param #string MenuTag (Optional) The item is only removed if it has this tag.
  -- @return #nil
  function MENU_MISSION_COMMAND:Remove( MenuStamp, MenuTag )

    MENU_INDEX:PrepareMission()
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local MissionMenu = MENU_INDEX:HasMissionMenu( Path )
    if MissionMenu == self then
      if not MenuStamp or self.MenuStamp ~= MenuStamp then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          self:F( { Text = self.MenuText, Path = self.MenuPath } )
          if self.MenuPath ~= nil then
            missionCommands.removeItem( self.MenuPath )
          end
          MENU_INDEX:ClearMissionMenu( self.Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_MISSION_COMMAND", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText } )
    end

    return self
  end
end
do 
  --- MENU_COALITION
  -- @type MENU_COALITION
  -- @extends Core.Menu#MENU_BASE

  --- Manages the main menus for DCS.coalition.
  --
  -- You can add menus with the @{#MENU_COALITION.New} method, which constructs a MENU_COALITION object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_COALITION.Remove}.
  --
  --
  -- @usage
  --  -- This demo creates a menu structure for the planes within the red coalition.
  --  -- To test, join the planes, then look at the other radio menus (Option F10).
  --  -- Then switch planes and check if the menu is still there.
  --
  --  local Plane1 = CLIENT:FindByName( "Plane 1" )
  --  local Plane2 = CLIENT:FindByName( "Plane 2" )
  --
  --
  --  -- This would create a menu for the red coalition under the main DCS "Others" menu.
  --  local MenuCoalitionRed = MENU_COALITION:New( coalition.side.RED, "Manage Menus" )
  --
  --
  --  local function ShowStatus( StatusText, Coalition )
  --
  --    MESSAGE:New( Coalition, 15 ):ToRed()
  --    Plane1:Message( StatusText, 15 )
  --    Plane2:Message( StatusText, 15 )
  --  end
  --
  --  local MenuStatus -- Menu#MENU_COALITION
  --  local MenuStatusShow -- Menu#MENU_COALITION_COMMAND
  --
  --  local function RemoveStatusMenu()
  --    MenuStatus:Remove()
  --  end
  --
  --  local function AddStatusMenu()
  --
  --    -- This would create a menu for the red coalition under the MenuCoalitionRed menu object.
  --    MenuStatus = MENU_COALITION:New( coalition.side.RED, "Status for Planes" )
  --    MenuStatusShow = MENU_COALITION_COMMAND:New( coalition.side.RED, "Show Status", MenuStatus, ShowStatus, "Status of planes is ok!", "Message to Red Coalition" )
  --  end
  --
  --  local MenuAdd = MENU_COALITION_COMMAND:New( coalition.side.RED, "Add Status Menu", MenuCoalitionRed, AddStatusMenu )
  --  local MenuRemove = MENU_COALITION_COMMAND:New( coalition.side.RED, "Remove Status Menu", MenuCoalitionRed, RemoveStatusMenu )
  --
  --  @field #MENU_COALITION
  MENU_COALITION = {
    ClassName = "MENU_COALITION"
  }

  --- MENU_COALITION constructor. Creates a new MENU_COALITION object and creates the menu for a complete coalition.
  -- @param #MENU_COALITION self
  -- @param DCS#coalition.side Coalition The coalition owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param #table ParentMenu The parent menu. This parameter can be ignored if you want the menu to be located at the parent menu of DCS world (under F10 other).
  -- @return #MENU_COALITION self
  function MENU_COALITION:New( Coalition, MenuText, ParentMenu )
    MENU_INDEX:PrepareCoalition( Coalition )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local CoalitionMenu = MENU_INDEX:HasCoalitionMenu( Coalition, Path )
    if CoalitionMenu then
      return CoalitionMenu
    else
      local self = BASE:Inherit( self, MENU_BASE:New( MenuText, ParentMenu ) )
      MENU_INDEX:SetCoalitionMenu( Coalition, Path, self )

      self.Coalition = Coalition

      self.MenuPath = missionCommands.addSubMenuForCoalition( Coalition, MenuText, self.MenuParentPath )
      self:SetParentMenu( self.MenuText, self )
      return self
    end
  end
  --- Refreshes a radio item for a coalition and its sub menus.
  -- @param #MENU_COALITION self
  -- @return #MENU_COALITION
  function MENU_COALITION:Refresh()
    do
      missionCommands.removeItemForCoalition( self.Coalition, self.MenuPath )
      self.MenuPath = missionCommands.addSubMenuForCoalition( self.Coalition, self.MenuText, self.MenuParentPath )

      -- DCS removed the sub menus together with this menu.
      for MenuText, Menu in pairs( self.Menus or {} ) do
        Menu:Refresh()
      end
    end
    return self
  end

  --- Removes the sub menus recursively of this MENU_COALITION. Note that the main menu is kept!
  -- @param #MENU_COALITION self
  -- @param #number MenuStamp (Optional) Sub menus with this time stamp are kept.
  -- @param #string MenuTag (Optional) Only sub menus with this tag are removed.
  -- @return #MENU_COALITION
  function MENU_COALITION:RemoveSubMenus( MenuStamp, MenuTag )

    for MenuID, Menu in pairs( self.Menus or {} ) do
      Menu:Remove( MenuStamp, MenuTag )
    end

  end

  --- Removes the main menu and the sub menus recursively of this MENU_COALITION.
  -- @param #MENU_COALITION self
  -- @param #number MenuStamp (Optional) The menu is kept if it has this time stamp. Sub menus with this stamp are kept as well, and so is the menu as long as it has sub menus.
  -- @param #string MenuTag (Optional) The menu is only removed if it has this tag. The same applies to the sub menus.
  -- @return #nil The menu was removed, or #MENU_COALITION self if it was kept.
  function MENU_COALITION:Remove( MenuStamp, MenuTag )

    MENU_INDEX:PrepareCoalition( self.Coalition )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local CoalitionMenu = MENU_INDEX:HasCoalitionMenu( self.Coalition, Path )
    if CoalitionMenu == self then
      self:RemoveSubMenus( MenuStamp, MenuTag )

      -- DCS removes the sub menus together with this menu. Keep it while the stamp or tag keeps sub menus.
      local SubMenusKept = ( MenuStamp ~= nil or MenuTag ~= nil ) and next( self.Menus or {} ) ~= nil
      if ( not MenuStamp or self.MenuStamp ~= MenuStamp ) and not SubMenusKept then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          self:F( { Coalition = self.Coalition, Text = self.MenuText, Path = self.MenuPath } )
          if self.MenuPath ~= nil then
            missionCommands.removeItemForCoalition( self.Coalition, self.MenuPath )
          end
          MENU_INDEX:ClearCoalitionMenu( self.Coalition, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_COALITION", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Coalition = self.Coalition } )
    end

    return self
  end
end
do 

  --- MENU_COALITION_COMMAND
  -- @type MENU_COALITION_COMMAND
  -- @extends Core.Menu#MENU_COMMAND_BASE

  --- Manages the command menus for coalitions, which allow players to execute functions during mission execution.
  --
  -- You can add menus with the @{#MENU_COALITION_COMMAND.New} method, which constructs a MENU_COALITION_COMMAND object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_COALITION_COMMAND.Remove}.
  --
  -- @field #MENU_COALITION_COMMAND
  MENU_COALITION_COMMAND = {
    ClassName = "MENU_COALITION_COMMAND"
  }

  --- MENU_COALITION_COMMAND constructor. Creates a new radio command item for a coalition, which can invoke a function with parameters.
  -- @param #MENU_COALITION_COMMAND self
  -- @param DCS#coalition.side Coalition The coalition owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param Core.Menu#MENU_COALITION ParentMenu The parent menu.
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #MENU_COALITION_COMMAND
  function MENU_COALITION_COMMAND:New( Coalition, MenuText, ParentMenu, CommandMenuFunction, ... )

    MENU_INDEX:PrepareCoalition( Coalition )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local CoalitionMenu = MENU_INDEX:HasCoalitionMenu( Coalition, Path )
    if CoalitionMenu then
      CoalitionMenu:SetCommandMenuFunction( CommandMenuFunction )
      CoalitionMenu:SetCommandMenuArguments( arg )
      return CoalitionMenu
    else

      local self = BASE:Inherit( self, MENU_COMMAND_BASE:New( MenuText, ParentMenu, CommandMenuFunction, arg ) )
      self.MenuCallHandler = self:_NewCallHandler()
      MENU_INDEX:SetCoalitionMenu( Coalition, Path, self )

      self.Coalition = Coalition
      self.MenuPath = missionCommands.addCommandForCoalition( self.Coalition, MenuText, self.MenuParentPath, self.MenuCallHandler )
      self:SetParentMenu( self.MenuText, self )
      return self
    end
  end
  --- Refreshes a radio item for a coalition
  -- @param #MENU_COALITION_COMMAND self
  -- @return #MENU_COALITION_COMMAND
  function MENU_COALITION_COMMAND:Refresh()
    do
      missionCommands.removeItemForCoalition( self.Coalition, self.MenuPath )
      self.MenuPath = missionCommands.addCommandForCoalition( self.Coalition, self.MenuText, self.MenuParentPath, self.MenuCallHandler )
    end

    return self
  end

  --- Removes a radio command item for a coalition.
  -- @param #MENU_COALITION_COMMAND self
  -- @param #number MenuStamp (Optional) The item is kept if it has this time stamp.
  -- @param #string MenuTag (Optional) The item is only removed if it has this tag.
  -- @return #nil The item was removed, or #MENU_COALITION_COMMAND self if it was kept.
  function MENU_COALITION_COMMAND:Remove( MenuStamp, MenuTag )

    MENU_INDEX:PrepareCoalition( self.Coalition )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local CoalitionMenu = MENU_INDEX:HasCoalitionMenu( self.Coalition, Path )
    if CoalitionMenu == self then
      if not MenuStamp or self.MenuStamp ~= MenuStamp then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          self:F( { Coalition = self.Coalition, Text = self.MenuText, Path = self.MenuPath } )
          if self.MenuPath ~= nil then
            missionCommands.removeItemForCoalition( self.Coalition, self.MenuPath )
          end
          MENU_INDEX:ClearCoalitionMenu( self.Coalition, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_COALITION_COMMAND", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Coalition = self.Coalition } )
    end

    return self
  end
end

--- MENU_GROUP
do
  -- This local variable is used to cache the menus registered under groups.
  -- Menus don't disappear when groups for players are destroyed and restarted.
  -- So every menu for a client created must be tracked so that program logic accidentally does not create.
  -- the same menus twice during initialization logic.
  -- These menu classes are handling this logic with this variable.
  
  local _MENUGROUPS = {}
  
  ---
  -- @type MENU_GROUP
  -- @extends Core.Menu#MENU_BASE


  --- Manages the main menus for @{Wrapper.Group}s.
  --
  -- You can add menus with the @{#MENU_GROUP.New} method, which constructs a MENU_GROUP object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_GROUP.Remove}.
  --
  -- @usage
  --  -- This demo creates a menu structure for the two groups of planes.
  --  -- Each group will receive a different menu structure.
  --  -- To test, join the planes, then look at the other radio menus (Option F10).
  --  -- Then switch planes and check if the menu is still there.
  --  -- And play with the Add and Remove menu options.
  --
  --  -- Note that in multi player, this will only work after the DCS groups bug is solved.
  --
  --  local function ShowStatus( PlaneGroup, StatusText, Coalition )
  --
  --    MESSAGE:New( Coalition, 15 ):ToRed()
  --    PlaneGroup:Message( StatusText, 15 )
  --  end
  --
  --  local MenuStatus = {}
  --
  --  local function RemoveStatusMenu( MenuGroup )
  --    local MenuGroupName = MenuGroup:GetName()
  --    MenuStatus[MenuGroupName]:Remove()
  --  end
  --
  --  -- @param Wrapper.Group#GROUP MenuGroup
  --  local function AddStatusMenu( MenuGroup )
  --    local MenuGroupName = MenuGroup:GetName()
  --    -- This would create a menu for the red coalition under the MenuCoalitionRed menu object.
  --    MenuStatus[MenuGroupName] = MENU_GROUP:New( MenuGroup, "Status for Planes" )
  --    MENU_GROUP_COMMAND:New( MenuGroup, "Show Status", MenuStatus[MenuGroupName], ShowStatus, MenuGroup, "Status of planes is ok!", "Message to Red Coalition" )
  --  end
  --
  --  SCHEDULER:New( nil,
  --    function()
  --      local PlaneGroup = GROUP:FindByName( "Plane 1" )
  --      if PlaneGroup and PlaneGroup:IsAlive() then
  --        local MenuManage = MENU_GROUP:New( PlaneGroup, "Manage Menus" )
  --        MENU_GROUP_COMMAND:New( PlaneGroup, "Add Status Menu Plane 1", MenuManage, AddStatusMenu, PlaneGroup )
  --        MENU_GROUP_COMMAND:New( PlaneGroup, "Remove Status Menu Plane 1", MenuManage, RemoveStatusMenu, PlaneGroup )
  --      end
  --    end, {}, 10, 10 )
  --
  --  SCHEDULER:New( nil,
  --    function()
  --      local PlaneGroup = GROUP:FindByName( "Plane 2" )
  --      if PlaneGroup and PlaneGroup:IsAlive() then
  --        local MenuManage = MENU_GROUP:New( PlaneGroup, "Manage Menus" )
  --        MENU_GROUP_COMMAND:New( PlaneGroup, "Add Status Menu Plane 2", MenuManage, AddStatusMenu, PlaneGroup )
  --        MENU_GROUP_COMMAND:New( PlaneGroup, "Remove Status Menu Plane 2", MenuManage, RemoveStatusMenu, PlaneGroup )
  --      end
  --    end, {}, 10, 10 )
  --
  -- @field #MENU_GROUP
  MENU_GROUP = {
    ClassName = "MENU_GROUP"
  }

  --- MENU_GROUP constructor. Creates a new radio menu item for a group.
  -- @param #MENU_GROUP self
  -- @param Wrapper.Group#GROUP Group The Group owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param #table ParentMenu The parent menu.
  -- @return #MENU_GROUP self, or nil if the group does not exist.
  function MENU_GROUP:New( Group, MenuText, ParentMenu )

    MENU_INDEX:PrepareGroup( Group )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( Group, Path )
    if GroupMenu then
      return GroupMenu
    else
      -- A menu needs the ID of an existing DCS group.
      if not Group or Group:IsAlive() == nil then
        BASE:E( { "Cannot create MENU_GROUP for a group that does not exist", Group = Group and Group:GetName(), MenuText = MenuText } )
        return nil
      end

      self = BASE:Inherit( self, MENU_BASE:New( MenuText, ParentMenu ) )
      MENU_INDEX:SetGroupMenu( Group, Path, self )
      self.Group = Group
      self.GroupID = Group:GetID()
      self.MenuPath = missionCommands.addSubMenuForGroup( self.GroupID, MenuText, self.MenuParentPath )

      self:SetParentMenu( self.MenuText, self )
      return self
    end

  end

  --- Refreshes a new radio item for a group and submenus.
  -- After @{#MENU_GROUP.RefreshAndOrderByTag} was used once, the sub menus are always ordered by their tag.
  -- @param #MENU_GROUP self
  -- @return #MENU_GROUP
  function MENU_GROUP:Refresh()
    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    -- A move to a new ID has just added all set menus of the group again.
    if MENU_INDEX:PrepareGroup( self.Group ) then
      return self
    end

    do
      missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
      missionCommands.addSubMenuForGroup( self.GroupID, self.MenuText, self.MenuParentPath )

      for _, Menu in ipairs( self:_GetSubMenus() ) do
        Menu:Refresh()
      end
    end

    return self
  end

  --- Refreshes a new radio item for a group and submenus, ordering by (numerical) MenuTag.
  -- Sub menus with a numerical tag come first in ascending order of the tag. Sub menus without a numerical tag follow.
  -- Sub menus with the same tag, or without a numerical tag, are ordered by their menu text.
  -- The menu keeps this order for later refreshes, also when the group gets a new ID.
  -- @param #MENU_GROUP self
  -- @return #MENU_GROUP
  function MENU_GROUP:RefreshAndOrderByTag()
    self.MenuOrderByTag = true
    return self:Refresh()
  end

  --- [Internal] Returns the sub menus in the order they are added to the radio menu.
  -- @param #MENU_GROUP self
  -- @return #table The sub menus, ordered by tag if @{#MENU_GROUP.RefreshAndOrderByTag} was used.
  function MENU_GROUP:_GetSubMenus()

    local MenuTable = {}
    for MenuText, Menu in pairs( self.Menus or {} ) do
      MenuTable[#MenuTable + 1] = Menu
    end

    if self.MenuOrderByTag then

      -- Strict order as required by table.sort.
      local function SortByTag( Menu1, Menu2 )
        local Tag1 = type( Menu1.MenuTag ) == "number" and Menu1.MenuTag or nil
        local Tag2 = type( Menu2.MenuTag ) == "number" and Menu2.MenuTag or nil
        if Tag1 and Tag2 and Tag1 ~= Tag2 then
          return Tag1 < Tag2
        elseif ( Tag1 == nil ) ~= ( Tag2 == nil ) then
          return Tag1 ~= nil
        end
        return tostring( Menu1.MenuText ) < tostring( Menu2.MenuText )
      end
      table.sort( MenuTable, SortByTag )

    end

    return MenuTable
  end

  --- Removes the sub menus recursively of this MENU_GROUP.
  -- @param #MENU_GROUP self
  -- @param #number MenuStamp (Optional) Sub menus with this time stamp are kept.
  -- @param #string MenuTag (Optional) Only sub menus with this tag are removed.
  -- @return #MENU_GROUP self
  function MENU_GROUP:RemoveSubMenus( MenuStamp, MenuTag )
    for MenuText, Menu in pairs( self.Menus or {} ) do
      Menu:Remove( MenuStamp, MenuTag )
    end

  end

  --- Removes the main menu and sub menus recursively of this MENU_GROUP.
  -- @param #MENU_GROUP self
  -- @param #number MenuStamp (Optional) The menu is kept if it has this time stamp. Sub menus with this stamp are kept as well, and so is the menu as long as it has sub menus.
  -- @param #string MenuTag (Optional) The menu is only removed if it has this tag. The same applies to the sub menus.
  -- @return #nil
  function MENU_GROUP:Remove( MenuStamp, MenuTag )
    MENU_INDEX:PrepareGroup( self.Group )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( self.Group, Path )
    if GroupMenu == self then
      self:RemoveSubMenus( MenuStamp, MenuTag )

      -- DCS removes the sub menus together with this menu. Keep it while the stamp or tag keeps sub menus.
      local SubMenusKept = ( MenuStamp ~= nil or MenuTag ~= nil ) and next( self.Menus or {} ) ~= nil
      if ( not MenuStamp or self.MenuStamp ~= MenuStamp ) and not SubMenusKept then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          if self.MenuPath ~= nil then
            self:F( { Group = self.GroupID, Text = self.MenuText, Path = self.MenuPath } )
            missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
          end
          MENU_INDEX:ClearGroupMenu( self.Group, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_GROUP", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Group = self.Group } )
      return nil
    end

    return self
  end
  
  ---
  -- @type MENU_GROUP_COMMAND
  -- @extends Core.Menu#MENU_COMMAND_BASE

  --- The @{Core.Menu#MENU_GROUP_COMMAND} class manages the command menus for groups, which allow players to execute functions during mission execution.
  -- You can add menus with the @{#MENU_GROUP_COMMAND.New} method, which constructs a MENU_GROUP_COMMAND object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_GROUP_COMMAND.Remove}.
  --
  -- @field #MENU_GROUP_COMMAND
  MENU_GROUP_COMMAND = {
    ClassName = "MENU_GROUP_COMMAND"
  }

  --- Creates a new radio command item for a group
  -- @param #MENU_GROUP_COMMAND self
  -- @param Wrapper.Group#GROUP Group The Group owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param #MENU_BASE ParentMenu (Optional) The parent menu.
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #MENU_GROUP_COMMAND, or nil if the group does not exist.
  function MENU_GROUP_COMMAND:New( Group, MenuText, ParentMenu, CommandMenuFunction, ... )
    MENU_INDEX:PrepareGroup( Group )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( Group, Path )
    if GroupMenu then
      GroupMenu:SetCommandMenuFunction( CommandMenuFunction )
      GroupMenu:SetCommandMenuArguments( arg )
      return GroupMenu
    else
      -- A menu needs the ID of an existing DCS group.
      if not Group or Group:IsAlive() == nil then
        BASE:E( { "Cannot create MENU_GROUP_COMMAND for a group that does not exist", Group = Group and Group:GetName(), MenuText = MenuText } )
        return nil
      end

      self = BASE:Inherit( self, MENU_COMMAND_BASE:New( MenuText, ParentMenu, CommandMenuFunction, arg ) )
      self.MenuCallHandler = self:_NewCallHandler()
      MENU_INDEX:SetGroupMenu( Group, Path, self )

      self.Group = Group
      self.GroupID = Group:GetID()

      self.MenuPath = missionCommands.addCommandForGroup( self.GroupID, MenuText, self.MenuParentPath, self.MenuCallHandler )

      self:SetParentMenu( self.MenuText, self )
      return self
    end
  end
  --- Refreshes a radio item for a group
  -- @param #MENU_GROUP_COMMAND self
  -- @return #MENU_GROUP_COMMAND
  function MENU_GROUP_COMMAND:Refresh()
    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    -- A move to a new ID has just added all set menus of the group again.
    if MENU_INDEX:PrepareGroup( self.Group ) then
      return self
    end

    do
      missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
      missionCommands.addCommandForGroup( self.GroupID, self.MenuText, self.MenuParentPath, self.MenuCallHandler )
    end

    return self
  end

  --- Removes a menu structure for a group.
  -- @param #MENU_GROUP_COMMAND self
  -- @param #number MenuStamp (Optional) The item is kept if it has this time stamp.
  -- @param #string MenuTag (Optional) The item is only removed if it has this tag.
  -- @return #nil
  function MENU_GROUP_COMMAND:Remove( MenuStamp, MenuTag )
    MENU_INDEX:PrepareGroup( self.Group )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( self.Group, Path )
    if GroupMenu == self then
      if not MenuStamp or self.MenuStamp ~= MenuStamp then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          if self.MenuPath ~= nil then
           self:F( { Group = self.GroupID, Text = self.MenuText, Path = self.MenuPath } )
            missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
          end
          MENU_INDEX:ClearGroupMenu( self.Group, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_GROUP_COMMAND", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Group = self.Group } )
    end

    return self
  end
end
--- MENU_GROUP_DELAYED
do
  ---
  -- @type MENU_GROUP_DELAYED
  -- @extends Core.Menu#MENU_BASE


  --- The MENU_GROUP_DELAYED class manages the main menus for groups.
  -- You can add menus with the @{#MENU_GROUP_DELAYED.New} method, which constructs a MENU_GROUP_DELAYED object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_GROUP_DELAYED.Remove}.
  -- The creation of the menu item is delayed however, and must be created using the @{#MENU_GROUP_DELAYED.Set} method.
  -- This method is most of the time called after the "old" menu items have been removed from the sub menu.
  --
  --
  -- @field #MENU_GROUP_DELAYED
  MENU_GROUP_DELAYED = {
    ClassName = "MENU_GROUP_DELAYED"
  }

  --- MENU_GROUP_DELAYED constructor. Creates a new radio menu item for a group.
  -- @param #MENU_GROUP_DELAYED self
  -- @param Wrapper.Group#GROUP Group The Group owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param #table ParentMenu The parent menu.
  -- @return #MENU_GROUP_DELAYED self, or nil if the group does not exist.
  function MENU_GROUP_DELAYED:New( Group, MenuText, ParentMenu )

    MENU_INDEX:PrepareGroup( Group )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( Group, Path )
    if GroupMenu then
      return GroupMenu
    else
      -- A menu needs the ID of an existing DCS group.
      if not Group or Group:IsAlive() == nil then
        BASE:E( { "Cannot create MENU_GROUP_DELAYED for a group that does not exist", Group = Group and Group:GetName(), MenuText = MenuText } )
        return nil
      end

      self = BASE:Inherit( self, MENU_BASE:New( MenuText, ParentMenu ) )
      MENU_INDEX:SetGroupMenu( Group, Path, self )
      self.Group = Group
      self.GroupID = Group:GetID()
      if self.MenuParentPath then
        self.MenuPath = UTILS.DeepCopy( self.MenuParentPath )
      else
        self.MenuPath = {}
      end
      table.insert( self.MenuPath, self.MenuText )

      self:SetParentMenu( self.MenuText, self )
      return self
    end

  end

  --- Creates the delayed radio item for the group and its sub menus, if not done yet.
  -- @param #MENU_GROUP_DELAYED self
  function MENU_GROUP_DELAYED:Set()
    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    MENU_INDEX:PrepareGroup( self.Group )

    if not self.GroupID then return end
    do
      if not self.MenuSet then
        missionCommands.addSubMenuForGroup( self.GroupID, self.MenuText, self.MenuParentPath )
        self.MenuSet = true
      end

      for MenuText, Menu in pairs( self.Menus or {} ) do
        Menu:Set()
      end
    end
  end

  --- Refreshes the radio item for a group and its sub menus. Items that were not set yet with @{#MENU_GROUP_DELAYED.Set} stay unset.
  -- @param #MENU_GROUP_DELAYED self
  -- @return #MENU_GROUP_DELAYED
  function MENU_GROUP_DELAYED:Refresh()
    -- A delayed item that was not set yet stays unset.
    if not self.MenuSet then
      return self
    end

    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    -- A move to a new ID has just added all set menus of the group again.
    if MENU_INDEX:PrepareGroup( self.Group ) then
      return self
    end

    do
      missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
      missionCommands.addSubMenuForGroup( self.GroupID, self.MenuText, self.MenuParentPath )

      for MenuText, Menu in pairs( self.Menus or {} ) do
        Menu:Refresh()
      end
    end

    return self
  end

  --- Removes the sub menus recursively of this MENU_GROUP_DELAYED.
  -- @param #MENU_GROUP_DELAYED self
  -- @param #number MenuStamp (Optional) Sub menus with this time stamp are kept.
  -- @param #string MenuTag (Optional) Only sub menus with this tag are removed.
  -- @return #MENU_GROUP_DELAYED self
  function MENU_GROUP_DELAYED:RemoveSubMenus( MenuStamp, MenuTag )
    for MenuText, Menu in pairs( self.Menus or {} ) do
      Menu:Remove( MenuStamp, MenuTag )
    end

  end

  --- Removes the main menu and sub menus recursively of this MENU_GROUP.
  -- @param #MENU_GROUP_DELAYED self
  -- @param #number MenuStamp (Optional) The menu is kept if it has this time stamp. Sub menus with this stamp are kept as well, and so is the menu as long as it has sub menus.
  -- @param #string MenuTag (Optional) The menu is only removed if it has this tag. The same applies to the sub menus.
  -- @return #nil
  function MENU_GROUP_DELAYED:Remove( MenuStamp, MenuTag )
    MENU_INDEX:PrepareGroup( self.Group )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( self.Group, Path )
    if GroupMenu == self then
      self:RemoveSubMenus( MenuStamp, MenuTag )

      -- DCS removes the sub menus together with this menu. Keep it while the stamp or tag keeps sub menus.
      local SubMenusKept = ( MenuStamp ~= nil or MenuTag ~= nil ) and next( self.Menus or {} ) ~= nil
      if ( not MenuStamp or self.MenuStamp ~= MenuStamp ) and not SubMenusKept then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          if self.MenuPath ~= nil then
            self:F( { Group = self.GroupID, Text = self.MenuText, Path = self.MenuPath } )
            missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
          end
          MENU_INDEX:ClearGroupMenu( self.Group, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_GROUP_DELAYED", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Group = self.Group } )
      return nil
    end

    return self
  end
  
  ---
  -- @type MENU_GROUP_COMMAND_DELAYED
  -- @extends Core.Menu#MENU_COMMAND_BASE

  --- Manages the command menus for groups, which allow players to execute functions during mission execution.
  -- The creation of the menu item is delayed until @{#MENU_GROUP_COMMAND_DELAYED.Set} is called.
  --
  -- You can add menus with the @{#MENU_GROUP_COMMAND_DELAYED.New} method, which constructs a MENU_GROUP_COMMAND_DELAYED object and returns you the object reference.
  -- Using this object reference, you can then remove ALL the menus and submenus underlying automatically with @{#MENU_GROUP_COMMAND_DELAYED.Remove}.
  --
  -- @field #MENU_GROUP_COMMAND_DELAYED
  MENU_GROUP_COMMAND_DELAYED = {
    ClassName = "MENU_GROUP_COMMAND_DELAYED"
  }

  --- Creates a new radio command item for a group
  -- @param #MENU_GROUP_COMMAND_DELAYED self
  -- @param Wrapper.Group#GROUP Group The Group owning the menu.
  -- @param #string MenuText The text for the menu.
  -- @param #MENU_BASE ParentMenu (Optional) The parent menu.
  -- @param #function CommandMenuFunction The function that is called when the menu item is selected.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #MENU_GROUP_COMMAND_DELAYED, or nil if the group does not exist.
  function MENU_GROUP_COMMAND_DELAYED:New( Group, MenuText, ParentMenu, CommandMenuFunction, ... )
    MENU_INDEX:PrepareGroup( Group )
    local Path = MENU_INDEX:ParentPath( ParentMenu, MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( Group, Path )
    if GroupMenu then
      GroupMenu:SetCommandMenuFunction( CommandMenuFunction )
      GroupMenu:SetCommandMenuArguments( arg )
      return GroupMenu
    else
      -- A menu needs the ID of an existing DCS group.
      if not Group or Group:IsAlive() == nil then
        BASE:E( { "Cannot create MENU_GROUP_COMMAND_DELAYED for a group that does not exist", Group = Group and Group:GetName(), MenuText = MenuText } )
        return nil
      end

      self = BASE:Inherit( self, MENU_COMMAND_BASE:New( MenuText, ParentMenu, CommandMenuFunction, arg ) )
      self.MenuCallHandler = self:_NewCallHandler()
      MENU_INDEX:SetGroupMenu( Group, Path, self )

      self.Group = Group
      self.GroupID = Group:GetID()

      if self.MenuParentPath then
        self.MenuPath = UTILS.DeepCopy( self.MenuParentPath )
      else
        self.MenuPath = {}
      end
      table.insert( self.MenuPath, self.MenuText )

      self:SetParentMenu( self.MenuText, self )
      return self
    end
  end
  --- Creates the delayed radio command item for the group, if not done yet.
  -- @param #MENU_GROUP_COMMAND_DELAYED self
  function MENU_GROUP_COMMAND_DELAYED:Set()
    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    MENU_INDEX:PrepareGroup( self.Group )

    do
      if not self.MenuSet then
        self.MenuPath = missionCommands.addCommandForGroup( self.GroupID, self.MenuText, self.MenuParentPath, self.MenuCallHandler )
        self.MenuSet = true
      end
    end
  end

  --- Refreshes the radio command item for a group. An item that was not set yet with @{#MENU_GROUP_COMMAND_DELAYED.Set} stays unset.
  -- @param #MENU_GROUP_COMMAND_DELAYED self
  -- @return #MENU_GROUP_COMMAND_DELAYED
  function MENU_GROUP_COMMAND_DELAYED:Refresh()
    -- A delayed item that was not set yet stays unset.
    if not self.MenuSet then
      return self
    end

    -- Use the current ID of the group, which changes when a group with the same name is spawned again.
    -- A move to a new ID has just added all set menus of the group again.
    if MENU_INDEX:PrepareGroup( self.Group ) then
      return self
    end

    do
      missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
      self.MenuPath = missionCommands.addCommandForGroup( self.GroupID, self.MenuText, self.MenuParentPath, self.MenuCallHandler )
    end

    return self
  end

  --- Removes a menu structure for a group.
  -- @param #MENU_GROUP_COMMAND_DELAYED self
  -- @param #number MenuStamp (Optional) The item is kept if it has this time stamp.
  -- @param #string MenuTag (Optional) The item is only removed if it has this tag.
  -- @return #nil
  function MENU_GROUP_COMMAND_DELAYED:Remove( MenuStamp, MenuTag )
    MENU_INDEX:PrepareGroup( self.Group )
    local Path = MENU_INDEX:ParentPath( self.ParentMenu, self.MenuText )
    local GroupMenu = MENU_INDEX:HasGroupMenu( self.Group, Path )
    if GroupMenu == self then
      if not MenuStamp or self.MenuStamp ~= MenuStamp then
        if ( not MenuTag ) or ( MenuTag and self.MenuTag and MenuTag == self.MenuTag ) then
          if self.MenuPath ~= nil then
            self:F( { Group = self.GroupID, Text = self.MenuText, Path = self.MenuPath } )
            missionCommands.removeItemForGroup( self.GroupID, self.MenuPath )
          end
          MENU_INDEX:ClearGroupMenu( self.Group, Path )
          self:ClearParentMenu( self.MenuText )
          return nil
        end
      end
    else
      BASE:E( { "Cannot Remove MENU_GROUP_COMMAND_DELAYED", Path = Path, ParentMenu = self.ParentMenu, MenuText = self.MenuText, Group = self.Group } )
    end

    return self
  end
end
