--- **Core** - Define collections of objects to perform bulk actions and logically group objects.
--
-- ===
--
-- ## Features:
--
--   * Dynamically maintain collections of objects.
--   * Manually modify the collection, by adding or removing objects.
--   * Collections of different types.
--   * Validate the presence of objects in the collection.
--   * Perform bulk actions on collection.
--
-- ===
--
-- ## Managing a set
--
-- Use `Add...()` and `Remove...()` to manage entries explicitly. Use @{#SET_BASE.FilterOnce}() to apply the current criteria once.
-- This example collects groups whose names contain `Transport`.
--
--     local transports = SET_GROUP:New():FilterPrefixes("Transport"):FilterOnce()
--
-- To keep updating the set, call `FilterStart()` on the concrete class. It adds matching objects from its data source and subscribes to the events supported by that class.
-- For `SET_GROUP`, `SET_UNIT`, `SET_CLIENT` and `SET_DYNAMICCARGO`, a configured zone filter also checks membership periodically.
-- With a mission zone named `Transport Area`, check membership every 30 seconds.
--
--     local area = ZONE:FindByName("Transport Area")
--     transports:FilterZones({ area }):FilterOnce()
--     transports:FilterZoneTimer(30):FilterStart()
--
-- Call `FilterStop()` to stop active updates and keep the current members. @{#SET_BASE.FilterClear}() clears the criteria and stops the zone timer while leaving event subscriptions active.
-- Call `FilterOnce()` to apply changed criteria to the data source immediately. Call `FilterStart()` again to start periodic checks after configuring a new zone filter.
-- On filter methods that take `Clear`, passing `true` replaces the previous values of that criterion with the supplied values.
-- `SET_SCENERY:FilterOnce()` filters the entries already collected in the set. Use `SET_SCENERY:New(ZoneSet)` or `SET_SCENERY:NewFromZone(Zone)` to find scenery.
--
-- ## Custom filter conditions
--
-- `FilterFunction()` adds your own condition to a set. The function receives the object, followed by the optional arguments.
-- The object is only accepted if the function returns a value other than `false` or `nil`.
--
-- **Note:** A function that ends without a `return` returns `nil` and rejects the object. Up to MOOSE 2.9.19, `nil` accepted the object.
-- If your function only rejects some objects, finish it with `return true`. Otherwise the set stays empty.
--
--     local groups = SET_GROUP:New():FilterCoalitions("blue"):FilterFunction(
--       function(group)
--         if group:GetName() == "Exclude Me" then
--           return false
--         end
--         return true -- required, without it no group is accepted
--       end
--     ):FilterOnce()
--
-- Various types of SET_ classes are available:
--
--   * @{#SET_GROUP}: Defines a collection of @{Wrapper.Group}s filtered by filter criteria.
--   * @{#SET_UNIT}: Defines a collection of @{Wrapper.Unit}s filtered by filter criteria.
--   * @{#SET_STATIC}: Defines a collection of @{Wrapper.Static}s filtered by filter criteria.
--   * @{#SET_CLIENT}: Defines a collection of @{Wrapper.Client}s filtered by filter criteria.
--   * @{#SET_AIRBASE}: Defines a collection of @{Wrapper.Airbase}s filtered by filter criteria.
--   * @{#SET_ZONE}: Defines a collection of @{Core.Zone}s filtered by filter criteria.
--   * @{#SET_ZONE_GOAL}: Defines a collection of @{Functional.ZoneGoal#ZONE_GOAL} objects.
--   * @{#SET_OPSZONE}: Defines a collection of @{Ops.OpsZone#OPSZONE} objects.
--   * @{#SET_OPSGROUP}: Defines a collection of @{Ops.OpsGroup#OPSGROUP} objects.
--   * @{#SET_SCENERY}: Defines a collection of @{Wrapper.Scenery}s added via a filtered @{#SET_ZONE}.
--   * @{#SET_DYNAMICCARGO}: Defines a collection of @{Wrapper.DynamicCargo}s filtered by filter criteria.
--
-- These classes are derived from @{#SET_BASE}, which contains the main methods to manage the collections.
--
-- A multitude of other methods are available in the individual set classes that allow to:
--
--   * Validate the presence of objects in the SET.
--   * Trigger events when objects in the SET change a zone presence.
--
-- ## Matching names
--
-- `FilterPrefixes()` searches for a match anywhere in the name. It uses Lua patterns and escapes hyphens by default.
-- For example, `FilterPrefixes("UH-1H Al-Assad")` matches names containing that text with the default settings.
-- Use `FilterSetRegex(true):FilterPrefixes("UH-1H Al-Assad")` to treat every character in the search as literal text.
-- An already escaped hyphen `%-` is kept, so `FilterPrefixes("UH%-1H")` finds the same names as `FilterPrefixes("UH-1H")`.
-- Use `FilterSetRegex(false, false)` to leave patterns as supplied, for example when using `-` as a pattern modifier.
-- Only hyphens are escaped. Other magic characters such as `.`, `%`, `(`, `)`, `[`, `]`, `+`, `*`, `?`, `^` and `$` keep their pattern meaning.
-- For example, `FilterPrefixes("F.A")` also matches `F-A` and `FXA`. Use `FilterSetRegex(true)` to search for such characters as literal text.
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions: **funkyfranky**, **applevangelist**
--
-- ===
--
-- @module Core.Set
-- @image Core_Sets.JPG

do -- SET_BASE
  
  --- SET_BASE class.
  -- @type SET_BASE
  -- @field #table Filter Table of filters.
  -- @field #table Set Table of objects.
  -- @field #table Index Table of indices.
  -- @field #table PendingGroupChecks Schedule IDs keyed by set member, used only by SET_GROUP and SET_OPSGROUP.
  -- @field #table List Unused table.
  -- @field Core.Scheduler#SCHEDULER CallScheduler
  -- @field #SET_BASE.Filters Filter Filters
  -- @field #boolean filterNoRegex Whether name filters perform a plain-text search. Defaults to `false`.
  -- @field #boolean filterReplaceDash Whether to escape hyphens in Lua patterns. Defaults to `true`.
  -- @extends Core.Fsm#FSM

  --- The @{Core.Set#SET_BASE} class defines the core functions that define a collection of objects.
  -- @{#SET_BASE.ForEach}() and @{#SET_BASE.ForSome}() call their callbacks synchronously.
  -- The iterator receives the object first, followed by any iterator arguments.
  -- An optional condition receives its arguments first, followed by the object.
  --
  -- ## Add or remove objects from the SET
  --
  -- Some key core functions are @{Core.Set#SET_BASE.Add} and @{Core.Set#SET_BASE.Remove} to add or remove objects from the SET in your logic.
  --
  -- ## Limit the number of objects evaluated
  --
  -- @{#SET_BASE.SetSomeIteratorLimit}() sets the maximum number of objects evaluated by `ForSome()`.
  -- Objects that fail the optional condition still count toward the limit.
  --
  -- @field #SET_BASE SET_BASE
  SET_BASE = {
    ClassName = "SET_BASE",
    Filter = {},
    Set = {},
    List = {},
    Index = {},
    Database = nil,
    CallScheduler = nil,
    FilterCoalitionNumbers = {
      [coalition.side.RED+1] = "red",
      [coalition.side.BLUE+1] = "blue",
      [coalition.side.NEUTRAL+1] = "neutral",
    },
    FilterMeta = {
      Coalitions = {
        ["red"] = coalition.side.RED,
        ["blue"] = coalition.side.BLUE,
        ["neutral"] = coalition.side.NEUTRAL,
        },
      },
    filterNoRegex=false,
    filterReplaceDash=true,
  }

  --- Filters
  -- @type SET_BASE.Filter
  -- @field #table Coalition Coalitions
  -- @field #table Prefix Prefixes.

  --- Creates an empty set.
  -- @param #SET_BASE self
  -- @param #table Database (Optional) Source table keyed by object name. Supply a source table to use `FilterOnce()`.
  -- @return #SET_BASE The new set.
  -- @usage
  -- local set = SET_BASE:New()
  function SET_BASE:New(Database)

    -- Inherits from BASE
    local self = BASE:Inherit(self, FSM:New()) -- Core.Set#SET_BASE

    self.Database = Database

    self:SetStartState("Started")

    --- Added Handler OnAfter for SET_BASE
    -- @function [parent=#SET_BASE] OnAfterAdded
    -- @param #SET_BASE self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @param #string ObjectName The name of the object.
    -- @param Object The object.

    self:AddTransition("*", "Added", "*")

    --- Called when the set raises its `Removed` event.
    -- The member has already left the set. Use the object passed to the callback to access it.
    -- @function [parent=#SET_BASE] OnAfterRemoved
    -- @param #SET_BASE self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @param #string ObjectName The key of the removed member.
    -- @param Object The removed member, such as a GROUP, OPSGROUP or STATIC.

    self:AddTransition("*", "Removed", "*")

    self.YieldInterval = 10
    self.TimeInterval = 0.001

    self.Set = {}
    self.Index = {}

    self.CallScheduler = SCHEDULER:New(self)

    self:SetEventPriority(2)

    return self
  end
  
  --- Adds a custom filter condition. An object must pass all registered conditions.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- Up to MOOSE 2.9.19, `nil` accepted the object.
  -- @param #SET_BASE self
  -- @param #function ConditionFunction Receives the object followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Optional arguments passed after the object.
  -- @return #SET_BASE self
  function SET_BASE:FilterFunction(ConditionFunction, ...)
  
    local condition={}
    condition.func=ConditionFunction
    condition.arg={}
    
    if arg then
      condition.arg=arg
    end
    
    if not self.Filter.Functions then self.Filter.Functions = {} end
    table.insert(self.Filter.Functions, condition)
    
    return self
  end
    
  --- [Internal] Tests the object against all custom filter conditions.
  -- @param #SET_BASE self
  -- @param Core.Base#BASE Object The object to test.
  -- @return #boolean `true` if every condition returned a value other than `false` or `nil`.
  function SET_BASE:_EvalFilterFunctions(Object) 
    -- Every condition must return a value other than false or nil.
    for _,_condition in pairs(self.Filter.Functions or {}) do
      local condition=_condition
      -- Call function.
      if not condition.func(Object,unpack(condition.arg)) then
        return false
      end
    end  
    -- Every condition passed.
    return true
  end
  
  --- Clear the Objects in the Set.
  -- @param #SET_BASE self
  -- @param #boolean TriggerEvent If `true`, an event remove is triggered for each group that is removed from the set.
  -- @return #SET_BASE self
  function SET_BASE:Clear(TriggerEvent)

    for Name, Object in pairs(self.Set) do
      self:Remove(Name, not TriggerEvent)
    end

    return self
  end
  
  --- Builds a set of objects of same coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_BASE self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" and coalition.side.RED, coalition.side.BLUE,coalition.side.NEUTRAL
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_BASE self
  function SET_BASE:FilterCoalitions(Coalitions, Clear)
    
    if Clear or (not self.Filter.Coalitions) then
      self.Filter.Coalitions = {}
    end
    
    -- Ensure table.
    if type(Coalitions) ~= "table" then Coalitions = {Coalitions} end
    for CoalitionID, Coalition in pairs(Coalitions) do
      local coalition = Coalition
      if type(Coalition) == "number" then
        coalition = self.FilterCoalitionNumbers[Coalition+1] or "unknown"
        --self:I("Filter Coaltion for "..coalition)
      end
      self.Filter.Coalitions[coalition] = coalition
    end
    
    return self 
  end

  --- Finds an @{Core.Base#BASE} object based on the object Name.
  -- @param #SET_BASE self
  -- @param #string ObjectName
  -- @return Core.Base#BASE The Object found.
  function SET_BASE:_Find(ObjectName)

    local ObjectFound = self.Set[ObjectName]
    return ObjectFound
  end


  --- [Internal] Finds a name match using the set's pattern options.
  -- @param #SET_BASE self
  -- @param #string Name Text to search.
  -- @param #string Pattern Lua pattern or literal text to find.
  -- @param #boolean NoRegex (Optional) If `true`, search for literal text. Defaults to `self.filterNoRegex`.
  -- @param #boolean ReplaceDash (Optional) Escape hyphens when using Lua patterns. Defaults to `self.filterReplaceDash`.
  -- @return #number The starting index of the first match, or `nil` if there is no match.
  function SET_BASE:_SearchPattern(Name, Pattern, NoRegex, ReplaceDash)
    -- Use nil checks, so that an explicit false is not overridden by the set defaults.
    if NoRegex == nil then NoRegex = self.filterNoRegex end
    if ReplaceDash == nil then ReplaceDash = self.filterReplaceDash end
    if ReplaceDash==true and NoRegex ~= true then
      -- Treat hyphens in names as literal characters when using Lua patterns.
      -- Fix: a hyphen already escaped by the caller was escaped twice ("UH%-1H" became "UH%%-1H") and never matched. It is now kept as it is.
      if Pattern:find("%", 1, true) then
        Pattern=Pattern:gsub("(%%?)(.)", function(Escape, Char) if Char == "-" then return "%-" end end)
      else
        Pattern=Pattern:gsub("-", "%%-")
      end
    end
    local contain=string.find(Name, Pattern, 1, NoRegex)
    return contain
  end  
  
  --- Configures the search options for `FilterPrefixes()` and other name filters that use these options.
  -- @param #SET_BASE self
  -- @param #boolean NoRegex (Optional) If `true`, search for literal text. If omitted, keep the current setting.
  -- @param #boolean ReplaceDash (Optional) Whether to escape hyphens in Lua patterns. Defaults to `true` on each call.
  -- @return #SET_BASE self
  function SET_BASE:FilterSetRegex(NoRegex,ReplaceDash)
    if NoRegex ~= nil then self.filterNoRegex = NoRegex end
    if ReplaceDash == nil then ReplaceDash = true end
    self.filterReplaceDash = ReplaceDash
    return self
  end

  --- Gets the Set.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:GetSet()
    --self:F2()

    return self.Set or {}
  end

  --- Gets a list of the Names of the Objects in the Set.
  -- @param #SET_BASE self
  -- @return #table Table of names.
  function SET_BASE:GetSetNames() -- R2.3
    --self:F2()

    local Names = {}

    for Name, Object in pairs(self.Set) do
      table.insert(Names, Name)
    end

    return Names
  end

  --- Returns a table of the Objects in the Set.
  -- @param #SET_BASE self
  -- @return #table Table of objects.
  function SET_BASE:GetSetObjects() -- R2.3
    --self:F2()

    local Objects = {}

    for Name, Object in pairs(self.Set) do
      table.insert(Objects, Object)
    end

    return Objects
  end

  --- Removes a @{Core.Base#BASE} object from the @{Core.Set#SET_BASE} and derived classes, based on the Object Name.
  -- @param #SET_BASE self
  -- @param #string ObjectName
  -- @param #boolean NoTriggerEvent (Optional) When `true`, the :Remove() method will not trigger a **Removed** event.
  function SET_BASE:Remove(ObjectName, NoTriggerEvent)
    --self:F2({ ObjectName = ObjectName })
    
    local TriggerEvent = true
    if NoTriggerEvent then 
      TriggerEvent = false
    else
      TriggerEvent = true
    end
    
    local Object = self.Set[ObjectName]

    if Object then
    
      for Index, Key in ipairs(self.Index) do
        if Key == ObjectName then
          table.remove(self.Index, Index)
          self.Set[ObjectName] = nil
          break
        end
      end
      
      -- When NoTriggerEvent is true, then no Removed event will be triggered.
      if TriggerEvent then
        self:Removed(ObjectName, Object)
      end
    end
  end

  --- Adds a @{Core.Base#BASE} object in the @{Core.Set#SET_BASE}, using a given ObjectName as the index.
  -- @param #SET_BASE self
  -- @param #string ObjectName The name of the object.
  -- @param Core.Base#BASE Object The object itself.
  -- @return #SET_BASE self
  function SET_BASE:Add(ObjectName, Object)
  
    -- Debug info.
    --self:T2({ ObjectName = ObjectName, Object = Object })
    
    -- Error handling
    if not ObjectName or ObjectName == "" then
      self:E("SET_BASE:Add - Invalid ObjectName handed")
      self:E({ObjectName=ObjectName, Object=Object})
      return self
    end

    -- Without an object, the name would be in the index but not in the set, e.g. AddUnitsByName() with an unknown name.
    if Object == nil then
      self:E("SET_BASE:Add - No object found for name " .. tostring(ObjectName))
      return self
    end
    
    -- Ensure that the existing element is removed from the Set before a new one is inserted to the Set
    if self.Set[ObjectName] then
      self:Remove(ObjectName, true)
    end

    -- Add object to set.
    self.Set[ObjectName] = Object

    -- Add Object name to Index.
    table.insert(self.Index, ObjectName)

    -- Trigger Added event.
    self:Added(ObjectName, Object)
    
    return self
  end

  --- Adds a @{Core.Base#BASE} object in the @{Core.Set#SET_BASE}, using the Object Name as the index.
  -- @param #SET_BASE self
  -- @param Wrapper.Object#OBJECT Object
  -- @return #SET_BASE self
  function SET_BASE:AddObject(Object)
    --self:F2(Object.ObjectName)

    --self:T(Object.UnitName)
    --self:T(Object.ObjectName)
    return self:Add(Object.ObjectName, Object)

  end

  --- Sort the set by name.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:SortByName()
  
    local function sort(a, b)
      return a<b
    end
  
    table.sort(self.Index)

    return self
  end

  --- Add a SET to this set.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE SetToAdd Set to add.
  -- @return #SET_BASE self
  function SET_BASE:AddSet(SetToAdd)
    
    if not SetToAdd then return self end
    
    -- Use the names of the other set. Not every object has an ObjectName, e.g. zones.
    for ObjectName,ObjectB in pairs(SetToAdd.Set) do
      self:Add(ObjectName, ObjectB)
    end

    return self
  end

  --- [Internal] Creates a new empty set of the same class as this set, e.g. a SET_GROUP for a SET_GROUP.
  -- A SET_BASE is created, if the other set has a different class, or if the class is not available as global class table.
  -- The SET_BASE can hold objects of both sets, e.g. a SET_OPSGROUP:Add() rejects a STATIC.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE OtherSet (Optional) The other set, whose objects are added to the new set as well.
  -- @return #SET_BASE The new empty set.
  function SET_BASE:_NewSetOfSameClass(OtherSet)
    if OtherSet and OtherSet.ClassName ~= self.ClassName then
      return SET_BASE:New()
    end
    local SetClass = _G[self.ClassName]
    if type(SetClass) == "table" and type(SetClass.New) == "function" then
      return SetClass:New()
    end
    return SET_BASE:New()
  end

  --- Gets a new set containing the union of the two sets by stored name.
  -- When a name is present in both sets, the object from SetB takes precedence.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE SetB Set *B*.
  -- @return Core.Set#SET_BASE The union set, i.e. contains objects that are in set *A* **or** in set *B*. It has the class of both sets, if they have the same class, and is a SET_BASE otherwise.
  function SET_BASE:GetSetUnion(SetB)

    local union = self:_NewSetOfSameClass(SetB)

    -- Use the names of the sets. Not every object has an ObjectName, e.g. zones.
    union:AddSet(self)
    union:AddSet(SetB)

    return union
  end

  --- Gets a new set containing the entries whose stored names occur in both sets.
  -- Each entry in the result uses the object from this set.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE SetB Set other set, called *B*.
  -- @return Core.Set#SET_BASE A set of the same class as this set *A* with the objects that are included in set *A* **and** in set *B*.
  function SET_BASE:GetSetIntersection(SetB)

    local intersection=self:_NewSetOfSameClass()

    -- Check the membership by name. The filters of the sets do not tell, which objects are in the sets.
    for ObjectName,Object in pairs(self.Set) do
      if SetB.Set[ObjectName] then
        intersection:Add(ObjectName, Object)
      end
    end

    return intersection
  end

  --- Gets a new set containing the entries of SetB whose stored names are absent from this set.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE SetB Set other set, called *B*.
  -- @return Core.Set#SET_BASE A set of the same class as set *B* with the objects that are in set *B* but **not** in this set *A*.
  function SET_BASE:GetSetComplement(SetB)

    -- The complement only contains objects of set B.
    local complement = SetB:_NewSetOfSameClass()

    -- Objects of set B, which are not in this set A.
    for ObjectName,Object in pairs(SetB.Set) do
      if not self.Set[ObjectName] then
        complement:Add(ObjectName, Object)
      end
    end

    return complement
  end

  --- Merge the objects of SetB, which pass the filters of SetA, into SetA.
  -- @param #SET_BASE self
  -- @param Core.Set#SET_BASE SetA First set. The objects are added to this set.
  -- @param Core.Set#SET_BASE SetB Set to be merged into first set.
  -- @return Core.Set#SET_BASE SetA, which now also contains the objects of SetB passing the filters of SetA.
  function SET_BASE:CompareSets(SetA, SetB)

    for ObjectName, ObjectB in pairs(SetB.Set) do
      if SetA:IsIncludeObject(ObjectB) then
        SetA:Add(ObjectName, ObjectB)
      end
    end

    return SetA
  end

  --- Gets a @{Core.Base#BASE} object from the @{Core.Set#SET_BASE} and derived classes, based on the Object Name.
  -- @param #SET_BASE self
  -- @param #string ObjectName
  -- @return Core.Base#BASE
  function SET_BASE:Get(ObjectName)
    --self:F(ObjectName)

    local Object = self.Set[ObjectName]

    --self:T3({ ObjectName, Object })
    return Object
  end

  --- Gets the first object from the @{Core.Set#SET_BASE} and derived classes.
  -- @param #SET_BASE self
  -- @return Core.Base#BASE
  function SET_BASE:GetFirst()
    local ObjectName = self.Index[1]
    local FirstObject = self.Set[ObjectName]
    --self:T3({ FirstObject })
    return FirstObject
  end

  --- Gets the last object from the @{Core.Set#SET_BASE} and derived classes.
  -- @param #SET_BASE self
  -- @return Core.Base#BASE
  function SET_BASE:GetLast()
    local tablemax = table.maxn(self.Index)
    local ObjectName = self.Index[tablemax]
    local LastObject = self.Set[ObjectName]
    --self:T3({ LastObject })
    return LastObject
  end

  --- Gets a random object from the @{Core.Set#SET_BASE} and derived classes.
  -- @param #SET_BASE self
  -- @return Core.Base#BASE or nil if none found or the SET is empty!
  function SET_BASE:GetRandom()
    local tablemax = 0
    for _,_ind in pairs(self.Index) do
      tablemax = tablemax + 1
    end
    if tablemax == 0 then
      return nil
    end
    --local tablemax = table.maxn(self.Index)
    local RandomItem = self.Set[self.Index[math.random(1,tablemax)]]
    --self:T3({ RandomItem })
    return RandomItem
  end
  
  --- Gets a random object from the @{Core.Set#SET_BASE} and derived classes. A bit slower than @{#SET_BASE.GetRandom}() but tries to ensure you get an object back if the SET is not empty. 
  -- @param #SET_BASE self
  -- @return Core.Base#BASE or nil if  the SET is empty!
  function SET_BASE:GetRandomSurely()
    local tablemax = 0
    local sorted = {}
    for _,_obj in pairs(self.Set) do
      tablemax = tablemax + 1
      sorted[tablemax] = _obj
    end
    if tablemax == 0 then
      return nil
    end
    --local tablemax = table.maxn(self.Index)
    --local RandomItem = self.Set[self.Index[math.random(1,tablemax)]]
    local RandomItem = sorted[math.random(1,tablemax)]
    --self:T3({ RandomItem })
    return RandomItem
  end

  --- Retrieves the amount of objects in the @{Core.Set#SET_BASE} and derived classes.
  -- @param #SET_BASE self
  -- @return #number Count
  function SET_BASE:Count()
    return self.Index and table.maxn(self.Index) or 0
  end

  --- Copies the Filter criteria from a given Set (for rebuilding a new Set based on an existing Set).
  -- @param #SET_BASE self
  -- @param #SET_BASE BaseSet
  -- @return #SET_BASE
  function SET_BASE:SetDatabase(BaseSet)

    -- Copy the filter criteria of the BaseSet
    local OtherFilter = UTILS.DeepCopy(BaseSet.Filter)
    self.Filter = OtherFilter

    -- Now base the new Set on the BaseSet
    self.Database = BaseSet:GetSet()
    return self
  end

  --- Define the SET iterator **"limit"**.
  -- @param #SET_BASE self
  -- @param #number Limit (Optional) Defines how many objects are evaluated of the set as part of the Some iterators. The default is 1.
  -- @return #SET_BASE self
  function SET_BASE:SetSomeIteratorLimit(Limit)

    self.SomeIteratorLimit = Limit or 1

    return self
  end

  --- Get the SET iterator **"limit"**.
  -- @param #SET_BASE self
  -- @return #number Defines how many objects are evaluated of the set as part of the Some iterators.
  function SET_BASE:GetSomeIteratorLimit()

    return self.SomeIteratorLimit or self:Count()
  end
  
  --- Get max threat level of all objects in the SET.
  -- @param #SET_BASE self
  -- @return #number Max threat level found.
  function SET_BASE:GetThreatLevelMax()
    local ThreatMax = 0
    for _,_unit in pairs(self.Set or {}) do
      local unit = _unit -- Wrapper.Unit#UNIT
      local threat = unit.GetThreatLevel and unit:GetThreatLevel() or 0
      if threat > ThreatMax then
        ThreatMax = threat
      end
    end
    return ThreatMax
  end

  --- Applies the current filter criteria to the set's source table once.
  -- Adds matching source entries and removes nonmatching source entries from this set. Leaves manually added entries outside the source table alone.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:FilterOnce()
  
    --self:Clear()

    for ObjectName, Object in pairs(self.Database) do

      if self:IsIncludeObject(Object) then
        self:Add(ObjectName, Object)
      else
        self:Remove(ObjectName, true)
      end
    end

    return self
  end
  
  --- Clears all filter criteria and stops the periodic zone filter if it is running.
  -- Keeps the current set members and event subscriptions. Call `FilterOnce()` to apply the cleared criteria to the source table.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:FilterClear()
  
    -- Remove the filters completely. An empty table would still count as an active filter that matches nothing.
    for key,value in pairs(self.Filter) do
      self.Filter[key]=nil
    end

    -- Without zone filter, the continuous zone filter of an active filtering would add every database object.
    if self.ZoneTimer and self.ZoneTimer:IsRunning() then
      self.ZoneTimer:Stop()
    end

    return self
  end  

  --- Starts the filtering for the defined collection.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:_FilterStart()

    for ObjectName, Object in pairs(self.Database) do

      if self:IsIncludeObject(Object) then
        self:Add(ObjectName, Object)
      end
    end

    -- Follow alive players and clients
    -- self:HandleEvent(EVENTS.PlayerEnterUnit, self._EventOnPlayerEnterUnit)
    -- self:HandleEvent(EVENTS.PlayerLeaveUnit, self._EventOnPlayerLeaveUnit)

    return self
  end

  --- Starts the filtering of the Dead events for the collection.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:FilterDeads() -- R2.1 allow deads to be filtered to automatically handle deads in the collection.

    self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)

    return self
  end

  --- Starts the filtering of the Crash events for the collection.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:FilterCrashes() -- R2.1 allow crashes to be filtered to automatically handle crashes in the collection.

    self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)

    return self
  end

  --- Stops the filtering for the defined collection.
  -- @param #SET_BASE self
  -- @return #SET_BASE self
  function SET_BASE:FilterStop()

    self:UnHandleEvent(EVENTS.Birth)
    self:UnHandleEvent(EVENTS.Dead)
    self:UnHandleEvent(EVENTS.Crash)

    return self
  end

  --- Iterate the SET_BASE while identifying the nearest object in the set from a @{Core.Point#COORDINATE}.
  -- @param #SET_BASE self
  -- @param Core.Point#COORDINATE Coordinate A @{Core.Point#COORDINATE} object (but **not** a simple DCS#Vec2!) from where to evaluate the closest object in the set.
  -- @return Core.Base#BASE The closest object.
  -- @usage
  --          myset:FindNearestObjectFromPointVec2(ZONE:New("Test Zone"):GetCoordinate())
  function SET_BASE:FindNearestObjectFromPointVec2(Coordinate)
    --self:F2(Coordinate)

    local NearestObject = nil
    local ClosestDistance = nil

    for ObjectID, ObjectData in pairs(self.Set) do
      if NearestObject == nil then
        NearestObject = ObjectData
        ClosestDistance = Coordinate:DistanceFromPointVec2(ObjectData:GetCoordinate())
      else
        local Distance = Coordinate:DistanceFromPointVec2(ObjectData:GetCoordinate())
        if Distance < ClosestDistance then
          NearestObject = ObjectData
          ClosestDistance = Distance
        end
      end
    end

    return NearestObject
  end

  --- Events

  --- Handles the OnBirth event for the Set.
  -- @param #SET_BASE self
  -- @param Core.Event#EVENTDATA Event
  function SET_BASE:_EventOnBirth(Event)
    --self:F3({ Event })

    if Event.IniDCSUnit then
      local ObjectName, Object = self:AddInDatabase(Event)
      --self:T3(ObjectName, Object)
      if Object and self:IsIncludeObject(Object) then
        self:Add(ObjectName, Object)
        -- self:_EventOnPlayerEnterUnit(Event)
      end
    end
  end

  --- Removes an individual member by name when a subscribed loss event arrives.
  -- Group sets override this handler to check for remaining units first.
  -- @param #SET_BASE self
  -- @param Core.Event#EVENTDATA Event Loss or removal event for the initiating object.
  function SET_BASE:_EventOnDeadOrCrash(Event)
    --self:F({ Event })

    if Event.IniDCSUnit then
      local ObjectName, Object = self:FindInDatabase(Event)
      if ObjectName then
        self:Remove(ObjectName)
      end
    end
  end

  --- Removes a GROUP or OPSGROUP when @{Wrapper.Group#GROUP.HasUnits}() returns `false` for the underlying group.
  -- The check runs immediately if the initiating unit is missing or no longer exists. Otherwise, the set
  -- schedules one check per member with a delay of 0.01 seconds so that @{Wrapper.Group#GROUP.Destroy}() can finish.
  -- The delayed check skips a replacement member and checks the current DCS group in case of a respawn.
  -- @param #SET_BASE self
  -- @param Core.Event#EVENTDATA Event UnitLost, Dead, Crash or RemoveUnit event.
  -- @param #string Name Group name from the event, or `nil` if unavailable.
  -- @param Wrapper.Group#GROUP Group The underlying GROUP of the set member, or `nil` if absent.
  function SET_BASE:_CheckGroupLoss(Event, Name, Group)
    if not Group then
      return
    end

    if not Event.IniDCSUnit or not Event.IniDCSUnit:isExist() then
      if not Group:HasUnits() then
        self:Remove(Name)
      end
      return
    end

    -- MOOSE can send several unit events before destroying the group. Schedule one check per member.
    local member = self.Set[Name]
    if not self.PendingGroupChecks[member] then
      self.PendingGroupChecks[member] = self:ScheduleOnce(0.01, function()
        self.PendingGroupChecks[member] = nil

        -- A respawn may have replaced the set member or just the native group.
        if self.Set[Name] == member and not Group:HasUnits() then
          self:Remove(Name)
        end
      end)
    end
  end

  --- Cancels pending group loss checks without affecting other schedules on this set.
  -- @param #SET_BASE self
  function SET_BASE:_CancelGroupChecks()
    for member, scheduleID in pairs(self.PendingGroupChecks) do
      self:ScheduleStop(scheduleID, true)
      self.PendingGroupChecks[member] = nil
    end
  end

  --- Handles the OnPlayerEnterUnit event to fill the active players table (with the unit filter applied).
  -- @param #SET_BASE self
  -- @param Core.Event#EVENTDATA Event
  -- function SET_BASE:_EventOnPlayerEnterUnit(Event)
  --  --self:F3({ Event })
  --
  --  if Event.IniDCSUnit then
  --    local ObjectName, Object = self:AddInDatabase(Event)
  --    self:T3(ObjectName, Object)
  --    if self:IsIncludeObject(Object) then
  --      self:Add(ObjectName, Object)
  --      --self:_EventOnPlayerEnterUnit(Event)
  --    end
  --  end
  -- end

  --- Handles the OnPlayerLeaveUnit event to clean the active players table.
  -- @param #SET_BASE self
  -- @param Core.Event#EVENTDATA Event
  -- function SET_BASE:_EventOnPlayerLeaveUnit(Event)
  --  --self:F3({ Event })
  --
  --  local ObjectName = Event.IniDCSUnit
  --  if Event.IniDCSUnit then
  --    if Event.IniDCSGroup then
  --      local GroupUnits = Event.IniDCSGroup:getUnits()
  --      local PlayerCount = 0
  --      for _, DCSUnit in pairs(GroupUnits) do
  --        if DCSUnit ~= Event.IniDCSUnit then
  --          if DCSUnit:getPlayerName() ~= nil then
  --            PlayerCount = PlayerCount + 1
  --          end
  --        end
  --      end
  --      self:E(PlayerCount)
  --      if PlayerCount == 0 then
  --        self:Remove(Event.IniDCSGroupName)
  --      end
  --    end
  --  end
  -- end

  -- Iterators

  --- [Internal] Calls a condition function with its arguments followed by the object.
  -- @param #function Function The condition function.
  -- @param #table FunctionArguments (Optional) Arguments passed to the function before the object.
  -- @param Core.Base#BASE Object The object passed as last argument.
  -- @return #boolean The result of the condition function.
  local function _CallConditionFunction(Function, FunctionArguments, Object)
    local Arguments = {}
    local n = 0
    if FunctionArguments then
      n = FunctionArguments.n or #FunctionArguments
      for i = 1, n do
        Arguments[i] = FunctionArguments[i]
      end
    end
    Arguments[n + 1] = Object
    return Function(unpack(Arguments, 1, n + 1))
  end

  --- Calls an iterator synchronously for each entry passing the optional condition.
  -- @param #SET_BASE self
  -- @param #function IteratorFunction Receives the object followed by the iterator arguments.
  -- @param #table arg (Optional) Iterator arguments passed after the object.
  -- @param #table Set (Optional) Table of objects to iterate. Defaults to `self:GetSet()`.
  -- @param #function Function (Optional) Condition called with its arguments followed by the object. Only a `true` return value calls the iterator.
  -- @param #table FunctionArguments (Optional) Condition arguments passed before the object.
  -- @return #SET_BASE self
  function SET_BASE:ForEach(IteratorFunction, arg, Set, Function, FunctionArguments)
    --self:F3(arg)

    Set = Set or self:GetSet()
    arg = arg or {}

    local function CoRoutine()
      local Count = 0
      for ObjectID, ObjectData in pairs(Set) do
        local Object = ObjectData
        --self:T3(Object)
        if Function then
          if _CallConditionFunction(Function, FunctionArguments, Object) == true then
            IteratorFunction(Object, unpack(arg))
          end
        else
          IteratorFunction(Object, unpack(arg))
        end
        Count = Count + 1
        --        if Count % self.YieldInterval == 0 then
        --          coroutine.yield(false)
        --        end
      end
      return true
    end

    --  local co = coroutine.create(CoRoutine)
    local co = CoRoutine

    local function Schedule()

      --    local status, res = coroutine.resume(co)
      local status, res = co()
      --self:T3({ status, res })

      if status == false then
        error(res)
      end
      if res == false then
        return true -- resume next time the loop
      end

      return false
    end

    -- self.CallScheduler:Schedule(self, Schedule, {}, self.TimeInterval, self.TimeInterval, 0)
    Schedule()

    return self
  end

  --- Calls an iterator synchronously for matching entries up to the evaluation limit set by `SetSomeIteratorLimit()`.
  -- If no limit is set, the default is the number of objects in this set.
  -- @param #SET_BASE self
  -- @param #function IteratorFunction Receives the object followed by the iterator arguments.
  -- @param #table arg (Optional) Iterator arguments passed after the object.
  -- @param #table Set (Optional) Table of objects to iterate. Defaults to `self:GetSet()`.
  -- @param #function Function (Optional) Condition called with its arguments followed by the object. Only a `true` return value calls the iterator.
  -- @param #table FunctionArguments (Optional) Condition arguments passed before the object.
  -- @return #SET_BASE self
  function SET_BASE:ForSome(IteratorFunction, arg, Set, Function, FunctionArguments)
    --self:F3(arg)

    Set = Set or self:GetSet()
    arg = arg or {}

    local Limit = self:GetSomeIteratorLimit()

    local function CoRoutine()
      local Count = 0
      for ObjectID, ObjectData in pairs(Set) do
        local Object = ObjectData
        --self:T3(Object)
        if Function then
          if _CallConditionFunction(Function, FunctionArguments, Object) == true then
            IteratorFunction(Object, unpack(arg))
          end
        else
          IteratorFunction(Object, unpack(arg))
        end
        Count = Count + 1
        if Count >= Limit then
          break
        end
        --        if Count % self.YieldInterval == 0 then
        --          coroutine.yield(false)
        --        end
      end
      return true
    end

    --  local co = coroutine.create(CoRoutine)
    local co = CoRoutine

    local function Schedule()

      --    local status, res = coroutine.resume(co)
      local status, res = co()
      --self:T3({ status, res })

      if status == false then
        error(res)
      end
      if res == false then
        return true -- resume next time the loop
      end

      return false
    end

    -- self.CallScheduler:Schedule(self, Schedule, {}, self.TimeInterval, self.TimeInterval, 0)
    Schedule()

    return self
  end


  ----- Iterate the SET_BASE and call an iterator function for each **alive** unit, providing the Unit and optional parameters.
  -- @param #SET_BASE self
  -- @param #function IteratorFunction The function that will be called when there is an alive unit in the SET_BASE. The function needs to accept a UNIT parameter.
  ---- @return #SET_BASE self
  -- function SET_BASE:ForEachDCSUnitAlive(IteratorFunction, ...)
  --  --self:F3(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.DCSUnitsAlive)
  --
  --  return self
  -- end
  --
  ----- Iterate the SET_BASE and call an iterator function for each **alive** player, providing the Unit of the player and optional parameters.
  -- @param #SET_BASE self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_BASE. The function needs to accept a UNIT parameter.
  ---- @return #SET_BASE self
  -- function SET_BASE:ForEachPlayer(IteratorFunction, ...)
  --  --self:F3(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.PlayersAlive)
  --
  --  return self
  -- end
  --
  --
  ----- Iterate the SET_BASE and call an iterator function for each client, providing the Client to the function and optional parameters.
  -- @param #SET_BASE self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_BASE. The function needs to accept a CLIENT parameter.
  ---- @return #SET_BASE self
  -- function SET_BASE:ForEachClient(IteratorFunction, ...)
  --  --self:F3(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.Clients)
  --
  --  return self
  -- end

  --- Decides whether to include the Object.
  -- @param #SET_BASE self
  -- @param #table Object
  -- @return #SET_BASE self
  function SET_BASE:IsIncludeObject(Object)
    --self:F3(Object)

    return true
  end

  --- Decides whether an object is in the SET
  -- @param #SET_BASE self
  -- @param #table Object
  -- @return #boolean `true` if object is in set and `false` otherwise.
  function SET_BASE:IsInSet(Object)
    --self:F3(Object)
    local outcome = false
    if Object == nil then return false end
    local name = (Object ~= nil and Object.GetName) and Object:GetName() or "none"
    --self:I("SET_BASE: Objectname = "..name)
    self:ForEach(
      function(object)
        --self:I("SET_BASE: In set objectname = "..object:GetName())
        if object:GetName() == name then
          outcome = true
        end
      end
   )
    return outcome
  end
  
  --- Decides whether an object is **not** in the SET
  -- @param #SET_BASE self
  -- @param #table Object
  -- @return #boolean `true` if object is not in set and `false` otherwise.
  function SET_BASE:IsNotInSet(Object)
    --self:F3(Object)
    return not self:IsInSet(Object)
  end

  --- Gets a string with all the object names.
  -- @param #SET_BASE self
  -- @return #string A string with the names of the objects.
  function SET_BASE:GetObjectNames()
    --self:F3()

    local ObjectNames = ""
    for ObjectName, Object in pairs(self.Set) do
      ObjectNames = ObjectNames .. ObjectName .. ", "
    end

    return ObjectNames
  end
  
  --- Checks whether all or optionally any objects is inside a given zone.
  -- @param #SET_BASE self
  -- @param Core.Zone#ZONE Zone The zone.
  -- @param #boolean Any If `true`, at least one object has to be inside the zone. If `false` or `nil`, all objects need to be in the zone.
  -- @return #boolean Returns `true` if objects are in the zone and `false` otherwise. An empty set returns `false` with `Any` and `true` without.
  function SET_BASE:IsInZone(Zone, Any)
  
    for ObjectName, Object in pairs(self.Set) do
      local object=Object --Wrapper.Positionable#POSITIONABLE
      local inzone=object:IsInZone(Zone)
      if Any and inzone then
        -- We want at least one and this one is.
        return true
      elseif not Any and not inzone then
        -- We want all but this one is not.
        return false
      end
    end    
  
    -- With Any, no object is inside. Without Any, no object is outside.
    return not Any
  end  

  --- [Internal] Get the center of the bounding box of the objects in the set.
  -- @param #SET_BASE self
  -- @param #boolean AliveOnly If `true`, only alive objects are used. Otherwise all objects with a position are used.
  -- @return DCS#Vec3 Center of the bounding box or `nil` if no object has a position.
  function SET_BASE:_GetBoundingBoxCenterVec3(AliveOnly)

    local min, max = nil, nil

    for ObjectName, Object in pairs(self.Set) do
      local vec3 = nil --DCS#Vec3
      if not AliveOnly or Object:IsAlive() then
        vec3 = Object:GetVec3()
      end
      if vec3 then
        if min then
          min = { x = math.min(min.x, vec3.x), y = math.min(min.y, vec3.y), z = math.min(min.z, vec3.z) }
          max = { x = math.max(max.x, vec3.x), y = math.max(max.y, vec3.y), z = math.max(max.z, vec3.z) }
        else
          min = { x = vec3.x, y = vec3.y, z = vec3.z }
          max = { x = vec3.x, y = vec3.y, z = vec3.z }
        end
      end
    end

    if min then
      return { x = (min.x + max.x) / 2, y = (min.y + max.y) / 2, z = (min.z + max.z) / 2 }
    end

    return nil
  end

  --- Flushes the current SET_BASE contents in the log ... (for debugging reasons).
  -- @param #SET_BASE self
  -- @param Core.Base#BASE MasterObject (Optional) The master object as a reference.
  -- @return #string A string with the names of the objects.
  function SET_BASE:Flush(MasterObject)
    --self:F3()

    local ObjectNames = ""
    for ObjectName, Object in pairs(self.Set) do
      ObjectNames = ObjectNames .. ObjectName .. ", "
    end
    --self:F({ MasterObject = MasterObject and MasterObject:GetClassNameAndID(), "Objects in Set:", ObjectNames })

    return ObjectNames
  end
  
    --- Get a *new* set table that only contains alive objects.
  -- @param #SET_BASE self
  -- @return #table Set table of alive objects.
  function SET_BASE:GetAliveSet()
    --self:F2()

    local AliveSet = {}
    -- Clean the Set before returning with only the alive Objects.
    for ObjectName, Object in pairs(self.Set) do
      if Object then
        if Object:IsAlive() then
          AliveSet[#AliveSet+1] = Object
        end
      end
    end

    return AliveSet or {}
  end
  
end

do 

  -- SET_GROUP
  
  ---
  -- @type SET_GROUP #SET_GROUP
  -- @field Core.Timer#TIMER ZoneTimer
  -- @field #number ZoneTimerInterval
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_GROUP} class to build sets of groups belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Starting with certain prefix strings.
  --
  -- ## SET_GROUP constructor
  --
  -- Create a new SET_GROUP object with the @{#SET_GROUP.New} method:
  --
  --    * @{#SET_GROUP.New}() creates a new SET_GROUP object.
  --
  -- ## Add or Remove GROUP(s) from SET_GROUP
  --
  -- GROUPS can be added and removed using the @{Core.Set#SET_GROUP.AddGroupsByName} and @{Core.Set#SET_GROUP.RemoveGroupsByName} respectively.
  -- These methods take a single GROUP name or an array of GROUP names to be added or removed from SET_GROUP.
  --
  -- ## SET_GROUP filter criteria
  --
  -- You can set filter criteria to define the set of groups within the SET_GROUP.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_GROUP.FilterCoalitions}() builds the SET_GROUP with the groups belonging to the coalition(s).
  --    * @{#SET_GROUP.FilterCategories}() builds the SET_GROUP with the groups belonging to the category(ies).
  --    * @{#SET_GROUP.FilterCountries}() builds the SET_GROUP with the groups belonging to the country(ies).
  --    * @{#SET_GROUP.FilterPrefixes}() matches group names.
  --    * @{#SET_GROUP.FilterActive}() builds the SET_GROUP with the groups that are only active. Groups that are inactive (late activation) won't be included in the set!
  --
  -- For the Category Filter, extra methods have been added:
  --
  --    * @{#SET_GROUP.FilterCategoryAirplane}() builds the SET_GROUP from airplanes.
  --    * @{#SET_GROUP.FilterCategoryHelicopter}() builds the SET_GROUP from helicopters.
  --    * @{#SET_GROUP.FilterCategoryGround}() builds the SET_GROUP from ground vehicles or infantry.
  --    * @{#SET_GROUP.FilterCategoryShip}() builds the SET_GROUP from ships.
  --    * @{#SET_GROUP.FilterCategoryStructure}() builds the SET_GROUP from structures.
  --    * @{#SET_GROUP.FilterZones}() builds the SET_GROUP with the groups within a @{Core.Zone#ZONE}.
  --    * @{#SET_GROUP.FilterFunction}() builds the SET_GROUP with a custom condition.
  --
  -- Once the filter criteria have been set for the SET_GROUP, you can start filtering using:
  --
  --    * @{#SET_GROUP.FilterStart}() starts the filtering of the groups within the SET_GROUP and adds or removes GROUP objects **dynamically**.
  --    * @{#SET_GROUP.FilterOnce}() filters the groups **once**.
  --
  -- ## SET_GROUP iterators
  --
  -- Once the filters have been defined and the SET_GROUP has been built, you can iterate the SET_GROUP with the available iterator methods.
  -- The iterator methods will walk the SET_GROUP set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_GROUP:
  --
  --   * @{#SET_GROUP.ForEachGroup}() calls a function for each group in the set.
  --   * @{#SET_GROUP.ForEachGroupCompletelyInZone}() iterates the SET_GROUP and calls an iterator function for each **alive** GROUP presence completely in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  --   * @{#SET_GROUP.ForEachGroupPartlyInZone}() iterates the SET_GROUP and calls an iterator function for each **alive** GROUP presence partly in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  --   * @{#SET_GROUP.ForEachGroupNotInZone}() iterates the SET_GROUP and calls an iterator function for each **alive** GROUP presence not in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  --
  --
  -- ## Tracking group removals
  --
  -- After @{#SET_GROUP.FilterStart}(), the set handles `UnitLost`, `Dead`, `Crash` and `RemoveUnit`.
  -- A loss event removes a group only when @{Wrapper.Group#GROUP.HasUnits}() returns `false`. Inactive units count.
  -- If the unit still exists during the event, the set schedules a check with a delay of 0.01 seconds.
  -- Multiple events for the same member share the pending check. @{#SET_GROUP.FilterStop}() cancels it.
  -- A silent removal such as `group:Destroy(false)` sends no event to trigger this check.
  --
  -- Use `OnAfterRemoved` to observe changes in set membership. A group can also leave the set for other reasons,
  -- such as a player leaving a single-unit group.
  --
  --        local SetHelicopter = SET_GROUP:New():FilterPrefixes("Helicopter"):FilterStart()
  --
  --        function SetHelicopter:OnAfterRemoved(From, Event, To, GroupName, GroupObject)
  --          self:I("Group removed from the set: " .. GroupName)
  --        end
  --
  -- ===
  -- @field #SET_GROUP SET_GROUP
  SET_GROUP = {
    ClassName = "SET_GROUP",
    Filter = {
      Coalitions = nil,
      Categories = nil,
      Countries = nil,
      GroupPrefixes = nil,
      Zones = nil,
      Functions = nil,
      Alive = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane = Group.Category.AIRPLANE,
        helicopter = Group.Category.HELICOPTER,
        ground = Group.Category.GROUND, -- R2.2
        ship = Group.Category.SHIP,
        structure = Group.Category.STRUCTURE,
      },
    },
  }

  --- Creates an empty set of groups.
  -- Configure the filters, then call @{#SET_GROUP.FilterOnce}() for a snapshot or @{#SET_GROUP.FilterStart}() for ongoing updates.
  -- By default, inactive groups are eligible for inclusion.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP The new set.
  -- @usage
  -- local activeGroups = SET_GROUP:New():FilterActive():FilterStart()
  function SET_GROUP:New()

    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.GROUPS)) -- #SET_GROUP

    self.PendingGroupChecks = {}
    self:FilterActive(false)

    return self
       
    --- Filter the set once
    -- @function [parent=#SET_GROUP] FilterOnce
    -- @param #SET_GROUP self
    -- @return #SET_GROUP self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_GROUP] FilterSetRegex
    -- @param #SET_GROUP self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_GROUP self
  
    --- Builds a set of objects of same coalitions.
    -- Possible current coalitions are red, blue and neutral.
    -- @function [parent=#SET_GROUP] FilterCoalitions
    -- @param #SET_GROUP self
    -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" and coalition.side.RED, coalition.side.BLUE,coalition.side.NEUTRAL
    -- @param #boolean Clear If `true`, clear any previously defined filters.
    -- @return #SET_GROUP self
  
  end
  
  --- Get a *new* set table that only contains alive groups.
  -- @param #SET_GROUP self
  -- @return #table Set of alive groups.
  function SET_GROUP:GetAliveSet()
    --self:F2()

    --local AliveSet = SET_GROUP:New()
    local AliveSet = {}
    -- Clean the Set before returning with only the alive Groups.
    for GroupName, GroupObject in pairs(self.Set) do
      local GroupObject = GroupObject -- Wrapper.Group#GROUP
      if GroupObject then
        if GroupObject:IsAlive() then
          AliveSet[GroupName] = GroupObject
        end
      end
    end

    return AliveSet or {}
  end

  --- Returns a report of of unit types.
  -- @param #SET_GROUP self
  -- @return Core.Report#REPORT A report of the unit types found. The key is the UnitTypeName and the value is the amount of unit types found.
  function SET_GROUP:GetUnitTypeNames()
    --self:F2()

    local MT = {} -- Message Text
    local UnitTypes = {}

    local ReportUnitTypes = REPORT:New()

    for GroupID, GroupData in pairs(self:GetSet()) do
      local Units = GroupData:GetUnits()
      for UnitID, UnitData in pairs(Units) do
        if UnitData:IsAlive() then
          local UnitType = UnitData:GetTypeName()

          if not UnitTypes[UnitType] then
            UnitTypes[UnitType] = 1
          else
            UnitTypes[UnitType] = UnitTypes[UnitType] + 1
          end
        end
      end
    end

    for UnitTypeID, UnitType in pairs(UnitTypes) do
      ReportUnitTypes:Add(UnitType .. " of " .. UnitTypeID)
    end

    return ReportUnitTypes
  end

  --- Add a GROUP to SET_GROUP.
  -- Note that for each unit in the group that is set, a default cargo bay limit is initialized.
  -- @param Core.Set#SET_GROUP self
  -- @param Wrapper.Group#GROUP group The group which should be added to the set.
  -- @param #boolean DontSetCargoBayLimit If true, do not attempt to auto-add the cargo bay limit per unit in this group.
  -- @return Core.Set#SET_GROUP self
  function SET_GROUP:AddGroup(group, DontSetCargoBayLimit)

    self:Add(group:GetName(), group)
    
    if not DontSetCargoBayLimit then
      -- I set the default cargo bay weight limit each time a new group is added to the set.
      -- TODO Why is this here in the first place?
      for UnitID, UnitData in pairs(group:GetUnits() or {}) do
        if UnitData and UnitData:IsAlive() then
          UnitData:SetCargoBayWeightLimit()
        end
      end
    end
    
    return self
  end

  --- Add GROUP(s) to SET_GROUP.
  -- @param Core.Set#SET_GROUP self
  -- @param #string AddGroupNames A single name or an array of GROUP names.
  -- @return Core.Set#SET_GROUP self
  function SET_GROUP:AddGroupsByName(AddGroupNames)

    local AddGroupNamesArray = (type(AddGroupNames) == "table") and AddGroupNames or { AddGroupNames }

    for AddGroupID, AddGroupName in pairs(AddGroupNamesArray) do
      self:Add(AddGroupName, GROUP:FindByName(AddGroupName))
    end

    return self
  end

  --- Remove GROUP(s) from SET_GROUP.
  -- @param Core.Set#SET_GROUP self
  -- @param Wrapper.Group#GROUP RemoveGroupNames A single name or an array of GROUP names.
  -- @return Core.Set#SET_GROUP self
  function SET_GROUP:RemoveGroupsByName(RemoveGroupNames)

    local RemoveGroupNamesArray = (type(RemoveGroupNames) == "table") and RemoveGroupNames or { RemoveGroupNames }

    for RemoveGroupID, RemoveGroupName in pairs(RemoveGroupNamesArray) do
      self:Remove(RemoveGroupName)
    end

    return self
  end

  --- Looks up a group in this set by name.
  -- @param #SET_GROUP self
  -- @param #string GroupName Name of the group.
  -- @return Wrapper.Group#GROUP The stored GROUP, or `nil` if it is absent from the set.
  function SET_GROUP:FindGroup(GroupName)

    local GroupFound = self.Set[GroupName]
    return GroupFound
  end

  --- Iterate the SET_GROUP while identifying the nearest object from a @{Core.Point#COORDINATE}.
  -- @param #SET_GROUP self
  -- @param Core.Point#COORDINATE Coordinate A @{Core.Point#COORDINATE} object from where to evaluate the closest object in the set.
  -- @return Wrapper.Group#GROUP The closest group.
  function SET_GROUP:FindNearestGroupFromPointVec2(Coordinate)
    --self:F2(Coordinate)

    local NearestGroup = nil -- Wrapper.Group#GROUP
    local ClosestDistance = nil
    
    local Set = self:GetAliveSet()
    
    for ObjectID, ObjectData in pairs(Set) do
      if NearestGroup == nil then
        NearestGroup = ObjectData
        ClosestDistance = Coordinate:DistanceFromPointVec2(ObjectData:GetCoordinate())
      else
        local Distance = Coordinate:DistanceFromPointVec2(ObjectData:GetCoordinate())
        if Distance < ClosestDistance then
          NearestGroup = ObjectData
          ClosestDistance = Distance
        end
      end
    end

    return NearestGroup
  end

  --- Builds a set of groups in zones.
  -- @param #SET_GROUP self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_GROUP self
  function SET_GROUP:FilterZones(Zones, Clear)
  
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self
    else
      zones = Zones
    end
    
    for _, Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    
    return self
  end
  
  --- [User] Add a custom condition function.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- @function [parent=#SET_GROUP] FilterFunction
  -- @param #SET_GROUP self
  -- @param #function ConditionFunction Receives the GROUP followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Condition function arguments if any.
  -- @return #SET_GROUP self
  -- @usage
  --          -- Image you want to exclude a specific GROUP from a SET:
  --          local groundset = SET_GROUP:New():FilterCoalitions("blue"):FilterCategoryGround():FilterFunction(
  --          -- The function needs to take a GROUP object as first - and in this case, only - argument.
  --          function(grp)
  --              local isinclude = true
  --              if grp:GetName() == "Exclude Me" then isinclude = false end
  --              return isinclude
  --          end
  --         ):FilterOnce()
  --          BASE:I(groundset:Flush())

  
  --- Builds a set of groups of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_GROUP self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_GROUP self

  --- Builds a set of groups out of categories.
  -- Possible current categories are plane, helicopter, ground, ship.
  -- @param #SET_GROUP self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship".
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategories(Categories, Clear)
  
    if Clear or not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    
    return self
  end

  --- Builds a set of groups out of ground category.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategoryGround()
    self:FilterCategories("ground")
    return self
  end

  --- Builds a set of groups out of airplane category.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategoryAirplane()
    self:FilterCategories("plane")
    return self
  end

  --- Builds a set of groups out of helicopter category.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategoryHelicopter()
    self:FilterCategories("helicopter")
    return self
  end

  --- Builds a set of groups out of ship category.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategoryShip()
    self:FilterCategories("ship")
    return self
  end

  --- Builds a set of groups out of structure category.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCategoryStructure()
    self:FilterCategories("structure")
    return self
  end

  --- Builds a set of groups of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_GROUP self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_GROUP self
  function SET_GROUP:FilterCountries(Countries, Clear)
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Builds a set of groups that contain the given string in their group name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all groups that **contain** the string.
  -- @param #SET_GROUP self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the group name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_GROUP self
  function SET_GROUP:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.GroupPrefixes then
      self.Filter.GroupPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.GroupPrefixes[Prefix] = Prefix
    end
    return self
  end
  
  --- [Internal] Private function for use of continous zone filter
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:_ContinousZoneFilter()
    
    local Database = _DATABASE.GROUPS
    
    for ObjectName, Object in pairs(Database) do
      -- Look up the set by name. IsInSet() searches the whole set for every object.
      local IsInclude = self:IsIncludeObject(Object)
      local IsInSet = self.Set[ObjectName] ~= nil
      if IsInclude and not IsInSet then
        self:Add(ObjectName, Object)
      elseif (not IsInclude) and IsInSet then
        self:Remove(ObjectName)
      end
    end
    
    return self
    
  end

  --- Includes only active groups when the activity filter is enabled.
  -- @param #SET_GROUP self
  -- @param #boolean Active (Optional) Enable the activity filter. Defaults to `true`. Passing `false` disables this criterion.
  -- @return #SET_GROUP self
  -- @usage
  -- local GroupSet = SET_GROUP:New():FilterCoalitions("blue"):FilterActive():FilterOnce()
  -- -- Reapply the coalition filter with inactive groups included.
  -- GroupSet:FilterActive(false):FilterOnce()
  --
  function SET_GROUP:FilterActive(Active)
    Active = Active or not (Active == false)
    self.Filter.Active = Active
    return self
  end
  
  --- Build a set of groups that are alive.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterAlive()
    self.Filter.Alive = true
    return self
  end

  --- Adds matching groups from the database and starts tracking births, unit losses and player departures.
  -- If a zone filter is configured, the set also checks zone membership periodically.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterStart()

    if _DATABASE then
      self:_FilterStart()
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.RemoveUnit, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.UnitLost, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.PlayerLeaveUnit, self._EventOnPlayerLeaveUnit)
      if self.Filter.Zones then
        -- Reuse the zone timer. TIMER:Start() replaces the native timer of a running zone timer.
        self.ZoneTimer = self.ZoneTimer or TIMER:New(self._ContinousZoneFilter, self)
        local timing = self.ZoneTimerInterval or 30
        self.ZoneTimer:Start(timing,timing)
      end
    end

    return self
  end
  
  --- Set filter timer interval for FilterZones if using active filtering with FilterStart().
  -- @param #SET_GROUP self
  -- @param #number Seconds (Optional) Seconds between check intervals, defaults to 30. **Caution** - do not be too agressive with timing! Groups are usually not moving fast enough
  -- to warrant a check of below 10 seconds.
  -- @return #SET_GROUP self
  function SET_GROUP:FilterZoneTimer(Seconds)
    self.ZoneTimerInterval = Seconds or 30
    return self
  end
  
  --- Stops event handling and zone checks for this filter, keeping the current set members.
  -- Cancels pending group loss checks without affecting other schedules on this set.
  -- @param #SET_GROUP self
  -- @return #SET_GROUP self
  function SET_GROUP:FilterStop()

    if _DATABASE then
      
      self:UnHandleEvent(EVENTS.Birth)
      self:UnHandleEvent(EVENTS.Dead)
      self:UnHandleEvent(EVENTS.Crash)
      self:UnHandleEvent(EVENTS.RemoveUnit)
      self:UnHandleEvent(EVENTS.UnitLost)
      self:UnHandleEvent(EVENTS.PlayerLeaveUnit)
      
      -- Stop the zone timer independent of Filter.Zones, which FilterClear() removes.
      if self.ZoneTimer and self.ZoneTimer:IsRunning() then
        self.ZoneTimer:Stop()
      end
    end

    self:_CancelGroupChecks()

    return self
  end

  --- Checks the stored GROUP even if the native group is no longer available in the event.
  -- @param #SET_GROUP self
  -- @param Core.Event#EVENTDATA Event UnitLost, Dead, Crash or RemoveUnit event.
  function SET_GROUP:_EventOnDeadOrCrash(Event)
    local name = Event.IniGroupName or Event.IniDCSGroupName
    self:_CheckGroupLoss(Event, name, self:FindGroup(name))
  end

  --- Removes a single-unit group when its player leaves, even if the unit still exists.
  -- @param #SET_GROUP self
  -- @param Core.Event#EVENTDATA Event PlayerLeaveUnit event.
  function SET_GROUP:_EventOnPlayerLeaveUnit(Event)
    if Event.IniDCSUnit then
      local ObjectName, Object = self:FindInDatabase(Event)
      if ObjectName then
        local size = 1
        if Event.IniDCSGroup then
         size = Event.IniDCSGroup:getSize()
        elseif Event.IniDCSGroupName then
          local grp = Group.getByName(Event.IniDCSGroupName)
          if grp then
            size = grp:getSize()
          end
        elseif Object:IsAlive() then
          size = Object:CountAliveUnits()
        end
        if size == 1 then
          self:Remove(ObjectName)
        end
      end
    end
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_GROUP self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the GROUP
  -- @return #table The GROUP
  function SET_GROUP:AddInDatabase(Event)
    --self:F3({ Event })

    if Event.IniObjectCategory == Object.Category.UNIT then
      if not self.Database[Event.IniDCSGroupName] then
        self.Database[Event.IniDCSGroupName] = GROUP:Register(Event.IniDCSGroupName)
        --self:T(3(self.Database[Event.IniDCSGroupName])
      end
    end

    return Event.IniDCSGroupName, self.Database[Event.IniDCSGroupName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_GROUP self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the GROUP
  -- @return #table The GROUP
  function SET_GROUP:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSGroupName, self.Database[Event.IniDCSGroupName]
  end

  --- Iterate the SET_GROUP and call an iterator function for each GROUP object, providing the GROUP and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called for all GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroup(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_GROUP and call an iterator function for some GROUP objects, providing the GROUP and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called for some GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForSomeGroup(IteratorFunction, ...)
    --self:F2(arg)

    self:ForSome(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_GROUP and call an iterator function for each **alive** GROUP object, providing the GROUP and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroupAlive(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetAliveSet())

    return self
  end

  --- Iterate the SET_GROUP and call an iterator function for some **alive** GROUP objects, providing the GROUP and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForSomeGroupAlive(IteratorFunction, ...)
    --self:F2(arg)

    self:ForSome(IteratorFunction, arg, self:GetAliveSet())

    return self
  end

  --- Activate late activated groups.
  -- @param #SET_GROUP self
  -- @param #number Delay Delay in seconds.
  -- @return #SET_GROUP self
  function SET_GROUP:Activate(Delay)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      local group=GroupData --Wrapper.Group#GROUP
      if group and group:IsAlive()==false then
        group:Activate(Delay)
      end
    end
    return self
  end


  --- Iterate the SET_GROUP and call an iterator function for each **alive** GROUP presence completely in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroupCompletelyInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Group#GROUP GroupObject
      function(ZoneObject, GroupObject)
        if GroupObject:IsCompletelyInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_GROUP and call an iterator function for each **alive** GROUP presence partly in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroupPartlyInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Group#GROUP GroupObject
      function(ZoneObject, GroupObject)
        if GroupObject:IsPartlyInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_GROUP and call an iterator function for each **alive** GROUP presence not in a @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroupNotInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Group#GROUP GroupObject
      function(ZoneObject, GroupObject)
        if GroupObject:IsNotInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_GROUP and return true if all the @{Wrapper.Group#GROUP} are completely in the @{Core.Zone#ZONE}
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #boolean true if all the @{Wrapper.Group#GROUP} are completely in the @{Core.Zone#ZONE}, false otherwise
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- if MySetGroup:AllCompletelyInZone(MyZone) then
  --   MESSAGE:New("All the SET's GROUP are in zone !", 10):ToAll()
  -- else
  --   MESSAGE:New("Some or all SET's GROUP are outside zone !", 10):ToAll()
  -- end
  function SET_GROUP:AllCompletelyInZone(Zone)
    --self:F2(Zone)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if not GroupData:IsCompletelyInZone(Zone) then
        return false
      end
    end
    return true
  end

  --- Iterate the SET_GROUP and call an iterator function for each alive GROUP that has any unit in the @{Core.Zone}, providing the GROUP and optional parameters to the called function.
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive GROUP in the SET_GROUP. The function needs to accept a GROUP parameter.
  -- @return #SET_GROUP self
  function SET_GROUP:ForEachGroupAnyInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Group#GROUP GroupObject
      function(ZoneObject, GroupObject)
        if GroupObject:IsAnyInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_GROUP and return true if at least one of the @{Wrapper.Group#GROUP} is completely inside the @{Core.Zone#ZONE}
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #boolean true if at least one of the @{Wrapper.Group#GROUP} is completely inside the @{Core.Zone#ZONE}, false otherwise.
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- if MySetGroup:AnyCompletelyInZone(MyZone) then
  --   MESSAGE:New("At least one GROUP is completely in zone !", 10):ToAll()
  -- else
  --   MESSAGE:New("No GROUP is completely in zone !", 10):ToAll()
  -- end
  function SET_GROUP:AnyCompletelyInZone(Zone)
    --self:F2(Zone)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData:IsCompletelyInZone(Zone) then
        return true
      end
    end
    return false
  end

  --- Iterate the SET_GROUP and return true if at least one @{#UNIT} of one @{Wrapper.Group#GROUP} of the @{#SET_GROUP} is in @{Core.Zone}
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #boolean true if at least one of the @{Wrapper.Group#GROUP} is partly or completely inside the @{Core.Zone#ZONE}, false otherwise.
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- if MySetGroup:AnyPartlyInZone(MyZone) then
  --   MESSAGE:New("At least one GROUP has at least one UNIT in zone !", 10):ToAll()
  -- else
  --   MESSAGE:New("No UNIT of any GROUP is in zone !", 10):ToAll()
  -- end
  function SET_GROUP:AnyInZone(Zone)
    --self:F2(Zone)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData:IsPartlyInZone(Zone) or GroupData:IsCompletelyInZone(Zone) then
        return true
      end
    end
    return false
  end

  --- Iterate the SET_GROUP and return true if at least one @{Wrapper.Group#GROUP} of the @{#SET_GROUP} is partly in @{Core.Zone}.
  -- Will return false if a @{Wrapper.Group#GROUP} is fully in the @{Core.Zone}
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #boolean true if at least one of the @{Wrapper.Group#GROUP} is partly or completely inside the @{Core.Zone#ZONE}, false otherwise.
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- if MySetGroup:AnyPartlyInZone(MyZone) then
  --   MESSAGE:New("At least one GROUP is partially in the zone, but none are fully in it !", 10):ToAll()
  -- else
  --   MESSAGE:New("No GROUP are in zone, or one (or more) GROUP is completely in it !", 10):ToAll()
  -- end
  function SET_GROUP:AnyPartlyInZone(Zone)
    --self:F2(Zone)
    local IsPartlyInZone = false
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData:IsCompletelyInZone(Zone) then
        return false
      elseif GroupData:IsPartlyInZone(Zone) then
        IsPartlyInZone = true -- at least one GROUP is partly in zone
      end
    end

    if IsPartlyInZone then
      return true
    else
      return false
    end
  end

  --- Iterate the SET_GROUP and return true if no @{Wrapper.Group#GROUP} of the @{#SET_GROUP} is in @{Core.Zone}
  -- This could also be achieved with `not SET_GROUP:AnyPartlyInZone(Zone)`, but it's easier for the
  -- mission designer to add a dedicated method
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #boolean true if no @{Wrapper.Group#GROUP} is inside the @{Core.Zone#ZONE} in any way, false otherwise.
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- if MySetGroup:NoneInZone(MyZone) then
  --   MESSAGE:New("No GROUP is completely in zone !", 10):ToAll()
  -- else
  --   MESSAGE:New("No UNIT of any GROUP is in zone !", 10):ToAll()
  -- end
  function SET_GROUP:NoneInZone(Zone)
    --self:F2(Zone)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if not GroupData:IsNotInZone(Zone) then -- If the GROUP is in Zone in any way
        return false
      end
    end
    return true
  end

  --- Iterate the SET_GROUP and count how many GROUPs are completely in the Zone
  -- That could easily be done with SET_GROUP:ForEachGroupCompletelyInZone(), but this function
  -- provides an easy to use shortcut...
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #number the number of GROUPs completely in the Zone
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- MESSAGE:New("There are " .. MySetGroup:CountInZone(MyZone) .. " GROUPs in the Zone !", 10):ToAll()
  function SET_GROUP:CountInZone(Zone)
    --self:F2(Zone)
    local Count = 0
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData:IsCompletelyInZone(Zone) then
        Count = Count + 1
      end
    end
    return Count
  end

  --- Iterate the SET_GROUP and count how many UNITs are completely in the Zone
  -- @param #SET_GROUP self
  -- @param Core.Zone#ZONE Zone The Zone to be tested for.
  -- @return #number the number of GROUPs completely in the Zone
  -- @usage
  -- local MyZone = ZONE:New("Zone1")
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:AddGroupsByName({"Group1", "Group2"})
  --
  -- MESSAGE:New("There are " .. MySetGroup:CountUnitInZone(MyZone) .. " UNITs in the Zone !", 10):ToAll()
  function SET_GROUP:CountUnitInZone(Zone)
    --self:F2(Zone)
    local Count = 0
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      Count = Count + GroupData:CountInZone(Zone)
    end
    return Count
  end

  --- Iterate the SET_GROUP and count how many GROUPs and UNITs are alive.
  -- @param #SET_GROUP self
  -- @return #number The number of GROUPs alive.
  -- @return #number The number of UNITs alive.
  function SET_GROUP:CountAlive()
    local CountG = 0
    local CountU = 0

    local Set = self:GetSet()

    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData and GroupData:IsAlive() then

        CountG = CountG + 1

        -- Count Units.
        for _, _unit in pairs(GroupData:GetUnits()) do
          local unit = _unit -- Wrapper.Unit#UNIT
          if unit and unit:IsAlive() then
            CountU = CountU + 1
          end
        end
      end

    end

    return CountG, CountU
  end

  ----- Iterate the SET_GROUP and call an iterator function for each **alive** player, providing the Group of the player and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_GROUP. The function needs to accept a GROUP parameter.
  ---- @return #SET_GROUP self
  -- function SET_GROUP:ForEachPlayer(IteratorFunction, ...)
  --  --self:F2(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.PlayersAlive)
  --
  --  return self
  -- end
  --
  --
  ----- Iterate the SET_GROUP and call an iterator function for each client, providing the Client to the function and optional parameters.
  -- @param #SET_GROUP self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_GROUP. The function needs to accept a CLIENT parameter.
  ---- @return #SET_GROUP self
  -- function SET_GROUP:ForEachClient(IteratorFunction, ...)
  --  --self:F2(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.Clients)
  --
  --  return self
  -- end

  ---
  -- @param #SET_GROUP self
  -- @param Wrapper.Group#GROUP MGroup The group that is checked for inclusion.
  -- @return #SET_GROUP self
  function SET_GROUP:IsIncludeObject(MGroup)
    --self:F2(MGroup)
    local MGroupInclude = true
    
    if self.Filter.Alive == true then
      local MGroupAlive = false
      --self:F({ Active = self.Filter.Active })
      if MGroup and MGroup:IsAlive() then
        MGroupAlive = true
      end
      MGroupInclude = MGroupInclude and MGroupAlive
    end
    
    if self.Filter.Active ~= nil then
      local MGroupActive = false
      --self:F({ Active = self.Filter.Active })
      if self.Filter.Active == false or (self.Filter.Active == true and MGroup:IsActive() == true) then
        MGroupActive = true
      end
      MGroupInclude = MGroupInclude and MGroupActive
    end

    if self.Filter.Coalitions and MGroupInclude then
      local MGroupCoalition = false
      for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
        --self:T3({ "Coalition:", MGroup:GetCoalition(), self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
        if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName] == MGroup:GetCoalition() then
          MGroupCoalition = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupCoalition
    end

    if self.Filter.Categories and MGroupInclude then
      local MGroupCategory = false
      for CategoryID, CategoryName in pairs(self.Filter.Categories) do
        --self:I({ "Category:", MGroup:GetCategory(), self.FilterMeta.Categories[CategoryName], CategoryName })
        if self.FilterMeta.Categories[CategoryName] and self.FilterMeta.Categories[CategoryName] == MGroup:GetCategory() then
          MGroupCategory = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupCategory
      --self:I("Is Included: "..tostring(MGroupInclude))
    end

    if self.Filter.Countries and MGroupInclude then
      local MGroupCountry = false
      for CountryID, CountryName in pairs(self.Filter.Countries) do
        --self:T3({ "Country:", MGroup:GetCountry(), CountryName })
        if country.id[CountryName] == MGroup:GetCountry() then
          MGroupCountry = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupCountry
    end

    if self.Filter.GroupPrefixes and MGroupInclude then
      local MGroupPrefix = false
      for GroupPrefixId, GroupPrefix in pairs(self.Filter.GroupPrefixes) do
        if self:_SearchPattern(MGroup:GetName(), GroupPrefix, self.filterNoRegex, self.filterReplaceDash) then
          MGroupPrefix = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupPrefix
    end
    
    if self.Filter.Zones and MGroupInclude then
      local MGroupZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
        if MGroup:IsInZone(Zone) then
          MGroupZone = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupZone
    end
    
    if self.Filter.Functions and MGroupInclude then
      local MGroupFunc = false
      MGroupFunc = self:_EvalFilterFunctions(MGroup)
      MGroupInclude = MGroupInclude and MGroupFunc
    end
     
    return MGroupInclude
  end

  --- Get the closest group of the set with respect to a given reference coordinate. Optionally, only groups of given coalitions are considered in the search.
  -- @param #SET_GROUP self
  -- @param Core.Point#COORDINATE Coordinate Reference Coordinate from which the closest group is determined.
  -- @param #table Coalitions (Optional) Table of coalition #number entries to filter for.
  -- @return Wrapper.Group#GROUP The closest group (if any).
  -- @return #number Distance in meters to the closest group.
  function SET_GROUP:GetClosestGroup(Coordinate, Coalitions)
  
    local Set = self:GetSet()
    
    local dmin=math.huge
    local gmin=nil
    
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      local group=GroupData --Wrapper.Group#GROUP
      
      if group and group:IsAlive() and (Coalitions==nil or UTILS.IsAnyInTable(Coalitions, group:GetCoalition())) then
      
        local coord=group:GetCoordinate()
        
        local d
        
        if coord ~= nil then
          -- Distance between ref. coordinate and group coordinate.
          d=UTILS.VecDist3D(Coordinate, coord)
        
          if d<dmin then
            dmin=d
            gmin=group
          end
        end
      end
    
    end
    
    return gmin, dmin
  end

  --- Iterate the SET_GROUP and set for each unit the default cargo bay weight limit.
  -- Because within a group, the type of carriers can differ, each cargo bay weight limit is set on @{Wrapper.Unit} level.
  -- @param #SET_GROUP self
  -- @usage
  -- -- Set the default cargo bay weight limits of the carrier units.
  -- local MySetGroup = SET_GROUP:New()
  -- MySetGroup:SetCargoBayWeightLimit()
  function SET_GROUP:SetCargoBayWeightLimit()
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      for UnitName, UnitData in pairs(GroupData:GetUnits()) do
        -- local UnitData = UnitData -- Wrapper.Unit#UNIT
        UnitData:SetCargoBayWeightLimit()
      end
    end
  end

end

do -- SET_UNIT
  
  ---
  -- @type SET_UNIT SET\_UNIT
  -- @field Core.Timer#TIMER ZoneTimer
  -- @field #number ZoneTimerInterval
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the SET_UNIT class to build sets of units belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Unit types
  --  * Starting with certain prefix strings.
  --
  -- ## 1) SET_UNIT constructor
  --
  -- Create a new SET_UNIT object with the @{#SET_UNIT.New} method:
  --
  --    * @{#SET_UNIT.New}() creates a new SET_UNIT object.
  --
  -- ## 2) Add or Remove UNIT(s) from SET_UNIT
  --
  -- UNITs can be added and removed using the @{Core.Set#SET_UNIT.AddUnitsByName} and @{Core.Set#SET_UNIT.RemoveUnitsByName} respectively.
  -- These methods take a single UNIT name or an array of UNIT names to be added or removed from SET_UNIT.
  --
  -- ## 3) SET_UNIT filter criteria
  --
  -- You can set filter criteria to define the set of units within the SET_UNIT.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_UNIT.FilterCoalitions}() builds the SET_UNIT with the units belonging to the coalition(s).
  --    * @{#SET_UNIT.FilterCategories}() builds the SET_UNIT with the units belonging to the category(ies).
  --    * @{#SET_UNIT.FilterTypes}() builds the SET_UNIT with the units belonging to the unit type(s).
  --    * @{#SET_UNIT.FilterCountries}() builds the SET_UNIT with the units belonging to the country(ies).
  --    * @{#SET_UNIT.FilterPrefixes}() matches unit names.
  --    * @{#SET_UNIT.FilterActive}() builds the SET_UNIT with the units that are only active. Units that are inactive (late activation) won't be included in the set!
  --    * @{#SET_UNIT.FilterZones}() builds the SET_UNIT with the units within a @{Core.Zone#ZONE}.
  --    * @{#SET_UNIT.FilterFunction}() builds the SET_UNIT with a custom condition.
  --    
  -- Once the filter criteria have been set for the SET_UNIT, you can start filtering using:
  --
  --   * @{#SET_UNIT.FilterStart}() starts the filtering of the units **dynamically**.
  --   * @{#SET_UNIT.FilterOnce}() filters the units **once**.
  --
  -- ## 4) SET_UNIT iterators
  --
  -- Once the filters have been defined and the SET_UNIT has been built, you can iterate the SET_UNIT with the available iterator methods.
  -- The iterator methods will walk the SET_UNIT set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_UNIT:
  --
  --   * @{#SET_UNIT.ForEachUnit}() calls a function for each unit in the set.
  --   * @{#SET_UNIT.ForEachUnitCompletelyInZone}() calls a function for each unit in the specified zone.
  --   * @{#SET_UNIT.ForEachUnitNotInZone}() iterates the SET_UNIT and calls an iterator function for each **alive** UNIT object presence not in a @{Core.Zone}, providing the UNIT object and optional parameters to the called function.
  --   * @{#SET_UNIT.ForEachUnitPerThreatLevel}() calls a function for each unit in the specified threat-level range.
  --
  -- ## 5) SET_UNIT atomic methods
  --
  -- Various methods exist for a SET_UNIT to perform actions or calculations and retrieve results from the SET_UNIT:
  --
  --   * @{#SET_UNIT.GetTypeNames}() retrieves the type names of the @{Wrapper.Unit}s in the SET, delimited by a comma.
  --
  -- ## 6) Tracking unit removals
  --
  -- After @{#SET_UNIT.FilterStart}(), the first `UnitLost`, `Dead`, `Crash` or `RemoveUnit` event for the current unit removes it from the set.
  -- If a unit respawns under the same name, a late event for the previous DCS object leaves the replacement in the set.
  --
  -- Use `OnAfterRemoved` to access the name and UNIT wrapper of a member that has left the set.
  --
  --        local SetHelicopter = SET_UNIT:New():FilterPrefixes("Helicopter"):FilterStart()
  --
  --        function SetHelicopter:OnAfterRemoved(From, Event, To, UnitName, UnitObject)
  --          self:I("Unit removed from the set: " .. UnitName)
  --        end
  --
  -- ===
  -- @field #SET_UNIT SET_UNIT
  SET_UNIT = {
    ClassName = "SET_UNIT",
    Units = {},
    Filter = {
      Coalitions = nil,
      Categories = nil,
      Types = nil,
      Countries = nil,
      UnitPrefixes = nil,
      Zones = nil,
      Functions = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane = Unit.Category.AIRPLANE,
        helicopter = Unit.Category.HELICOPTER,
        ground = Unit.Category.GROUND_UNIT,
        ship = Unit.Category.SHIP,
        structure = Unit.Category.STRUCTURE,
      },
    },
  }

  --- Get the first unit from the set.
  -- @function [parent=#SET_UNIT] GetFirst
  -- @param #SET_UNIT self
  -- @return Wrapper.Unit#UNIT The UNIT object.

  --- Creates a new SET_UNIT object, building a set of units belonging to a coalitions, categories, countries, types or with defined prefix names.
  -- @param #SET_UNIT self
  -- @return #SET_UNIT
  -- @usage
  -- -- Define a new SET_UNIT Object. This DBObject will contain a reference to all alive Units.
  -- DBObject = SET_UNIT:New()
  function SET_UNIT:New()

    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.UNITS)) -- #SET_UNIT

    self:FilterActive(false)
    
    --- Count Alive Units
    -- @function [parent=#SET_UNIT] CountAlive
    -- @param #SET_UNIT self
    -- @return #SET_UNIT self
    
    --- Filter the set once
    -- @function [parent=#SET_UNIT] FilterOnce
    -- @param #SET_UNIT self
    -- @return #SET_UNIT self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_UNIT] FilterSetRegex
    -- @param #SET_UNIT self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_UNIT self
    
    --- Builds a set of objects of same coalitions.
    -- Possible current coalitions are red, blue and neutral.
    -- @function [parent=#SET_UNIT] FilterCoalitions
    -- @param #SET_UNIT self
    -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" and coalition.side.RED, coalition.side.BLUE,coalition.side.NEUTRAL
    -- @param #boolean Clear If `true`, clear any previously defined filters.
    -- @return #SET_UNIT self
    
    return self
  end

  --- Add UNIT(s) to SET_UNIT.
  -- @param #SET_UNIT self
  -- @param Wrapper.Unit#UNIT Unit A single UNIT.
  -- @return #SET_UNIT self
  function SET_UNIT:AddUnit(Unit)
    --self:F2(Unit:GetName())

    self:Add(Unit:GetName(), Unit)
    
    if Unit:IsInstanceOf("UNIT") then
      -- Set the default cargo bay limit each time a new unit is added to the set.
      Unit:SetCargoBayWeightLimit()
    end
    
    return self
  end

  --- Add UNIT(s) to SET_UNIT.
  -- @param #SET_UNIT self
  -- @param #string AddUnitNames A single name or an array of UNIT names.
  -- @return #SET_UNIT self
  function SET_UNIT:AddUnitsByName(AddUnitNames)

    local AddUnitNamesArray = (type(AddUnitNames) == "table") and AddUnitNames or { AddUnitNames }

    --self:T(AddUnitNamesArray)
    for AddUnitID, AddUnitName in pairs(AddUnitNamesArray) do
      self:Add(AddUnitName, UNIT:FindByName(AddUnitName))
    end

    return self
  end

  --- Remove UNIT(s) from SET_UNIT.
  -- @param Core.Set#SET_UNIT self
  -- @param #table RemoveUnitNames A single name or an array of UNIT names.
  -- @return Core.Set#SET_UNIT self
  function SET_UNIT:RemoveUnitsByName(RemoveUnitNames)

    local RemoveUnitNamesArray = (type(RemoveUnitNames) == "table") and RemoveUnitNames or { RemoveUnitNames }

    for RemoveUnitID, RemoveUnitName in pairs(RemoveUnitNamesArray) do
      self:Remove(RemoveUnitName)
    end

    return self
  end

  --- Finds a Unit based on the Unit Name.
  -- @param #SET_UNIT self
  -- @param #string UnitName
  -- @return Wrapper.Unit#UNIT The found Unit.
  function SET_UNIT:FindUnit(UnitName)

    local UnitFound = self.Set[UnitName]
    return UnitFound
  end
  
  --- Builds a set of units of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_UNIT self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_UNIT self


  --- Builds a set of units out of categories.
  -- Possible current categories are plane, helicopter, ground, ship.
  -- @param #SET_UNIT self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship".
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterCategories(Categories, Clear)
    if Clear or not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    return self
  end

  --- Builds a set of units of defined unit types.
  -- Possible current types are those types known within DCS world.
  -- @param #SET_UNIT self
  -- @param #string Types Can take those type strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterTypes(Types, Clear)
    if Clear or not self.Filter.Types then
      self.Filter.Types = {}
    end
    if type(Types) ~= "table" then
      Types = { Types }
    end
    for TypeID, Type in pairs(Types) do
      self.Filter.Types[Type] = Type
    end
    return self
  end

  --- Builds a set of units of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_UNIT self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterCountries(Countries, Clear)
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Builds a set of UNITs that contain a given string in their unit name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all units that **contain** the string. 
  -- @param #SET_UNIT self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the unit name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.UnitPrefixes then
      self.Filter.UnitPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.UnitPrefixes[Prefix] = Prefix
    end
    return self
  end
  
  --- Builds a set of units in zones.
  -- @param #SET_UNIT self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end
  
  --- Includes only active units when the activity filter is enabled.
  -- @param #SET_UNIT self
  -- @param #boolean Active (Optional) Enable the activity filter. Defaults to `true`. Passing `false` disables this criterion.
  -- @return #SET_UNIT self
  -- @usage
  -- local UnitSet = SET_UNIT:New():FilterCoalitions("blue"):FilterActive():FilterOnce()
  -- -- Reapply the coalition filter with inactive units included.
  -- UnitSet:FilterActive(false):FilterOnce()
  --
  function SET_UNIT:FilterActive(Active)
    Active = Active or not (Active == false)
    self.Filter.Active = Active
    return self
  end
  
  --- Builds a set of units which exist and are alive.
  -- @param #SET_UNIT self
  -- @return #SET_UNIT self
  function SET_UNIT:FilterAlive()
    self:FilterFunction(
      function(unit)
        if unit and unit:IsExist() and unit:IsAlive() then
          return true
        else
          return false
        end
      end
   )
    return self
  end
  
  --- Builds a set of units which belong to groups with certain **group names**.
  -- @param #SET_UNIT self
  -- @param #string Prefixes The (partial) group names to look for. Can be a single string or a table of strings.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterGroupPrefixes(Prefixes)
    if type(Prefixes) == "string" then
      Prefixes = {Prefixes}
    end
    self:FilterFunction(
      function(unit,prefixes)
        local outcome = false
        if unit then
          local grp = unit:GetGroup()
          local gname = grp ~= nil and grp:GetName() or "none"
          for _,_fix in pairs(prefixes or {}) do
            -- Use the same pattern matching as the other prefix filters, see FilterSetRegex().
            if self:_SearchPattern(gname,_fix) then
              outcome = true
              break
            end
          end
        else
          return false
        end
        return outcome
      end, Prefixes
   )
    return self
  end

  --- Builds a set of units having a radar of give types.
  -- All the units having a radar of a given type will be included within the set.
  -- @param #SET_UNIT self
  -- @param #table RadarTypes The radar types.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterHasRadar(RadarTypes, Clear)

    if Clear or not self.Filter.RadarTypes then
      self.Filter.RadarTypes = {}
    end
    if type(RadarTypes) ~= "table" then
      RadarTypes = { RadarTypes }
    end
    for RadarTypeID, RadarType in pairs(RadarTypes) do
      self.Filter.RadarTypes[RadarType] = RadarType
    end
    return self
  end

  --- Builds a set of SEADable units.
  -- @param #SET_UNIT self
  -- @return #SET_UNIT self
  function SET_UNIT:FilterHasSEAD()

    self.Filter.SEAD = true
    return self
  end

  --- Iterate the SET_UNIT and count how many UNITs are alive.
  -- @param #SET_UNIT self
  -- @return #number The number of UNITs alive.
  function SET_UNIT:CountAlive()

    local Set = self:GetSet()

    local CountU = 0
    for UnitID, UnitData in pairs(Set) do -- For each GROUP in SET_GROUP
      if UnitData and UnitData:IsAlive() then
        CountU = CountU + 1
      end

    end

    return CountU
  end
  
  --- Gets the alive set.
  -- @param #SET_UNIT self
  -- @return #table Table of alive UNIT objects
  -- @return #SET_UNIT AliveSet 
  function SET_UNIT:GetAliveSet()

    local AliveSet = SET_UNIT:New()

    -- Fill the new set with the alive units only.
    for UnitName, UnitObject in pairs(self.Set) do
      if UnitObject and UnitObject:IsAlive() then
        AliveSet:Add(UnitName, UnitObject)
      end
    end

    return AliveSet.Set or {}, AliveSet
  end
  
  --- [Internal] Private function for use of continous zone filter
  -- @param #SET_UNIT self
  -- @return #SET_UNIT self
  function SET_UNIT:_ContinousZoneFilter()
    
    local Database = _DATABASE.UNITS
    
    for ObjectName, Object in pairs(Database) do
      -- Look up the set by name. IsInSet() searches the whole set for every object.
      local IsInclude = self:IsIncludeObject(Object)
      local IsInSet = self.Set[ObjectName] ~= nil
      if IsInclude and not IsInSet then
        self:Add(ObjectName, Object)
      elseif (not IsInclude) and IsInSet then
        self:Remove(ObjectName)
      end
    end
    
    return self
    
  end
  
  --- Set filter timer interval for FilterZones if using active filtering with FilterStart().
  -- @param #SET_UNIT self
  -- @param #number Seconds (Optional) Seconds between check intervals, defaults to 30. **Caution** - do not be too agressive with timing! Groups are usually not moving fast enough
  -- to warrant a check of below 10 seconds.
  -- @return #SET_UNIT self
  function SET_UNIT:FilterZoneTimer(Seconds)
    self.ZoneTimerInterval = Seconds or 30
    return self
  end
  
  --- Stops the filtering.
  -- @param #SET_UNIT self
  -- @return #SET_UNIT self
  function SET_UNIT:FilterStop()

    if _DATABASE then
      
      self:UnHandleEvent(EVENTS.Birth)
      self:UnHandleEvent(EVENTS.Dead)
      self:UnHandleEvent(EVENTS.Crash)
      self:UnHandleEvent(EVENTS.RemoveUnit)
      self:UnHandleEvent(EVENTS.UnitLost)
      
      -- Stop the zone timer independent of Filter.Zones, which FilterClear() removes.
      if self.ZoneTimer and self.ZoneTimer:IsRunning() then
        self.ZoneTimer:Stop()
      end
    end

    return self
  end
  
  --- Adds matching units and tracks births, losses and scripted removals.
  -- @param #SET_UNIT self
  -- @return #SET_UNIT self
  function SET_UNIT:FilterStart()

    if _DATABASE then
      self:_FilterStart()
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.RemoveUnit, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.UnitLost, self._EventOnDeadOrCrash)
      if self.Filter.Zones then
        -- Reuse the zone timer. TIMER:Start() replaces the native timer of a running zone timer.
        self.ZoneTimer = self.ZoneTimer or TIMER:New(self._ContinousZoneFilter, self)
        local timing = self.ZoneTimerInterval or 30
        self.ZoneTimer:Start(timing,timing)
      end
    end

    return self
  end

  --- Removes the unit unless a different DCS unit has taken its name.
  -- @param #SET_UNIT self
  -- @param Core.Event#EVENTDATA Event UnitLost, Dead, Crash or RemoveUnit event.
  function SET_UNIT:_EventOnDeadOrCrash(Event)
    local name = Event.IniDCSUnitName
    if not Event.IniDCSUnit or not self.Set[name] then
      return
    end

    -- A respawn can reuse the UNIT wrapper, so compare the native object IDs.
    if not _DATABASE:_IsReplaced(name, Event.IniDCSUnit.id_, Unit) then
      self:Remove(name)
    end
  end

  --- [User] Add a custom condition function.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- @function [parent=#SET_UNIT] FilterFunction
  -- @param #SET_UNIT self
  -- @param #function ConditionFunction Receives the UNIT followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Condition function arguments if any.
  -- @return #SET_UNIT self
  -- @usage
  --          -- Image you want to exclude a specific UNIT from a SET:
  --          local groundset = SET_UNIT:New():FilterCoalitions("blue"):FilterCategories("ground"):FilterFunction(
  --          -- The function needs to take a UNIT object as first - and in this case, only - argument.
  --          function(unit)
  --              local isinclude = true
  --              if unit:GetName() == "Exclude Me" then isinclude = false end
  --              return isinclude
  --          end
  --         ):FilterOnce()
  --          BASE:I(groundset:Flush())


  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_UNIT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the UNIT
  -- @return #table The UNIT
  function SET_UNIT:AddInDatabase(Event)
    --self:F3({ Event })

    if Event.IniObjectCategory == Object.Category.UNIT then
      if not self.Database[Event.IniDCSUnitName] then
        self.Database[Event.IniDCSUnitName] = UNIT:Register(Event.IniDCSUnitName)
        --self:T3(self.Database[Event.IniDCSUnitName])
      end
    end

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_UNIT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the UNIT
  -- @return #table The UNIT
  function SET_UNIT:FindInDatabase(Event)
    --self:F2({ Event.IniDCSUnitName, self.Set[Event.IniDCSUnitName], Event })

    return Event.IniDCSUnitName, self.Set[Event.IniDCSUnitName]
  end

  do -- Is Zone methods

    --- Check if minimal one element of the SET_UNIT is in the Zone.
    -- @param #SET_UNIT self
    -- @param Core.Zone#ZONE ZoneTest The Zone to be tested for.
    -- @return #boolean
    function SET_UNIT:IsPartiallyInZone(ZoneTest)

      local IsPartiallyInZone = false

      local function EvaluateZone(ZoneUnit)

        local ZoneUnitName = ZoneUnit:GetName()
        --self:F({ ZoneUnitName = ZoneUnitName })
        if self:FindUnit(ZoneUnitName) then
          IsPartiallyInZone = true
          --self:F({ Found = true })
          return false
        end

        return true
      end

      ZoneTest:SearchZone(EvaluateZone)

      return IsPartiallyInZone
    end

    --- Check if no element of the SET_UNIT is in the Zone.
    -- @param #SET_UNIT self
    -- @param Core.Zone#ZONE Zone The Zone to be tested for.
    -- @return #boolean
    function SET_UNIT:IsNotInZone(Zone)

      local IsNotInZone = true

      local function EvaluateZone(ZoneUnit)

        local ZoneUnitName = ZoneUnit:GetName()
        if self:FindUnit(ZoneUnitName) then
          IsNotInZone = false
          return false
        end

        return true
      end

      Zone:SearchZone(EvaluateZone)

      return IsNotInZone
    end

  end


  --- Iterate the SET_UNIT and call an iterator function for each **alive** UNIT, providing the UNIT and optional parameters.
  -- @param #SET_UNIT self
  -- @param #function IteratorFunction The function that will be called when there is an alive UNIT in the SET_UNIT. The function needs to accept a UNIT parameter.
  -- @return #SET_UNIT self
  function SET_UNIT:ForEachUnit(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Get the SET of the SET_UNIT **sorted per Threat Level**.
  --
  -- @param #SET_UNIT self
  -- @param #number FromThreatLevel The TreatLevel to start the evaluation **From** (this must be a value between 0 and 10).
  -- @param #number ToThreatLevel The TreatLevel to stop the evaluation **To** (this must be a value between 0 and 10).
  -- @return #table Array of UNIT objects ordered by threat level. Empty if the set is empty.
  function SET_UNIT:GetSetPerThreatLevel(FromThreatLevel, ToThreatLevel)
    --self:F2(arg)

    local ThreatLevelSet = {}

    if self:Count() ~= 0 then
      for UnitName, UnitObject in pairs(self.Set) do
        local Unit = UnitObject -- Wrapper.Unit#UNIT

        local ThreatLevel = Unit:GetThreatLevel()
        ThreatLevelSet[ThreatLevel] = ThreatLevelSet[ThreatLevel] or {}
        ThreatLevelSet[ThreatLevel].Set = ThreatLevelSet[ThreatLevel].Set or {}
        ThreatLevelSet[ThreatLevel].Set[UnitName] = UnitObject
        --self:F({ ThreatLevel = ThreatLevel, ThreatLevelSet = ThreatLevelSet[ThreatLevel].Set })
      end

      local OrderedPerThreatLevelSet = {}

      local ThreatLevelIncrement = FromThreatLevel <= ToThreatLevel and 1 or -1

      for ThreatLevel = FromThreatLevel, ToThreatLevel, ThreatLevelIncrement do
        --self:F({ ThreatLevel = ThreatLevel })
        local ThreatLevelItem = ThreatLevelSet[ThreatLevel]
        if ThreatLevelItem then
          for UnitName, UnitObject in pairs(ThreatLevelItem.Set) do
            table.insert(OrderedPerThreatLevelSet, UnitObject)
          end
        end
      end

      return OrderedPerThreatLevelSet
    end

    return {}
  end


  --- Iterate the SET_UNIT **sorted *per Threat Level** and call an iterator function for each **alive** UNIT, providing the UNIT and optional parameters.
  --
  -- @param #SET_UNIT self
  -- @param #number FromThreatLevel The TreatLevel to start the evaluation **From** (this must be a value between 0 and 10).
  -- @param #number ToThreatLevel The TreatLevel to stop the evaluation **To** (this must be a value between 0 and 10).
  -- @param #function IteratorFunction The function that will be called when there is an alive UNIT in the SET_UNIT. The function needs to accept a UNIT parameter.
  -- @return #SET_UNIT self
  -- @usage
  --
  --     UnitSet:ForEachUnitPerThreatLevel(10, 0,
  --       -- @param Wrapper.Unit#UNIT UnitObject The UNIT object in the UnitSet, that will be passed to the local function for evaluation.
  --       function(UnitObject)
  --         .. logic ..
  --       end
  --    )
  --
  function SET_UNIT:ForEachUnitPerThreatLevel(FromThreatLevel, ToThreatLevel, IteratorFunction, ...) -- R2.1 Threat Level implementation
    --self:F2(arg)

    local ThreatLevelSet = {}

    if self:Count() ~= 0 then
      for UnitName, UnitObject in pairs(self.Set) do
        local Unit = UnitObject -- Wrapper.Unit#UNIT

        local ThreatLevel = Unit:GetThreatLevel()
        ThreatLevelSet[ThreatLevel] = ThreatLevelSet[ThreatLevel] or {}
        ThreatLevelSet[ThreatLevel].Set = ThreatLevelSet[ThreatLevel].Set or {}
        ThreatLevelSet[ThreatLevel].Set[UnitName] = UnitObject
        --self:F({ ThreatLevel = ThreatLevel, ThreatLevelSet = ThreatLevelSet[ThreatLevel].Set })
      end

      local ThreatLevelIncrement = FromThreatLevel <= ToThreatLevel and 1 or -1

      for ThreatLevel = FromThreatLevel, ToThreatLevel, ThreatLevelIncrement do
        --self:F({ ThreatLevel = ThreatLevel })
        local ThreatLevelItem = ThreatLevelSet[ThreatLevel]
        if ThreatLevelItem then
          self:ForEach(IteratorFunction, arg, ThreatLevelItem.Set)
        end
      end
    end

    return self
  end

  --- Iterate the SET_UNIT and call an iterator function for each **alive** UNIT presence completely in a @{Core.Zone}, providing the UNIT and optional parameters to the called function.
  -- @param #SET_UNIT self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive UNIT in the SET_UNIT. The function needs to accept a UNIT parameter.
  -- @return #SET_UNIT self
  function SET_UNIT:ForEachUnitCompletelyInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Unit#UNIT UnitObject
      function(ZoneObject, UnitObject)
        if UnitObject:IsInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_UNIT and call an iterator function for each **alive** UNIT presence not in a @{Core.Zone}, providing the UNIT and optional parameters to the called function.
  -- @param #SET_UNIT self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive UNIT in the SET_UNIT. The function needs to accept a UNIT parameter.
  -- @return #SET_UNIT self
  function SET_UNIT:ForEachUnitNotInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Unit#UNIT UnitObject
      function(ZoneObject, UnitObject)
        if UnitObject:IsNotInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Returns map of unit types.
  -- @param #SET_UNIT self
  -- @return #map<#string,#number> A map of the unit types found. The key is the UnitTypeName and the value is the amount of unit types found.
  function SET_UNIT:GetUnitTypes()
    --self:F2()

    local MT = {} -- Message Text
    local UnitTypes = {}

    for UnitID, UnitData in pairs(self:GetSet()) do
      local TextUnit = UnitData -- Wrapper.Unit#UNIT
      if TextUnit:IsAlive() then
        local UnitType = TextUnit:GetTypeName()

        if not UnitTypes[UnitType] then
          UnitTypes[UnitType] = 1
        else
          UnitTypes[UnitType] = UnitTypes[UnitType] + 1
        end
      end
    end

    for UnitTypeID, UnitType in pairs(UnitTypes) do
      MT[#MT + 1] = UnitType .. " of " .. UnitTypeID
    end

    return UnitTypes
  end

  --- Returns a comma separated string of the unit types with a count in the  @{Core.Set}.
  -- @param #SET_UNIT self
  -- @return #string The unit types string
  function SET_UNIT:GetUnitTypesText()
    --self:F2()

    local MT = {} -- Message Text
    local UnitTypes = self:GetUnitTypes()

    for UnitTypeID, UnitType in pairs(UnitTypes) do
      MT[#MT + 1] = UnitType .. " of " .. UnitTypeID
    end

    return table.concat(MT, ", ")
  end

  --- Returns map of unit threat levels.
  -- @param #SET_UNIT self
  -- @return #table.
  function SET_UNIT:GetUnitThreatLevels()
    --self:F2()

    local UnitThreatLevels = {}

    for UnitID, UnitData in pairs(self:GetSet()) do
      local ThreatUnit = UnitData -- Wrapper.Unit#UNIT
      if ThreatUnit:IsAlive() then
        local UnitThreatLevel, UnitThreatLevelText = ThreatUnit:GetThreatLevel()
        local ThreatUnitName = ThreatUnit:GetName()

        UnitThreatLevels[UnitThreatLevel] = UnitThreatLevels[UnitThreatLevel] or {}
        UnitThreatLevels[UnitThreatLevel].UnitThreatLevelText = UnitThreatLevelText
        UnitThreatLevels[UnitThreatLevel].Units = UnitThreatLevels[UnitThreatLevel].Units or {}
        UnitThreatLevels[UnitThreatLevel].Units[ThreatUnitName] = ThreatUnit
      end
    end

    return UnitThreatLevels
  end

  --- Calculate the maximum A2G threat level of the SET_UNIT.
  -- @param #SET_UNIT self
  -- @return #number The maximum threat level
  function SET_UNIT:CalculateThreatLevelA2G()

    local MaxThreatLevelA2G = 0
    local MaxThreatText = ""
    for UnitName, UnitData in pairs(self:GetSet()) do
      local ThreatUnit = UnitData -- Wrapper.Unit#UNIT
      local ThreatLevelA2G, ThreatText = ThreatUnit:GetThreatLevel()
      if ThreatLevelA2G > MaxThreatLevelA2G then
        MaxThreatLevelA2G = ThreatLevelA2G
        MaxThreatText = ThreatText
      end
    end

    --self:F({ MaxThreatLevelA2G = MaxThreatLevelA2G, MaxThreatText = MaxThreatText })
    return MaxThreatLevelA2G, MaxThreatText

  end

  --- Get the center coordinate of the SET_UNIT.
  -- @param #SET_UNIT self
  -- @return Core.Point#COORDINATE The center coordinate of all the units in the set, including heading in degrees and speed in mps in case of moving units.
  function SET_UNIT:GetCoordinate()
    
    local function GetSetVec3(units)
      -- Init.
      local x=0 
      local y=0 
      local z=0 
      local n=0
      -- Loop over all units.
      for _,unit in pairs(units) do
        local vec3=nil --DCS#Vec3
        if unit and unit:IsAlive() then
          vec3 = unit:GetVec3()
        end
        if vec3 then
          -- Sum up posits.
          x=x+vec3.x
          y=y+vec3.y
          z=z+vec3.z
          -- Increase counter.
          n=n+1
        end
      end
      if n>0 then
        -- Average.
        local Vec3={x=x/n, y=y/n, z=z/n} --DCS#Vec3
        return Vec3
      end
      return nil
    end
    
    local Coordinate = nil
    local Vec3 = GetSetVec3(self.Set)
    if Vec3 then
      Coordinate = COORDINATE:NewFromVec3(Vec3)
    end

    if Coordinate then
      local heading = self:GetHeading() or 0
      local velocity = self:GetVelocity() or 0
      Coordinate:SetHeading(heading)
      Coordinate:SetVelocity(velocity)
      --self:T(UTILS.PrintTableToLog(Coordinate))
    end

    return Coordinate
  end

  --- Get the maximum velocity of the alive units in the SET_UNIT.
  -- @param #SET_UNIT self
  -- @return #number The speed in mps. Zero if no unit is alive or moving.
  function SET_UNIT:GetVelocity()

    local MaxVelocity = 0

    for UnitName, UnitData in pairs(self:GetSet()) do

      local Unit = UnitData -- Wrapper.Unit#UNIT

      if Unit:IsAlive() then
        local Velocity = Unit:GetVelocityMPS()
        MaxVelocity = math.max(MaxVelocity, Velocity)
      end
    end

    --self:F({ MaxVelocity = MaxVelocity })
    return MaxVelocity

  end

  --- Get the common heading of the moving alive units in the SET_UNIT.
  -- @param #SET_UNIT self
  -- @return #number Heading in degrees of the first moving unit, or `nil` if no unit is moving or the headings of the moving units differ by more than 5 degrees.
  function SET_UNIT:GetHeading()

    local HeadingSet = nil

    for UnitName, UnitData in pairs(self:GetSet()) do

      local Unit = UnitData -- Wrapper.Unit#UNIT

      if Unit:IsAlive() and Unit:GetVelocityMPS() ~= 0 then
        local Heading = Unit:GetHeading()
        if HeadingSet == nil then
          HeadingSet = Heading
        else
          local HeadingDiff = (HeadingSet - Heading + 180 + 360) % 360 - 180
          HeadingDiff = math.abs(HeadingDiff)
          if HeadingDiff > 5 then
            HeadingSet = nil
            break
          end
        end
      end
    end

    return HeadingSet

  end

  --- Returns if the @{Core.Set} has targets having a radar (of a given type).
  -- @param #SET_UNIT self
  -- @param DCS#Unit.RadarType RadarType
  -- @return #number The amount of radars in the Set with the given type
  function SET_UNIT:HasRadar(RadarType)
    --self:F2(RadarType)

    local RadarCount = 0
    for UnitID, UnitData in pairs(self:GetSet()) do
      local UnitSensorTest = UnitData -- Wrapper.Unit#UNIT
      local HasSensors
      if RadarType then
        HasSensors = UnitSensorTest:HasSensors(Unit.SensorType.RADAR, RadarType)
      else
        HasSensors = UnitSensorTest:HasSensors(Unit.SensorType.RADAR)
      end
      --self:T3(HasSensors)
      if HasSensors then
        RadarCount = RadarCount + 1
      end
    end

    return RadarCount
  end

  --- Returns if the @{Core.Set} has targets that can be SEADed.
  -- @param #SET_UNIT self
  -- @return #number The amount of SEADable units in the Set
  function SET_UNIT:HasSEAD()
    --self:F2()

    local SEADCount = 0
    for UnitID, UnitData in pairs(self:GetSet()) do
      local UnitSEAD = UnitData -- Wrapper.Unit#UNIT
      if UnitSEAD:IsAlive() then
        local UnitSEADAttributes = UnitSEAD:GetDesc().attributes

        local HasSEAD = UnitSEAD:HasSEAD()

        --self:T3(HasSEAD)
        if HasSEAD then
          SEADCount = SEADCount + 1
        end
      end
    end

    return SEADCount
  end

  --- Returns if the @{Core.Set} has ground targets.
  -- @param #SET_UNIT self
  -- @return #number The amount of ground targets in the Set.
  function SET_UNIT:HasGroundUnits()
    --self:F2()

    local GroundUnitCount = 0
    for UnitID, UnitData in pairs(self:GetSet()) do
      local UnitTest = UnitData -- Wrapper.Unit#UNIT
      if UnitTest:IsGround() then
        GroundUnitCount = GroundUnitCount + 1
      end
    end

    return GroundUnitCount
  end

  --- Returns if the @{Core.Set} has air targets.
  -- @param #SET_UNIT self
  -- @return #number The amount of air targets in the Set.
  function SET_UNIT:HasAirUnits()
    --self:F2()

    local AirUnitCount = 0
    for UnitID, UnitData in pairs(self:GetSet()) do
      local UnitTest = UnitData -- Wrapper.Unit#UNIT
      if UnitTest:IsAir() then
        AirUnitCount = AirUnitCount + 1
      end
    end

    return AirUnitCount
  end

  --- Returns if the @{Core.Set} has friendly ground units.
  -- @param #SET_UNIT self
  -- @return #number The amount of ground targets in the Set.
  function SET_UNIT:HasFriendlyUnits(FriendlyCoalition)
    --self:F2()

    local FriendlyUnitCount = 0
    for UnitID, UnitData in pairs(self:GetSet()) do
      local UnitTest = UnitData -- Wrapper.Unit#UNIT
      if UnitTest:IsFriendly(FriendlyCoalition) then
        FriendlyUnitCount = FriendlyUnitCount + 1
      end
    end

    return FriendlyUnitCount
  end



  ----- Iterate the SET_UNIT and call an iterator function for each **alive** player, providing the Unit of the player and optional parameters.
  -- @param #SET_UNIT self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_UNIT. The function needs to accept a UNIT parameter.
  ---- @return #SET_UNIT self
  -- function SET_UNIT:ForEachPlayer(IteratorFunction, ...)
  --  --self:F2(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.PlayersAlive)
  --
  --  return self
  -- end
  --
  --
  ----- Iterate the SET_UNIT and call an iterator function for each client, providing the Client to the function and optional parameters.
  -- @param #SET_UNIT self
  -- @param #function IteratorFunction The function that will be called when there is an alive player in the SET_UNIT. The function needs to accept a CLIENT parameter.
  ---- @return #SET_UNIT self
  -- function SET_UNIT:ForEachClient(IteratorFunction, ...)
  --  --self:F2(arg)
  --
  --  self:ForEach(IteratorFunction, arg, self.Clients)
  --
  --  return self
  -- end

  ---
  -- @param #SET_UNIT self
  -- @param Wrapper.Unit#UNIT MUnit
  -- @return #SET_UNIT self
  function SET_UNIT:IsIncludeObject(MUnit)
    --self:F2({MUnit})

    local MUnitInclude = false

    if MUnit:IsAlive() ~= nil then

      MUnitInclude = true

      if self.Filter.Active ~= nil then
        local MUnitActive = false
        if self.Filter.Active == false or (self.Filter.Active == true and MUnit:IsActive() == true) then
          MUnitActive = true
        end
        MUnitInclude = MUnitInclude and MUnitActive
      end

      if self.Filter.Coalitions and MUnitInclude then
        local MUnitCoalition = false
        for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
          --self:F({ "Coalition:", MUnit:GetCoalition(), self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
          if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName] == MUnit:GetCoalition() then
            MUnitCoalition = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitCoalition
      end

      if self.Filter.Categories and MUnitInclude then
        local MUnitCategory = false
        for CategoryID, CategoryName in pairs(self.Filter.Categories) do
          --self:T3({ "Category:", MUnit:GetDesc().category, self.FilterMeta.Categories[CategoryName], CategoryName })
          if self.FilterMeta.Categories[CategoryName] and self.FilterMeta.Categories[CategoryName] == MUnit:GetDesc().category then
            MUnitCategory = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitCategory
      end

      if self.Filter.Types and MUnitInclude then
        local MUnitType = false
        for TypeID, TypeName in pairs(self.Filter.Types) do
          --self:T3({ "Type:", MUnit:GetTypeName(), TypeName })
          if TypeName == MUnit:GetTypeName() then
            MUnitType = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitType
      end

      if self.Filter.Countries and MUnitInclude then
        local MUnitCountry = false
        for CountryID, CountryName in pairs(self.Filter.Countries) do
          --self:T3({ "Country:", MUnit:GetCountry(), CountryName })
          if country.id[CountryName] == MUnit:GetCountry() then
            MUnitCountry = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitCountry
      end

      if self.Filter.UnitPrefixes and MUnitInclude then
        local MUnitPrefix = false
        for UnitPrefixId, UnitPrefix in pairs(self.Filter.UnitPrefixes) do          
          if self:_SearchPattern(MUnit:GetName(), UnitPrefix, self.filterNoRegex, self.filterReplaceDash) then
            MUnitPrefix = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitPrefix
      end

      if self.Filter.RadarTypes and MUnitInclude then
        local MUnitRadar = false
        for RadarTypeID, RadarType in pairs(self.Filter.RadarTypes) do
          --self:T3({ "Radar:", RadarType })
          if MUnit:HasSensors(Unit.SensorType.RADAR, RadarType) == true then
            if MUnit:GetRadar() == true then -- This call is necessary to evaluate the SEAD capability.
              --self:T3("RADAR Found")
            end
            MUnitRadar = true
          end
        end
        MUnitInclude = MUnitInclude and MUnitRadar
      end

      if self.Filter.SEAD and MUnitInclude then
        local MUnitSEAD = false
        if MUnit:HasSEAD() == true then
          --self:T3("SEAD Found")
          MUnitSEAD = true
        end
        MUnitInclude = MUnitInclude and MUnitSEAD
      end
    end
    
    if self.Filter.Zones and MUnitInclude then
      local MGroupZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
        --self:T3("Zone:", ZoneName)
        if MUnit:IsInZone(Zone) then
          MGroupZone = true
        end
      end
      MUnitInclude = MUnitInclude  and MGroupZone
    end
    
    if self.Filter.Functions and MUnitInclude then
      local MUnitFunc = self:_EvalFilterFunctions(MUnit)
      MUnitInclude = MUnitInclude  and MUnitFunc
    end
    
    --self:T2(MUnitInclude)
    return MUnitInclude
  end

  --- Retrieve the type names of the @{Wrapper.Unit}s in the SET, delimited by an optional delimiter.
  -- @param #SET_UNIT self
  -- @param #string Delimiter (Optional) The delimiter, which is default a comma.
  -- @return #string The types of the @{Wrapper.Unit}s delimited.
  function SET_UNIT:GetTypeNames(Delimiter)

    Delimiter = Delimiter or ", "
    local TypeReport = REPORT:New()
    local Types = {}

    for UnitName, UnitData in pairs(self:GetSet()) do

      local Unit = UnitData -- Wrapper.Unit#UNIT
      local UnitTypeName = Unit:GetTypeName()

      if not Types[UnitTypeName] then
        Types[UnitTypeName] = UnitTypeName
        TypeReport:Add(UnitTypeName)
      end
    end

    return TypeReport:Text(Delimiter)
  end

  --- Iterate the SET_UNIT and set for each unit the default cargo bay weight limit.
  -- @param #SET_UNIT self
  -- @usage
  -- -- Set the default cargo bay weight limits of the carrier units.
  -- local MySetUnit = SET_UNIT:New()
  -- MySetUnit:SetCargoBayWeightLimit()
  function SET_UNIT:SetCargoBayWeightLimit()
    local Set = self:GetSet()
    for UnitID, UnitData in pairs(Set) do -- For each UNIT in SET_UNIT
      -- local UnitData = UnitData -- Wrapper.Unit#UNIT
      UnitData:SetCargoBayWeightLimit()
    end
  end

end

do -- SET_STATIC
  
  ---
  -- @type SET_STATIC
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the SET_STATIC class to build sets of Statics belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Static types
  --  * Starting with certain prefix strings.
  --
  -- ## SET_STATIC constructor
  --
  -- Create a new SET_STATIC object with the @{#SET_STATIC.New} method:
  --
  --    * @{#SET_STATIC.New}() creates a new SET_STATIC object.
  --
  -- ## Add or Remove STATIC(s) from SET_STATIC
  --
  -- STATICs can be added and removed using the @{Core.Set#SET_STATIC.AddStaticsByName} and @{Core.Set#SET_STATIC.RemoveStaticsByName} respectively.
  -- These methods take a single STATIC name or an array of STATIC names to be added or removed from SET_STATIC.
  --
  -- ## SET_STATIC filter criteria
  --
  -- You can set filter criteria to select static objects for the SET_STATIC.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_STATIC.FilterCoalitions}() builds the SET_STATIC with the statics belonging to the coalition(s).
  --    * @{#SET_STATIC.FilterCategories}() builds the SET_STATIC with the statics belonging to the category(ies).
  --    * @{#SET_STATIC.FilterTypes}() builds the SET_STATIC with the statics belonging to the static type(s).
  --    * @{#SET_STATIC.FilterCountries}() builds the SET_STATIC with the statics belonging to the country(ies).
  --    * @{#SET_STATIC.FilterPrefixes}() matches static object names.
  --    * @{#SET_STATIC.FilterZones}() builds the SET_STATIC with the statics within a @{Core.Zone#ZONE}.
  --    * @{#SET_STATIC.FilterFunction}() builds the SET_STATIC with a custom condition.
  --    
  -- Use @{#SET_STATIC.FilterOnce}() for a snapshot or @{#SET_STATIC.FilterStart}() for ongoing updates.
  --
  -- ## Tracking static object removals
  --
  -- With filtering active, the first `UnitLost`, `Dead`, `Crash` or `RemoveUnit` event for the current static removes it immediately.
  -- If another static spawns under the same name, a late event for the old DCS object leaves the replacement in the set.
  -- Use `OnAfterRemoved(From, Event, To, StaticName, StaticObject)` to access the removed STATIC.
  --
  -- ## SET_STATIC iterators
  --
  -- Once the filters have been defined and the SET_STATIC has been built, you can iterate the SET_STATIC with the available iterator methods.
  -- The iterator methods will walk the SET_STATIC set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_STATIC:
  --
  --   * @{#SET_STATIC.ForEachStatic}() calls a function for each static object in the set.
  --   * @{#SET_STATIC.ForEachStaticCompletelyInZone}() iterates the SET_STATIC and calls an iterator function for each **alive** STATIC presence completely in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
  --   * @{#SET_STATIC.ForEachStaticInZone}() iterates the SET_STATIC and calls an iterator function for each **alive** STATIC presence in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
  --   * @{#SET_STATIC.ForEachStaticNotInZone}() iterates the SET_STATIC and calls an iterator function for each **alive** STATIC presence not in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
  --
  -- ## SET_STATIC atomic methods
  --
  -- Various methods exist for a SET_STATIC to perform actions or calculations and retrieve results from the SET_STATIC:
  --
  --   * @{#SET_STATIC.GetTypeNames}() retrieves the type names of the @{Wrapper.Static}s in the SET, delimited by a comma.
  --
  -- ===
  -- @field #SET_STATIC SET_STATIC
  SET_STATIC = {
    ClassName = "SET_STATIC",
    Statics = {},
    Filter = {
      Coalitions = nil,
      Categories = nil,
      Types = nil,
      Countries = nil,
      StaticPrefixes = nil,
      Zones = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane = Unit.Category.AIRPLANE,
        helicopter = Unit.Category.HELICOPTER,
        -- DCS returns the unit categories in the static description. Ground statics have GROUND_UNIT.
        ground = Unit.Category.GROUND_UNIT,
        ship = Unit.Category.SHIP,
        structure = Unit.Category.STRUCTURE,
      },
    },
  }


  --- Gets the first static object in the set.
  -- @function [parent=#SET_STATIC] GetFirst
  -- @param #SET_STATIC self
  -- @return Wrapper.Static#STATIC The first STATIC, or `nil` if the set is empty.

  --- Creates an empty set of static objects.
  -- @param #SET_STATIC self
  -- @return #SET_STATIC The new set.
  -- @usage
  -- local depots = SET_STATIC:New():FilterPrefixes("Depot"):FilterStart()
  function SET_STATIC:New()

    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.STATICS)) -- Core.Set#SET_STATIC
    
    --- Filter the set once
    -- @function [parent=#SET_STATIC] FilterOnce
    -- @param #SET_STATIC self
    -- @return #SET_STATIC self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_STATIC] FilterSetRegex
    -- @param #SET_STATIC self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_STATIC self
    
    --- Builds a set of objects of same coalitions.
    -- Possible current coalitions are red, blue and neutral.
    -- @function [parent=#SET_STATIC] FilterCoalitions
    -- @param #SET_STATIC self
    -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" and coalition.side.RED, coalition.side.BLUE,coalition.side.NEUTRAL
    -- @param #boolean Clear If `true`, clear any previously defined filters.
    -- @return #SET_STATIC self
    
    return self
  end

  --- Add STATIC(s) to SET_STATIC.
  -- @param #SET_STATIC self
  -- @param Wrapper.Static#STATIC AddStatic A single STATIC.
  -- @return #SET_STATIC self
  function SET_STATIC:AddStatic(AddStatic)
    --self:F2(AddStatic:GetName())

    self:Add(AddStatic:GetName(), AddStatic)

    return self
  end

  --- Add STATIC(s) to SET_STATIC.
  -- @param #SET_STATIC self
  -- @param #string AddStaticNames A single name or an array of STATIC names.
  -- @return #SET_STATIC self
  function SET_STATIC:AddStaticsByName(AddStaticNames)

    local AddStaticNamesArray = (type(AddStaticNames) == "table") and AddStaticNames or { AddStaticNames }

    --self:T((AddStaticNamesArray)
    for AddStaticID, AddStaticName in pairs(AddStaticNamesArray) do
      self:Add(AddStaticName, STATIC:FindByName(AddStaticName))
    end

    return self
  end

  --- Remove STATIC(s) from SET_STATIC.
  -- @param Core.Set#SET_STATIC self
  -- @param Wrapper.Static#STATIC RemoveStaticNames A single name or an array of STATIC names.
  -- @return self
  function SET_STATIC:RemoveStaticsByName(RemoveStaticNames)

    local RemoveStaticNamesArray = (type(RemoveStaticNames) == "table") and RemoveStaticNames or { RemoveStaticNames }

    for RemoveStaticID, RemoveStaticName in pairs(RemoveStaticNamesArray) do
      self:Remove(RemoveStaticName)
    end

    return self
  end

  --- Looks up a static object in this set by name.
  -- @param #SET_STATIC self
  -- @param #string StaticName Name of the static object.
  -- @return Wrapper.Static#STATIC The stored STATIC, or `nil` if it is absent from the set.
  function SET_STATIC:FindStatic(StaticName)

    local StaticFound = self.Set[StaticName]
    return StaticFound
  end
  
  --- Builds a set of units of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_STATIC self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_STATIC self

  
   --- Builds a set of statics in zones.
  -- @param #SET_STATIC self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_STATIC self
  function SET_STATIC:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end

  --- Builds a set of statics out of categories.
  -- Possible current categories are plane, helicopter, ground, ship, structure.
  -- @param #SET_STATIC self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship", "structure".
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_STATIC self
  function SET_STATIC:FilterCategories(Categories, Clear)
    if Clear or not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    return self
  end

  --- Builds a set of units of defined unit types.
  -- Possible current types are those types known within DCS world.
  -- @param #SET_STATIC self
  -- @param #string Types Can take those type strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_STATIC self
  function SET_STATIC:FilterTypes(Types, Clear)
    if Clear or not self.Filter.Types then
      self.Filter.Types = {}
    end
    if type(Types) ~= "table" then
      Types = { Types }
    end
    for TypeID, Type in pairs(Types) do
      self.Filter.Types[Type] = Type
    end
    return self
  end
  
  --- [User] Add a custom condition function.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- @function [parent=#SET_STATIC] FilterFunction
  -- @param #SET_STATIC self
  -- @param #function ConditionFunction Receives the STATIC followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Condition function arguments if any.
  -- @return #SET_STATIC self
  -- @usage
  -- local statics = SET_STATIC:New():FilterCoalitions("blue")
  -- statics:FilterFunction(function(static)
  --   return static:GetName() ~= "Exclude Me"
  -- end):FilterOnce()
  
  --- Builds a set of units of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_STATIC self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_STATIC self
  function SET_STATIC:FilterCountries(Countries, Clear)
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Builds a set of STATICs that contain the given string in their name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all statics that **contain** the string. 
  -- @param #SET_STATIC self
  -- @param #string Prefixes The string pattern(s) that need to be contained in the static name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_STATIC self
  function SET_STATIC:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.StaticPrefixes then
      self.Filter.StaticPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.StaticPrefixes[Prefix] = Prefix
    end
    return self
  end

  --- Adds matching statics and tracks `Birth`, `UnitLost`, `Dead`, `Crash` and `RemoveUnit`.
  -- The default @{Wrapper.Static#STATIC.Destroy}() sends `RemoveUnit` before removing the DCS object.
  -- `Destroy(true)` sends `Crash` for statics classified as airplanes or helicopters and `Dead` for other statics.
  -- A silent `Destroy(false)` sends no event.
  -- @param #SET_STATIC self
  -- @return #SET_STATIC self
  function SET_STATIC:FilterStart()

    if _DATABASE then
      self:_FilterStart()
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.RemoveUnit, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.UnitLost, self._EventOnDeadOrCrash)
    end

    return self
  end

  --- Stops tracking static object events and keeps the current set members.
  -- @param #SET_STATIC self
  -- @return #SET_STATIC self
  function SET_STATIC:FilterStop()

    if _DATABASE then
      self:UnHandleEvent(EVENTS.Birth)
      self:UnHandleEvent(EVENTS.Dead)
      self:UnHandleEvent(EVENTS.Crash)
      self:UnHandleEvent(EVENTS.RemoveUnit)
      self:UnHandleEvent(EVENTS.UnitLost)
    end

    return self
  end

  --- Removes the static unless a different DCS object has taken its name.
  -- @param #SET_STATIC self
  -- @param Core.Event#EVENTDATA Event UnitLost, Dead, Crash or RemoveUnit event.
  function SET_STATIC:_EventOnDeadOrCrash(Event)
    local name = Event.IniDCSUnitName
    if not Event.IniDCSUnit or not self.Set[name] then
      return
    end

    -- A respawn can reuse the STATIC wrapper, so compare the native object IDs.
    if not _DATABASE:_IsReplaced(name, Event.IniDCSUnit.id_, StaticObject) then
      self:Remove(name)
    end
  end

  --- Counts the static objects in this set that are still alive.
  -- @param #SET_STATIC self
  -- @return #number The number of members for which `IsAlive()` returns `true`.
  function SET_STATIC:CountAlive()

    local Set = self:GetSet()

    local CountU = 0
    for UnitID, UnitData in pairs(Set) do
      if UnitData and UnitData:IsAlive() then
        CountU = CountU + 1
      end

    end

    return CountU
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_STATIC self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the STATIC
  -- @return #table The STATIC
  function SET_STATIC:AddInDatabase(Event)
    --self:F3({ Event })

    if Event.IniObjectCategory == Object.Category.STATIC then
      if not self.Database[Event.IniDCSUnitName] then
        self.Database[Event.IniDCSUnitName] = STATIC:Register(Event.IniDCSUnitName)
        --self:T(3(self.Database[Event.IniDCSUnitName])
      end
    end

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Looks up the event initiator in this set, even if it has already left the database.
  -- @param #SET_STATIC self
  -- @param Core.Event#EVENTDATA Event Event identifying the static by name.
  -- @return #string The initiator name from the event.
  -- @return Wrapper.Static#STATIC The stored STATIC, or `nil` if it is absent from the set.
  function SET_STATIC:FindInDatabase(Event)
    --self:F2({ Event.IniDCSUnitName, self.Set[Event.IniDCSUnitName], Event })

    return Event.IniDCSUnitName, self.Set[Event.IniDCSUnitName]
  end

  do -- Is Zone methods

    --- Check if at least one alive element of the SET_STATIC is in the Zone.
    -- @param #SET_STATIC self
    -- @param Core.Zone#ZONE Zone The Zone to be tested for.
    -- @return #boolean `true` if at least one alive static is in the zone.
    function SET_STATIC:IsPartiallyInZone(Zone)

      -- POSITIONABLE:IsInZone() works for all zone types and is false for a dead static.
      for StaticName, Static in pairs(self.Set) do
        if Static:IsInZone(Zone) then
          return true
        end
      end

      return false
    end

    --- Check if no alive element of the SET_STATIC is in the Zone.
    -- @param #SET_STATIC self
    -- @param Core.Zone#ZONE Zone The Zone to be tested for.
    -- @return #boolean `true` if no alive static is in the zone.
    function SET_STATIC:IsNotInZone(Zone)
      return not self:IsPartiallyInZone(Zone)
    end

    --- Iterate the SET_STATIC and call an iterator function for each STATIC in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
    -- For compatibility, a call without zone, i.e. with the iterator function as first argument, iterates over all statics like before and logs an error.
    -- @param #SET_STATIC self
    -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
    -- @param #function IteratorFunction The function that will be called when there is a STATIC in the zone. The function needs to accept a STATIC parameter.
    -- @return #SET_STATIC self
    function SET_STATIC:ForEachStaticInZone(ZoneObject, IteratorFunction, ...)
      --self:F2(arg)

      -- Old call without zone: the first argument is the iterator function, the others are its arguments.
      if type(ZoneObject) == "function" then
        self:E("SET_STATIC:ForEachStaticInZone - No zone given, iterating over all statics. Use ForEachStaticInZone(ZoneObject, IteratorFunction, ...).")
        local n = arg and arg.n or 0
        local Arguments = { IteratorFunction }
        for i = 1, n do
          Arguments[i + 1] = arg[i]
        end
        self:ForEach(ZoneObject, Arguments, self:GetSet())
        return self
      end

      self:ForEach(IteratorFunction, arg, self:GetSet(),
        -- @param Core.Zone#ZONE_BASE ZoneObject
        -- @param Wrapper.Static#STATIC StaticObject
        function(ZoneObject, StaticObject)
          if StaticObject:IsInZone(ZoneObject) then
            return true
          else
            return false
          end
        end, { ZoneObject })

      return self
    end

  end


  --- Iterate the SET_STATIC and call an iterator function for each **alive** STATIC, providing the STATIC and optional parameters.
  -- @param #SET_STATIC self
  -- @param #function IteratorFunction The function that will be called when there is an alive STATIC in the SET_STATIC. The function needs to accept a STATIC parameter.
  -- @return #SET_STATIC self
  function SET_STATIC:ForEachStatic(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_STATIC and call an iterator function for each **alive** STATIC presence completely in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
  -- @param #SET_STATIC self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive STATIC in the SET_STATIC. The function needs to accept a STATIC parameter.
  -- @return #SET_STATIC self
  function SET_STATIC:ForEachStaticCompletelyInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Static#STATIC StaticObject
      function(ZoneObject, StaticObject)
        if StaticObject:IsInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_STATIC and call an iterator function for each **alive** STATIC presence not in a @{Core.Zone}, providing the STATIC and optional parameters to the called function.
  -- @param #SET_STATIC self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive STATIC in the SET_STATIC. The function needs to accept a STATIC parameter.
  -- @return #SET_STATIC self
  function SET_STATIC:ForEachStaticNotInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Static#STATIC StaticObject
      function(ZoneObject, StaticObject)
        if StaticObject:IsNotInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Returns map of unit types.
  -- @param #SET_STATIC self
  -- @return #map<#string,#number> A map of the unit types found. The key is the StaticTypeName and the value is the amount of unit types found.
  function SET_STATIC:GetStaticTypes()
    --self:F2()

    local MT = {} -- Message Text
    local StaticTypes = {}

    for StaticID, StaticData in pairs(self:GetSet()) do
      local TextStatic = StaticData -- Wrapper.Static#STATIC
      if TextStatic:IsAlive() then
        local StaticType = TextStatic:GetTypeName()

        if not StaticTypes[StaticType] then
          StaticTypes[StaticType] = 1
        else
          StaticTypes[StaticType] = StaticTypes[StaticType] + 1
        end
      end
    end

    for StaticTypeID, StaticType in pairs(StaticTypes) do
      MT[#MT + 1] = StaticType .. " of " .. StaticTypeID
    end

    return StaticTypes
  end

  --- Returns a comma separated string of the unit types with a count in the  @{Core.Set}.
  -- @param #SET_STATIC self
  -- @return #string The unit types string
  function SET_STATIC:GetStaticTypesText()
    --self:F2()

    local MT = {} -- Message Text
    local StaticTypes = self:GetStaticTypes()

    for StaticTypeID, StaticType in pairs(StaticTypes) do
      MT[#MT + 1] = StaticType .. " of " .. StaticTypeID
    end

    return table.concat(MT, ", ")
  end

  --- Get the center coordinate of the SET_STATIC.
  -- @param #SET_STATIC self
  -- @return Core.Point#COORDINATE The center of the bounding box of all alive statics with velocity 0, or `nil` if no static is alive.
  function SET_STATIC:GetCoordinate()

    -- A dead static has no position.
    local Vec3 = self:_GetBoundingBoxCenterVec3(true)

    if Vec3 then
      local Coordinate = COORDINATE:NewFromVec3(Vec3)
      Coordinate:SetVelocity(0)
      return Coordinate
    end

    return nil
  end

  --- Get the maximum velocity of the SET_STATIC.
  -- @param #SET_STATIC self
  -- @return #number The speed in mps in case of moving units.
  function SET_STATIC:GetVelocity()

    return 0

  end

  --- Get the average heading of the SET_STATIC.
  -- @param #SET_STATIC self
  -- @return #number Heading Heading in degrees and speed in mps in case of moving units.
  function SET_STATIC:GetHeading()

    local HeadingSet = nil
    local MovingCount = 0

    for StaticName, StaticData in pairs(self:GetSet()) do

      local Static = StaticData -- Wrapper.Static#STATIC
      local Coordinate = Static:GetCoordinate()

      local Velocity = Coordinate:GetVelocity()
      if Velocity ~= 0 then
        local Heading = Coordinate:GetHeading()
        if HeadingSet == nil then
          HeadingSet = Heading
        else
          local HeadingDiff = (HeadingSet - Heading + 180 + 360) % 360 - 180
          HeadingDiff = math.abs(HeadingDiff)
          if HeadingDiff > 5 then
            HeadingSet = nil
            break
          end
        end
      end
    end

    return HeadingSet

  end

  --- Calculate the maximum A2G threat level of the SET_STATIC.
  -- @param #SET_STATIC self
  -- @return #number The maximum threatlevel
  function SET_STATIC:CalculateThreatLevelA2G()

    local MaxThreatLevelA2G = 0
    local MaxThreatText = ""
    for StaticName, StaticData in pairs(self:GetSet()) do
      local ThreatStatic = StaticData -- Wrapper.Static#STATIC
      local ThreatLevelA2G, ThreatText = ThreatStatic:GetThreatLevel()
      if ThreatLevelA2G > MaxThreatLevelA2G then
        MaxThreatLevelA2G = ThreatLevelA2G
        MaxThreatText = ThreatText
      end
    end

    --self:F({ MaxThreatLevelA2G = MaxThreatLevelA2G, MaxThreatText = MaxThreatText })
    return MaxThreatLevelA2G, MaxThreatText

  end

  ---
  -- @param #SET_STATIC self
  -- @param Wrapper.Static#STATIC MStatic
  -- @return #SET_STATIC self
  function SET_STATIC:IsIncludeObject(MStatic)
    --self:F2(MStatic)
    local MStaticInclude = true

    if self.Filter.Coalitions then
      local MStaticCoalition = false
      for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
        --self:T(3({ "Coalition:", MStatic:GetCoalition(), self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
        if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName] == MStatic:GetCoalition() then
          MStaticCoalition = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticCoalition
    end

    if self.Filter.Categories then
      local MStaticCategory = false
      -- Some database statics have no DCS object and no description, e.g. the M1 barrage balloon. They match no category.
      local MStaticDesc = MStatic:GetDesc()
      local MStaticDescCategory = MStaticDesc and MStaticDesc.category
      for CategoryID, CategoryName in pairs(self.Filter.Categories) do
        --self:T(3({ "Category:", MStaticDescCategory, self.FilterMeta.Categories[CategoryName], CategoryName })
        if MStaticDescCategory ~= nil and self.FilterMeta.Categories[CategoryName] == MStaticDescCategory then
          MStaticCategory = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticCategory
    end

    if self.Filter.Types then
      local MStaticType = false
      for TypeID, TypeName in pairs(self.Filter.Types) do
        --self:T(3({ "Type:", MStatic:GetTypeName(), TypeName })
        if TypeName == MStatic:GetTypeName() then
          MStaticType = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticType
    end

    if self.Filter.Countries then
      local MStaticCountry = false
      for CountryID, CountryName in pairs(self.Filter.Countries) do
        --self:T(3({ "Country:", MStatic:GetCountry(), CountryName })
        if country.id[CountryName] == MStatic:GetCountry() then
          MStaticCountry = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticCountry
    end

    if self.Filter.StaticPrefixes then
      local MStaticPrefix = false
      for StaticPrefixId, StaticPrefix in pairs(self.Filter.StaticPrefixes) do
        if self:_SearchPattern(MStatic:GetName(), StaticPrefix, self.filterNoRegex, self.filterReplaceDash) then
          MStaticPrefix = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticPrefix
    end
    
    if self.Filter.Zones then
      local MStaticZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
        --self:T(3("Zone:", ZoneName)
        if MStatic and MStatic:IsInZone(Zone) then
          MStaticZone = true
        end
      end
      MStaticInclude = MStaticInclude and MStaticZone
    end
    
    if self.Filter.Functions and MStaticInclude then
      local MClientFunc = self:_EvalFilterFunctions(MStatic)
      MStaticInclude = MStaticInclude and MClientFunc
    end
    
    --self:T(2(MStaticInclude)
    return MStaticInclude
  end

  --- Retrieve the type names of the @{Wrapper.Static}s in the SET, delimited by an optional delimiter.
  -- @param #SET_STATIC self
  -- @param #string Delimiter (Optional) The delimiter, which is default a comma.
  -- @return #string The types of the @{Wrapper.Static}s delimited.
  function SET_STATIC:GetTypeNames(Delimiter)

    Delimiter = Delimiter or ", "
    local TypeReport = REPORT:New()
    local Types = {}

    for StaticName, StaticData in pairs(self:GetSet()) do

      local Static = StaticData -- Wrapper.Static#STATIC
      local StaticTypeName = Static:GetTypeName()

      if not Types[StaticTypeName] then
        Types[StaticTypeName] = StaticTypeName
        TypeReport:Add(StaticTypeName)
      end
    end

    return TypeReport:Text(Delimiter)
  end

  --- Get the closest static of the set with respect to a given reference coordinate. Optionally, only statics of given coalitions are considered in the search.
  -- @param #SET_STATIC self
  -- @param Core.Point#COORDINATE Coordinate Reference Coordinate from which the closest static is determined.
  -- @return Wrapper.Static#STATIC The closest static (if any).
  -- @return #number Distance in meters to the closest static.
  function SET_STATIC:GetClosestStatic(Coordinate, Coalitions)
  
    local Set = self:GetSet()
    
    local dmin=math.huge
    local gmin=nil
    
    for GroupID, GroupData in pairs(Set) do -- For each STATIC in SET_STATIC
      local group=GroupData --Wrapper.Static#STATIC
      
      if group and group:IsAlive() and (Coalitions==nil or UTILS.IsAnyInTable(Coalitions, group:GetCoalition())) then
      
        local coord=group:GetCoord()
        
        -- Distance between ref. coordinate and group coordinate.
        local d=UTILS.VecDist3D(Coordinate, coord)
      
        if d<dmin then
          dmin=d
          gmin=group
        end
        
      end
    
    end
    
    return gmin, dmin
  end

end

do -- SET_CLIENT
  
  ---
  -- @type SET_CLIENT
  -- @field Core.Timer#TIMER ZoneTimer
  -- @field #number ZoneTimerInterval
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_CLIENT} class to build sets of units belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Client types
  --  * Starting with certain prefix strings.
  --
  -- ## 1) SET_CLIENT constructor
  --
  -- Create a new SET_CLIENT object with the @{#SET_CLIENT.New} method:
  --
  --    * @{#SET_CLIENT.New}() creates a new SET_CLIENT object.
  --
  -- ## 2) Add or Remove CLIENT(s) from SET_CLIENT
  --
  -- CLIENTs can be added and removed using the @{Core.Set#SET_CLIENT.AddClientsByName} and @{Core.Set#SET_CLIENT.RemoveClientsByName} respectively.
  -- These methods take a single CLIENT name or an array of CLIENT names to be added or removed from SET_CLIENT.
  --
  -- ## 3) SET_CLIENT filter criteria
  --
  -- You can set filter criteria to define the set of clients within the SET_CLIENT.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_CLIENT.FilterCoalitions}() builds the SET_CLIENT with the clients belonging to the coalition(s).
  --    * @{#SET_CLIENT.FilterCategories}() builds the SET_CLIENT with the clients belonging to the category(ies).
  --    * @{#SET_CLIENT.FilterTypes}() builds the SET_CLIENT with the clients belonging to the client type(s).
  --    * @{#SET_CLIENT.FilterCountries}() builds the SET_CLIENT with the clients belonging to the country(ies).
  --    * @{#SET_CLIENT.FilterPrefixes}() matches unit names. Use @{#SET_CLIENT.FilterPlayernames}() to match the current player's name.
  --    * @{#SET_CLIENT.FilterActive}() builds the SET_CLIENT with the clients that are only active. Clients that are inactive (late activation) won't be included in the set!
  --    * @{#SET_CLIENT.FilterZones}() builds the SET_CLIENT with the clients within a @{Core.Zone#ZONE}.
  --    * @{#SET_CLIENT.FilterFunction}() builds the SET_CLIENT with a custom condition.
  --    
  -- Once the filter criteria have been set for the SET_CLIENT, you can start filtering using:
  --
  --   * @{#SET_CLIENT.FilterStart}() starts the filtering of the clients **dynamically**.
  --   * @{#SET_CLIENT.FilterOnce}() filters the clients **once**.
  --
  -- ## 4) SET_CLIENT iterators
  --
  -- Once the filters have been defined and the SET_CLIENT has been built, you can iterate the SET_CLIENT with the available iterator methods.
  -- The iterator methods will walk the SET_CLIENT set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_CLIENT:
  --
  --   * @{#SET_CLIENT.ForEachClient}() calls a function for each client in the set.
  --
  -- ===
  -- @field #SET_CLIENT SET_CLIENT
  SET_CLIENT = {
    ClassName = "SET_CLIENT",
    Clients = {},
    Filter = {
      Coalitions = nil,
      Categories = nil,
      Types = nil,
      Countries = nil,
      ClientPrefixes = nil,
      Zones = nil,
      Playernames = nil,
      Callsigns = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane = Unit.Category.AIRPLANE,
        helicopter = Unit.Category.HELICOPTER,
        ground = Unit.Category.GROUND_UNIT,
        ship = Unit.Category.SHIP,
        structure = Unit.Category.STRUCTURE,
      },
    },
  }

  --- Creates a new SET_CLIENT object, building a set of clients belonging to a coalitions, categories, countries, types or with defined prefix names.
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT
  -- @usage
  -- -- Define a new SET_CLIENT Object. This DBObject will contain a reference to all Clients.
  -- DBObject = SET_CLIENT:New()
  function SET_CLIENT:New()
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.CLIENTS)) -- #SET_CLIENT

    self:FilterActive(false)
    
    --- Filter the set once
    -- @function [parent=#SET_CLIENT] FilterOnce
    -- @param #SET_CLIENT self
    -- @return #SET_CLIENT self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_CLIENT] FilterSetRegex
    -- @param #SET_CLIENT self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_CLIENT self
    
    --- Builds a set of objects of same coalitions.
    -- Possible current coalitions are red, blue and neutral.
    -- @function [parent=#SET_CLIENT] FilterCoalitions
    -- @param #SET_CLIENT self
    -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" and coalition.side.RED, coalition.side.BLUE,coalition.side.NEUTRAL
    -- @param #boolean Clear If `true`, clear any previously defined filters.
    -- @return #SET_CLIENT self
    
    return self
  end

  --- Add CLIENT(s) to SET_CLIENT.
  -- @param Core.Set#SET_CLIENT self
  -- @param #string AddClientNames A single name or an array of CLIENT names.
  -- @return self
  function SET_CLIENT:AddClientsByName(AddClientNames)

    local AddClientNamesArray = (type(AddClientNames) == "table") and AddClientNames or { AddClientNames }

    for AddClientID, AddClientName in pairs(AddClientNamesArray) do
      self:Add(AddClientName, CLIENT:FindByName(AddClientName))
    end

    return self
  end

  --- Remove CLIENT(s) from SET_CLIENT.
  -- @param Core.Set#SET_CLIENT self
  -- @param #table RemoveClientNames A single client name or CLIENT object, or an array of client names or CLIENT objects.
  -- @return self
  function SET_CLIENT:RemoveClientsByName(RemoveClientNames)

    -- A single CLIENT object is a table as well, so check for a class instance first.
    local RemoveClientNamesArray = RemoveClientNames
    if type(RemoveClientNames) ~= "table" or RemoveClientNames.ClassName then
      RemoveClientNamesArray = { RemoveClientNames }
    end

    for RemoveClientID, RemoveClient in pairs(RemoveClientNamesArray) do
      local RemoveClientName = RemoveClient
      if type(RemoveClient) == "table" then
        RemoveClientName = RemoveClient.ClientName
      end
      if RemoveClientName then
        self:Remove(RemoveClientName)
      end
    end

    return self
  end

  --- Finds a Client based on the Client Name.
  -- @param #SET_CLIENT self
  -- @param #string ClientName
  -- @return Wrapper.Client#CLIENT The found Client.
  function SET_CLIENT:FindClient(ClientName)

    local ClientFound = self.Set[ClientName]
    return ClientFound
  end

  --- Builds a set of clients of certain callsigns.
  -- @param #SET_CLIENT self
  -- @param #string Callsigns Can be a single string e.g. "Ford", or a table of strings e.g. {"Uzi","Enfield","Chevy"}. Refers to the callsigns as they can be set in the mission editor.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterCallsigns(Callsigns, Clear)
    if Clear or not self.Filter.Callsigns then
      self.Filter.Callsigns = {}
    end
    if type(Callsigns) ~= "table" then
      Callsigns = { Callsigns }
    end
    for callsignID, callsign in pairs(Callsigns) do
      self.Filter.Callsigns[callsign] = callsign
    end
    return self
  end

  --- Filters clients by matches in the current player's name using the options set by `FilterSetRegex()`.
  -- @param #SET_CLIENT self
  -- @param #string Playernames A single search string or a table of search strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterPlayernames(Playernames, Clear)
    if Clear or not self.Filter.Playernames then
      self.Filter.Playernames = {}
    end
    if type(Playernames) ~= "table" then
      Playernames = { Playernames }
    end
    for PlayernameID, playername in pairs(Playernames) do
      self.Filter.Playernames[playername] = playername
    end
    return self
  end
  
  --- Builds a set of clients of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_CLIENT self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_CLIENT self
  
  --- Builds a set of clients out of categories.
  -- Possible current categories are plane, helicopter, ground, ship.
  -- @param #SET_CLIENT self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship".
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterCategories(Categories, Clear)
    if Clear or not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    return self
  end

  --- Builds a set of clients of defined client types.
  -- Possible current types are those types known within DCS world.
  -- @param #SET_CLIENT self
  -- @param #string Types Can take those type strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterTypes(Types, Clear)
    if Clear or not self.Filter.Types then
      self.Filter.Types = {}
    end
    if type(Types) ~= "table" then
      Types = { Types }
    end
    for TypeID, Type in pairs(Types) do
      self.Filter.Types[Type] = Type
    end
    return self
  end

  --- Builds a set of clients of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_CLIENT self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterCountries(Countries, Clear)
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Filters clients by matches in the unit name. Use `FilterPlayernames()` to match the current player's name.
  -- @param #SET_CLIENT self
  -- @param #string Prefixes A single search string or a table of search strings. Matches can occur anywhere in the unit name.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.ClientPrefixes then
      self.Filter.ClientPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.ClientPrefixes[Prefix] = Prefix
    end
    return self
  end
  
  --- Builds a set of clients which belong to groups with certain **group names**.
  -- @param #SET_CLIENT self
  -- @param #string Prefixes The (partial) group names to look for. Can be anywhere in the group name. Can be a single string or a table of strings.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterGroupPrefixes(Prefixes)
    if type(Prefixes) == "string" then
      Prefixes = {Prefixes}
    end
    self:FilterFunction(
      function(unit,prefixes)
        local outcome = false
        if unit then
          local grp = unit:GetGroup()
          local gname = grp ~= nil and grp:GetName() or "none"
          for _,_fix in pairs(prefixes or {}) do
            -- Use the same pattern matching as the other prefix filters, see FilterSetRegex().
            if self:_SearchPattern(gname,_fix) then
              outcome = true
              break
            end
          end
        else
          return false
        end
        return outcome
      end, Prefixes
   )
    return self
  end

  --- Includes only clients that are active and alive when the activity filter is enabled.
  -- @param #SET_CLIENT self
  -- @param #boolean Active (Optional) Enable the activity filter. Defaults to `true`. Passing `false` disables this criterion.
  -- @return #SET_CLIENT self
  -- @usage
  -- local ClientSet = SET_CLIENT:New():FilterCoalitions("blue"):FilterActive():FilterOnce()
  -- -- Reapply the coalition filter with inactive clients included.
  -- ClientSet:FilterActive(false):FilterOnce()
  --
  function SET_CLIENT:FilterActive(Active)
    Active = Active or not (Active == false)
    self.Filter.Active = Active
    return self
  end

  --- Builds a set of units which exist and are alive.
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterAlive()
    self:FilterFunction(
      function(unit)
        if unit and unit:IsExist() and unit:IsAlive() then
          return true
        else
          return false
        end
      end
   )
    return self
  end


   --- Builds a set of clients in zones.
  -- @param #SET_CLIENT self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end

  --- [Internal] Private function for use of continous zone filter
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT self
  function SET_CLIENT:_ContinousZoneFilter()
    
    local Database = _DATABASE.CLIENTS
    
    for ObjectName, Object in pairs(Database) do
      -- Look up the set by name. IsInSet() searches the whole set for every object.
      local IsInclude = self:IsIncludeObject(Object)
      local IsInSet = self.Set[ObjectName] ~= nil
      if IsInclude and not IsInSet then
        self:Add(ObjectName, Object)
      elseif (not IsInclude) and IsInSet then
        self:Remove(ObjectName)
      end
    end
    
    return self
    
  end

  --- Set filter timer interval for FilterZones if using active filtering with FilterStart().
  -- @param #SET_CLIENT self
  -- @param #number Seconds (Optional) Seconds between check intervals, defaults to 30. **Caution** - do not be too agressive with timing! Groups are usually not moving fast enough
  -- to warrant a check of below 10 seconds.
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterZoneTimer(Seconds)
    self.ZoneTimerInterval = Seconds or 30
    return self
  end
  
  --- Stops the filtering.
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterStop()

    if _DATABASE then
      
      self:UnHandleEvent(EVENTS.Birth)
      self:UnHandleEvent(EVENTS.Dead)
      self:UnHandleEvent(EVENTS.Crash)
      -- PlayerEnterUnit is only handled for CA slots, see HandleCASlots().
      self:UnHandleEvent(EVENTS.PlayerEnterUnit)
      self:UnHandleEvent(EVENTS.PlayerLeaveUnit)
      
      -- Stop the zone timer independent of Filter.Zones, which FilterClear() removes.
      if self.ZoneTimer and self.ZoneTimer:IsRunning() then
        self.ZoneTimer:Stop()
      end
    end

    return self
  end

  --- Starts the filtering.
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT self
  function SET_CLIENT:FilterStart()

    if _DATABASE then
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      --self:HandleEvent(EVENTS.PlayerEnterUnit, self._EventPlayerEnterUnit)
      self:HandleEvent(EVENTS.PlayerLeaveUnit, self._EventPlayerLeaveUnit)
      if self.HandleCASlotsEnabled then
        -- Subscribe again after FilterStop(), if CA slots are handled.
        self:HandleEvent(EVENTS.PlayerEnterUnit, self._EventPlayerEnterUnit)
      end
      --self:SetEventPriority(1)
      if self.Filter.Zones then
        -- Reuse the zone timer. TIMER:Start() replaces the native timer of a running zone timer.
        self.ZoneTimer = self.ZoneTimer or TIMER:New(self._ContinousZoneFilter, self)
        local timing = self.ZoneTimerInterval or 30
        self.ZoneTimer:Start(timing,timing)
      end
      self:_FilterStart()
    end

    return self
  end
  
  --- Handle CA slots addition
  -- @param #SET_CLIENT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #SET_CLIENT self
  function SET_CLIENT:_EventPlayerEnterUnit(Event)
    --self:I("_EventPlayerEnterUnit")
    if Event.IniDCSUnit then
      if Event.IniObjectCategory == Object.Category.UNIT and Event.IniGroup and Event.IniGroup:IsGround() then
        -- CA Slot entered
        local ObjectName, Object = self:AddInDatabase(Event)
        --self:T((ObjectName, UTILS.PrintTableToLog(Object))
        if Object and self:IsIncludeObject(Object) then
          self:Add(ObjectName, Object)
        end
      end
    end
    return self
  end
  
  --- Handle CA slots removal
  -- @param #SET_CLIENT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #SET_CLIENT self
  function SET_CLIENT:_EventPlayerLeaveUnit(Event)
    --self:I("_EventPlayerLeaveUnit")
    if Event.IniDCSUnit then
      if Event.IniObjectCategory == Object.Category.UNIT and Event.IniGroup then --and Event.IniGroup:IsGround() then
        -- CA Slot left
        local ObjectName, Object = self:FindInDatabase(Event)
        if ObjectName then
          self:Remove(ObjectName)
        end
      end
    end
    return self
  end
  
  --- Make the SET handle CA slots **only** (GROUND units used by any player). Needs active filtering with `FilterStart()`
  -- @param #SET_CLIENT self
  -- @return #SET_CLIENT self
  function SET_CLIENT:HandleCASlots()
    -- Remember the CA slot handling, so that FilterStart() subscribes again after FilterStop().
    self.HandleCASlotsEnabled = true
    self:HandleEvent(EVENTS.PlayerEnterUnit,self._EventPlayerEnterUnit)
    --self:HandleEvent(EVENTS.PlayerLeaveUnit,self._EventPlayerLeaveUnit) -- Already set in :FilterStart()
    self:FilterFunction(function(client) if client and client:IsAlive() and client:IsGround() then return true else return false end end)
    return self
  end  

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_CLIENT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the CLIENT
  -- @return #table The CLIENT
  function SET_CLIENT:AddInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_CLIENT self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the CLIENT
  -- @return #table The CLIENT
  function SET_CLIENT:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_CLIENT and call an iterator function for each **alive** CLIENT, providing the CLIENT and optional parameters.
  -- @param #SET_CLIENT self
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_CLIENT. The function needs to accept a CLIENT parameter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:ForEachClient(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_CLIENT and call an iterator function for each **alive** CLIENT presence completely in a @{Core.Zone}, providing the CLIENT and optional parameters to the called function.
  -- @param #SET_CLIENT self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_CLIENT. The function needs to accept a CLIENT parameter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:ForEachClientInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Client#CLIENT ClientObject
      function(ZoneObject, ClientObject)
        if ClientObject:IsInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_CLIENT and call an iterator function for each **alive** CLIENT presence not in a @{Core.Zone}, providing the CLIENT and optional parameters to the called function.
  -- @param #SET_CLIENT self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_CLIENT. The function needs to accept a CLIENT parameter.
  -- @return #SET_CLIENT self
  function SET_CLIENT:ForEachClientNotInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Client#CLIENT ClientObject
      function(ZoneObject, ClientObject)
        if ClientObject:IsNotInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_CLIENT and count alive units.
  -- @param #SET_CLIENT self
  -- @return #number count
  function SET_CLIENT:CountAlive()

    local Set = self:GetSet()

    local CountU = 0
    for UnitID, UnitData in pairs(Set) do -- For each GROUP in SET_GROUP
      if UnitData and UnitData:IsAlive() then
        CountU = CountU + 1
      end

    end

    return CountU
  end
  
  
  --- Gets the alive set.
  -- @param #SET_CLIENT self
  -- @return #table Table of SET objects
  function SET_CLIENT:GetAliveSet()

    local AliveSet = {}

    -- Clean the Set before returning with only the alive Groups.
    for GroupName, GroupObject in pairs(self.Set) do      
      if GroupObject and GroupObject:IsAlive() then      
        AliveSet[GroupName] = GroupObject
      end
    end

    return AliveSet or {}
  end

  --- [User] Add a custom condition function.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- @function [parent=#SET_CLIENT] FilterFunction
  -- @param #SET_CLIENT self
  -- @param #function ConditionFunction Receives the CLIENT followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Condition function arguments if any.
  -- @return #SET_CLIENT self
  -- @usage
  --          -- Image you want to exclude a specific CLIENT from a SET:
  --          local groundset = SET_CLIENT:New():FilterCoalitions("blue"):FilterActive(true):FilterFunction(
  --          -- The function needs to take a UNIT object as first - and in this case, only - argument.
  --          function(client)
  --              local isinclude = true
  --              if client:GetPlayerName() == "Exclude Me" then isinclude = false end
  --              return isinclude
  --          end
  --         ):FilterOnce()
  --          BASE:I(groundset:Flush())


  ---
  -- @param #SET_CLIENT self
  -- @param Wrapper.Client#CLIENT MClient
  -- @return #SET_CLIENT self
  function SET_CLIENT:IsIncludeObject(MClient)
    --self:F2(MClient)

    local MClientInclude = true

    if MClient then
      local MClientName = MClient.UnitName

      if self.Filter.Active ~= nil then
        local MClientActive = false
        if self.Filter.Active == false or (self.Filter.Active == true and MClient:IsActive() == true and MClient:IsAlive() == true) then
          MClientActive = true
        end
        --self:T({ "Evaluated Active", MClientActive })
        MClientInclude = MClientInclude and MClientActive
      end

      if self.Filter.Coalitions and MClientInclude then
        local MClientCoalition = false
        for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
          local ClientCoalitionID = _DATABASE:GetCoalitionFromClientTemplate(MClientName)
          if ClientCoalitionID==nil and MClient:IsAlive()~=nil then
            ClientCoalitionID=MClient:GetCoalition()
          end
          --self:T3({ "Coalition:", ClientCoalitionID, self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
          if self.FilterMeta.Coalitions[CoalitionName] and ClientCoalitionID and self.FilterMeta.Coalitions[CoalitionName] == ClientCoalitionID then
            MClientCoalition = true
          end
        end
        --self:T({ "Evaluated Coalition", MClientCoalition })
        MClientInclude = MClientInclude and MClientCoalition
      end
      
      if self.Filter.Categories and MClientInclude then
        local MClientCategory = false
        for CategoryID, CategoryName in pairs(self.Filter.Categories) do
          local ClientCategoryID = _DATABASE:GetCategoryFromClientTemplate(MClientName)
          local UnitCategory = 0
          if ClientCategoryID==nil and MClient:IsExist() then
            ClientCategoryID,UnitCategory=MClient:GetCategory()
            --self:T3("Applying Category Workaround .. Outcome: Obj is "..tostring(ClientCategoryID).." Unit is "..tostring(UnitCategory))
            --self:T(3({ "Category:", UnitCategory, self.FilterMeta.Categories[CategoryName], CategoryName })
            if self.FilterMeta.Categories[CategoryName] and UnitCategory and self.FilterMeta.Categories[CategoryName] == UnitCategory then
              MClientCategory = true
            end
            --self:T3("Filter Outcome is "..tostring(MClientCategory))
          else
            --self:T3({ "Category:", ClientCategoryID, self.FilterMeta.Categories[CategoryName], CategoryName })
            if self.FilterMeta.Categories[CategoryName] and ClientCategoryID and self.FilterMeta.Categories[CategoryName] == ClientCategoryID then
              MClientCategory = true
            end
          end
        end
        --self:T({ "Evaluated Category", MClientCategory })
        MClientInclude = MClientInclude and MClientCategory
      end

      if self.Filter.Types and MClientInclude then
        local MClientType = false
        for TypeID, TypeName in pairs(self.Filter.Types) do
          --self:T3({ "Type:", MClient:GetTypeName(), TypeName })
          if TypeName == MClient:GetTypeName() then
            MClientType = true
          end
        end
        --self:T(({ "Evaluated Type", MClientType })
        MClientInclude = MClientInclude and MClientType
      end

      if self.Filter.Countries and MClientInclude then
        local MClientCountry = false
        for CountryID, CountryName in pairs(self.Filter.Countries) do
          local ClientCountryID = _DATABASE:GetCountryFromClientTemplate(MClientName)
          if ClientCountryID==nil and MClient:IsAlive()~=nil then
            ClientCountryID=MClient:GetCountry()
          end
          --self:T(3({ "Country:", ClientCountryID, country.id[CountryName], CountryName })
          if country.id[CountryName] and ClientCountryID and country.id[CountryName] == ClientCountryID then
            MClientCountry = true
          end
        end
        --self:T(({ "Evaluated Country", MClientCountry })
        MClientInclude = MClientInclude and MClientCountry
      end

      if self.Filter.ClientPrefixes and MClientInclude then
        local MClientPrefix = false
        for ClientPrefixId, ClientPrefix in pairs(self.Filter.ClientPrefixes) do
          if self:_SearchPattern(MClient.UnitName, ClientPrefix, self.filterNoRegex, self.filterReplaceDash) then          
            MClientPrefix = true
          end
        end
        MClientInclude = MClientInclude and MClientPrefix
      end

    if self.Filter.Zones and MClientInclude then
      local MClientZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
      --self:T3("Zone:", ZoneName)
      local unit = MClient:GetClientGroupUnit()
      if unit and unit:IsInZone(Zone) then
        MClientZone = true
      end
      end
      MClientInclude = MClientInclude and MClientZone
    end
    
    if self.Filter.Playernames and MClientInclude then
      local MClientPlayername = false
      local playername = MClient:GetPlayerName() or "Unknown"
      --self:T(playername)
      for _,_Playername in pairs(self.Filter.Playernames) do
        if playername and self:_SearchPattern(playername,_Playername,self.filterNoRegex, self.filterReplaceDash) then
          MClientPlayername = true
        end
      end
      --self:T({ "Evaluated Playername", MClientPlayername })
      MClientInclude = MClientInclude and MClientPlayername
    end
    
    if self.Filter.Callsigns and MClientInclude then
      local MClientCallsigns = false
      local callsign = MClient:GetCallsign()
      --self:I(callsign)
      for _,_Callsign in pairs(self.Filter.Callsigns) do
        if callsign and self:_SearchPattern(callsign,_Callsign, self.filterNoRegex, self.filterReplaceDash) then
          MClientCallsigns = true
        end
      end
      --self:T({ "Evaluated Callsign", MClientCallsigns })
      MClientInclude = MClientInclude and MClientCallsigns
    end
    
    if self.Filter.Functions and MClientInclude then
      local MClientFunc = self:_EvalFilterFunctions(MClient)
      MClientInclude = MClientInclude and MClientFunc
    end
    
  end
    --self:T2(MClientInclude)
    return MClientInclude
  end

end

do -- SET_PLAYER

  ---
  -- @type SET_PLAYER
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_PLAYER} class to build sets of units belonging to alive players:
  --
  -- ## SET_PLAYER constructor
  --
  -- Create a new SET_PLAYER object with the @{#SET_PLAYER.New} method:
  --
  --    * @{#SET_PLAYER.New}: Creates a new SET_PLAYER object.
  --
  -- ## SET_PLAYER filter criteria
  --
  -- You can set filter criteria to define the set of clients within the SET_PLAYER.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_PLAYER.FilterCoalitions}: Builds the SET_PLAYER with the clients belonging to the coalition(s).
  --    * @{#SET_PLAYER.FilterCategories}: Builds the SET_PLAYER with the clients belonging to the category(ies).
  --    * @{#SET_PLAYER.FilterTypes}: Builds the SET_PLAYER with the clients belonging to the client type(s).
  --    * @{#SET_PLAYER.FilterCountries}: Builds the SET_PLAYER with the clients belonging to the country(ies).
  --    * @{#SET_PLAYER.FilterPrefixes}: Builds the SET_PLAYER with the clients sharing the same string(s) in their unit/pilot name. **Attention!** LUA regular expression apply here, so special characters in names like minus, dot, hash (#) etc might lead to unexpected results. 
  -- Have a read through here to understand the application of regular expressions: [LUA regular expressions](https://riptutorial.com/lua/example/20315/lua-pattern-matching)
  --
  -- Once the filter criteria have been set for the SET_PLAYER, you can start filtering using:
  --
  --   * @{#SET_PLAYER.FilterStart}: Starts the filtering of the clients within the SET_PLAYER.
  --
  -- Planned filter criteria within development are (so these are not yet available):
  --
  --    * @{#SET_PLAYER.FilterZones}: Builds the SET_PLAYER with the clients within a @{Core.Zone#ZONE}.
  --
  -- ## SET_PLAYER iterators
  --
  -- Once the filters have been defined and the SET_PLAYER has been built, you can iterate the SET_PLAYER with the available iterator methods.
  -- The iterator methods will walk the SET_PLAYER set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_PLAYER:
  --
  --   * @{#SET_PLAYER.ForEachClient}: Calls a function for each alive client it finds within the SET_PLAYER.
  --
  -- ===
  -- @field #SET_PLAYER SET_PLAYER
  SET_PLAYER = {
    ClassName = "SET_PLAYER",
    Clients = {},
    Filter = {
      Coalitions = nil,
      Categories = nil,
      Types = nil,
      Countries = nil,
      ClientPrefixes = nil,
      Zones = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane = Unit.Category.AIRPLANE,
        helicopter = Unit.Category.HELICOPTER,
        ground = Unit.Category.GROUND_UNIT,
        ship = Unit.Category.SHIP,
        structure = Unit.Category.STRUCTURE,
      },
    },
  }

  --- Creates a new SET_PLAYER object, building a set of clients belonging to a coalitions, categories, countries, types or with defined prefix names.
  -- @param #SET_PLAYER self
  -- @return #SET_PLAYER
  -- @usage
  -- -- Define a new SET_PLAYER Object. This DBObject will contain a reference to all Clients.
  -- DBObject = SET_PLAYER:New()
  function SET_PLAYER:New()
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.PLAYERS))

    return self
  end

  --- Add CLIENT(s) to SET_PLAYER.
  -- @param Core.Set#SET_PLAYER self
  -- @param #string AddClientNames A single name or an array of CLIENT names.
  -- @return self
  function SET_PLAYER:AddClientsByName(AddClientNames)

    local AddClientNamesArray = (type(AddClientNames) == "table") and AddClientNames or { AddClientNames }

    for AddClientID, AddClientName in pairs(AddClientNamesArray) do
      self:Add(AddClientName, CLIENT:FindByName(AddClientName))
    end

    return self
  end

  --- Remove CLIENT(s) from SET_PLAYER.
  -- @param Core.Set#SET_PLAYER self
  -- @param Wrapper.Client#CLIENT RemoveClientNames A single name or an array of CLIENT names.
  -- @return self
  function SET_PLAYER:RemoveClientsByName(RemoveClientNames)

    local RemoveClientNamesArray = (type(RemoveClientNames) == "table") and RemoveClientNames or { RemoveClientNames }

    for RemoveClientID, RemoveClientName in pairs(RemoveClientNamesArray) do
      self:Remove(RemoveClientName.ClientName)
    end

    return self
  end

  --- Finds a Client based on the Player Name.
  -- @param #SET_PLAYER self
  -- @param #string PlayerName
  -- @return Wrapper.Client#CLIENT The found Client.
  function SET_PLAYER:FindClient(PlayerName)

    local ClientFound = self.Set[PlayerName]
    return ClientFound
  end
  
  --- Builds a set of clients of coalitions joined by specific players.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_PLAYER self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_PLAYER self
  
  --- Builds a set of players in zones.
  -- @param #SET_PLAYER self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterZones(Zones)
    if not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end
  

  --- Builds a set of clients out of categories joined by players.
  -- Possible current categories are plane, helicopter, ground, ship.
  -- @param #SET_PLAYER self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship".
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterCategories(Categories)
    if not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    return self
  end

  --- Builds a set of clients of defined client types joined by players.
  -- Possible current types are those types known within DCS world.
  -- @param #SET_PLAYER self
  -- @param #string Types Can take those type strings known within DCS world.
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterTypes(Types)
    if not self.Filter.Types then
      self.Filter.Types = {}
    end
    if type(Types) ~= "table" then
      Types = { Types }
    end
    for TypeID, Type in pairs(Types) do
      self.Filter.Types[Type] = Type
    end
    return self
  end

  --- Builds a set of clients of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_PLAYER self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterCountries(Countries)
    if not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Builds a set of PLAYERs that contain the given string in their unit/pilot name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all player clients that **contain** the string. 
  -- @param #SET_PLAYER self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the unit/pilot name. Can also be passed as a `#table` of strings.
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterPrefixes(Prefixes)
    if not self.Filter.ClientPrefixes then
      self.Filter.ClientPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.ClientPrefixes[Prefix] = Prefix
    end
    return self
  end

  --- Starts the filtering.
  -- @param #SET_PLAYER self
  -- @return #SET_PLAYER self
  function SET_PLAYER:FilterStart()

    if _DATABASE then
      self:_FilterStart()
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.PlayerLeaveUnit, self._EventOnDeadOrCrash)
    end

    return self
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_PLAYER self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the CLIENT
  -- @return #table The CLIENT
  function SET_PLAYER:AddInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_PLAYER self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the CLIENT
  -- @return #table The CLIENT
  function SET_PLAYER:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_PLAYER and call an iterator function for each **alive** CLIENT, providing the CLIENT and optional parameters.
  -- @param #SET_PLAYER self
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_PLAYER. The function needs to accept a CLIENT parameter.
  -- @return #SET_PLAYER self
  function SET_PLAYER:ForEachPlayer(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_PLAYER and call an iterator function for each **alive** CLIENT presence completely in a @{Core.Zone}, providing the CLIENT and optional parameters to the called function.
  -- @param #SET_PLAYER self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_PLAYER. The function needs to accept a CLIENT parameter.
  -- @return #SET_PLAYER self
  function SET_PLAYER:ForEachPlayerInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Client#CLIENT ClientObject
      function(ZoneObject, ClientObject)
        if ClientObject:IsInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  --- Iterate the SET_PLAYER and call an iterator function for each **alive** CLIENT presence not in a @{Core.Zone}, providing the CLIENT and optional parameters to the called function.
  -- @param #SET_PLAYER self
  -- @param Core.Zone#ZONE ZoneObject The Zone to be tested for.
  -- @param #function IteratorFunction The function that will be called when there is an alive CLIENT in the SET_PLAYER. The function needs to accept a CLIENT parameter.
  -- @return #SET_PLAYER self
  function SET_PLAYER:ForEachPlayerNotInZone(ZoneObject, IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet(),
      -- @param Core.Zone#ZONE_BASE ZoneObject
      -- @param Wrapper.Client#CLIENT ClientObject
      function(ZoneObject, ClientObject)
        if ClientObject:IsNotInZone(ZoneObject) then
          return true
        else
          return false
        end
      end, { ZoneObject })

    return self
  end

  ---
  -- @param #SET_PLAYER self
  -- @param Wrapper.Client#CLIENT MClient
  -- @return #SET_PLAYER self
  function SET_PLAYER:IsIncludeObject(MClient)
    --self:F2(MClient)

    local MClientInclude = true

    if MClient then
      local MClientName = MClient.UnitName

      if self.Filter.Coalitions and MClientInclude then
        local MClientCoalition = false
        for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
          local ClientCoalitionID = _DATABASE:GetCoalitionFromClientTemplate(MClientName)
          if ClientCoalitionID==nil and MClient:IsAlive()~=nil then
            ClientCoalitionID=MClient:GetCoalition()
          end
          --self:T(3({ "Coalition:", ClientCoalitionID, self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
          if self.FilterMeta.Coalitions[CoalitionName] and ClientCoalitionID and self.FilterMeta.Coalitions[CoalitionName] == ClientCoalitionID then
            MClientCoalition = true
          end
        end
        --self:T(({ "Evaluated Coalition", MClientCoalition })
        MClientInclude = MClientInclude and MClientCoalition
      end

      if self.Filter.Categories and MClientInclude then
        local MClientCategory = false
        for CategoryID, CategoryName in pairs(self.Filter.Categories) do
          local ClientCategoryID = _DATABASE:GetCategoryFromClientTemplate(MClientName)
          local UnitCategory = 0
          if ClientCategoryID==nil and MClient:IsExist() then
            ClientCategoryID,UnitCategory=MClient:GetCategory()
            --self:T(3({ "Category:", UnitCategory, self.FilterMeta.Categories[CategoryName], CategoryName })
            if self.FilterMeta.Categories[CategoryName] and UnitCategory and self.FilterMeta.Categories[CategoryName] == UnitCategory then
              MClientCategory = true
            end
          else
            --self:T(3({ "Category:", ClientCategoryID, self.FilterMeta.Categories[CategoryName], CategoryName })
            if self.FilterMeta.Categories[CategoryName] and ClientCategoryID and self.FilterMeta.Categories[CategoryName] == ClientCategoryID then
              MClientCategory = true
            end
          end
        end
        --self:T(({ "Evaluated Category", MClientCategory })
        MClientInclude = MClientInclude and MClientCategory
      end

      if self.Filter.Types then
        local MClientType = false
        for TypeID, TypeName in pairs(self.Filter.Types) do
          --self:T(3({ "Type:", MClient:GetTypeName(), TypeName })
          if TypeName == MClient:GetTypeName() then
            MClientType = true
          end
        end
        --self:T(({ "Evaluated Type", MClientType })
        MClientInclude = MClientInclude and MClientType
      end

      if self.Filter.Countries then
        local MClientCountry = false
        for CountryID, CountryName in pairs(self.Filter.Countries) do
          local ClientCountryID = _DATABASE:GetCountryFromClientTemplate(MClientName)
          --self:T(3({ "Country:", ClientCountryID, country.id[CountryName], CountryName })
          if country.id[CountryName] and country.id[CountryName] == ClientCountryID then
            MClientCountry = true
          end
        end
        --self:T(({ "Evaluated Country", MClientCountry })
        MClientInclude = MClientInclude and MClientCountry
      end

      if self.Filter.ClientPrefixes then
        local MClientPrefix = false
        for ClientPrefixId, ClientPrefix in pairs(self.Filter.ClientPrefixes) do
          if self:_SearchPattern(MClient.UnitName,ClientPrefix,self.filterNoRegex, self.filterReplaceDash) then
            MClientPrefix = true
          end
        end
        MClientInclude = MClientInclude and MClientPrefix
      end
    end
    
    if self.Filter.Zones then
      local MClientZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
        --self:T(3("Zone:", ZoneName)
        local unit = MClient:GetClientGroupUnit()
        if unit and unit:IsInZone(Zone) then
          MClientZone = true
        end
      end
      MClientInclude = MClientInclude and MClientZone
    end
    
    if self.Filter.Functions and MClientInclude then
      local MClientFunc = self:_EvalFilterFunctions(MClient)
      MClientInclude = MClientInclude and MClientFunc
    end
    
    --self:T(2(MClientInclude)
    return MClientInclude
  end

end

do -- SET_AIRBASE
  
  ---
  -- @type SET_AIRBASE
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_AIRBASE} class to build sets of airbases optionally belonging to certain:
  --
  --  * Coalitions
  --
  -- ## SET_AIRBASE constructor
  --
  -- Create a new SET_AIRBASE object with the @{#SET_AIRBASE.New} method:
  --
  --    * @{#SET_AIRBASE.New}() creates a new SET_AIRBASE object.
  --
  -- ## Add or Remove AIRBASEs from SET_AIRBASE
  --
  -- AIRBASEs can be added and removed using the @{Core.Set#SET_AIRBASE.AddAirbasesByName} and @{Core.Set#SET_AIRBASE.RemoveAirbasesByName} respectively.
  -- These methods take a single AIRBASE name or an array of AIRBASE names to be added or removed from SET_AIRBASE.
  --
  -- ## SET_AIRBASE filter criteria
  --
  -- You can set filter criteria to define the set of clients within the SET_AIRBASE.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_AIRBASE.FilterCoalitions}() builds the SET_AIRBASE with the airbases belonging to the coalition(s).
  --
  -- Once the filter criteria have been set for the SET_AIRBASE, you can start filtering using:
  --
  --   * @{#SET_AIRBASE.FilterStart}() starts the filtering of the airbases within the SET_AIRBASE.
  --
  -- ## SET_AIRBASE iterators
  --
  -- Once the filters have been defined and the SET_AIRBASE has been built, you can iterate the SET_AIRBASE with the available iterator methods.
  -- The iterator methods will walk the SET_AIRBASE set, and call for each airbase within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_AIRBASE:
  --
  --   * @{#SET_AIRBASE.ForEachAirbase}() calls a function for each airbase it finds within the SET_AIRBASE.
  --
  -- ===
  -- @field #SET_AIRBASE SET_AIRBASE
  SET_AIRBASE = {
    ClassName = "SET_AIRBASE",
    Airbases = {},
    Filter = {
      Coalitions = nil,
      Zones = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        airdrome = Airbase.Category.AIRDROME,
        helipad = Airbase.Category.HELIPAD,
        ship = Airbase.Category.SHIP,
      },
    },
  }

  --- Creates a new SET_AIRBASE object, building a set of airbases belonging to a coalitions and categories.
  -- @param #SET_AIRBASE self
  -- @return #SET_AIRBASE self
  -- @usage
  -- -- Define a new SET_AIRBASE Object. The DatabaseSet will contain a reference to all Airbases.
  -- DatabaseSet = SET_AIRBASE:New()
  function SET_AIRBASE:New()
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.AIRBASES))

    return self
  end

  --- Add an AIRBASE object to SET_AIRBASE.
  -- @param Core.Set#SET_AIRBASE self
  -- @param Wrapper.Airbase#AIRBASE airbase Airbase that should be added to the set.
  -- @return self
  function SET_AIRBASE:AddAirbase(airbase)

    self:Add(airbase:GetName(), airbase)

    return self
  end

  --- Add AIRBASEs to SET_AIRBASE.
  -- @param Core.Set#SET_AIRBASE self
  -- @param #string AddAirbaseNames A single name or an array of AIRBASE names.
  -- @return self
  function SET_AIRBASE:AddAirbasesByName(AddAirbaseNames)

    local AddAirbaseNamesArray = (type(AddAirbaseNames) == "table") and AddAirbaseNames or { AddAirbaseNames }

    for AddAirbaseID, AddAirbaseName in pairs(AddAirbaseNamesArray) do
      self:Add(AddAirbaseName, AIRBASE:FindByName(AddAirbaseName))
    end

    return self
  end

  --- Remove AIRBASEs from SET_AIRBASE.
  -- @param Core.Set#SET_AIRBASE self
  -- @param Wrapper.Airbase#AIRBASE RemoveAirbaseNames A single name or an array of AIRBASE names.
  -- @return self
  function SET_AIRBASE:RemoveAirbasesByName(RemoveAirbaseNames)

    local RemoveAirbaseNamesArray = (type(RemoveAirbaseNames) == "table") and RemoveAirbaseNames or { RemoveAirbaseNames }

    for RemoveAirbaseID, RemoveAirbaseName in pairs(RemoveAirbaseNamesArray) do
      self:Remove(RemoveAirbaseName)
    end

    return self
  end

  --- Finds a Airbase based on the Airbase Name.
  -- @param #SET_AIRBASE self
  -- @param #string AirbaseName
  -- @return Wrapper.Airbase#AIRBASE The found Airbase.
  function SET_AIRBASE:FindAirbase(AirbaseName)

    local AirbaseFound = self.Set[AirbaseName]
    return AirbaseFound
  end

  --- Finds an Airbase in range of a coordinate.
  -- @param #SET_AIRBASE self
  -- @param Core.Point#COORDINATE Coordinate
  -- @param #number Range
  -- @return Wrapper.Airbase#AIRBASE The found Airbase.
  function SET_AIRBASE:FindAirbaseInRange(Coordinate, Range)

    local AirbaseFound = nil

    for AirbaseName, AirbaseObject in pairs(self.Set) do

      local AirbaseCoordinate = AirbaseObject:GetCoordinate()
      local Distance = Coordinate:Get2DDistance(AirbaseCoordinate)

      --self:F({ Distance = Distance })

      if Distance <= Range then
        AirbaseFound = AirbaseObject
        break
      end

    end

    return AirbaseFound
  end

  --- Finds a random Airbase in the set.
  -- @param #SET_AIRBASE self
  -- @return Wrapper.Airbase#AIRBASE The found Airbase.
  function SET_AIRBASE:GetRandomAirbase()

    local RandomAirbase = self:GetRandom()
    --self:F({ RandomAirbase = RandomAirbase:GetName() })

    return RandomAirbase
  end
  
  --- Builds a set of airbases of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_AIRBASE self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_AIRBASE self

  --- Builds a set of airbases out of categories.
  -- Possible current categories are plane, helicopter, ground, ship.
  -- @param #SET_AIRBASE self
  -- @param #string Categories Can take the following values: "airdrome", "helipad", "ship".
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:FilterCategories(Categories, Clear)
    if Clear or not self.Filter.Categories then
      self.Filter.Categories = {}
    end
    if type(Categories) ~= "table" then
      Categories = { Categories }
    end
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    return self
  end
  
  --- Builds a set of airbase objects in zones.
  -- @param #SET_AIRBASE self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      --self:T((zonename)
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end  

  --- Starts the filtering.
  -- @param #SET_AIRBASE self
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:FilterStart()

    if _DATABASE then

      -- We use the BaseCaptured event, which is generated by DCS when a base got captured.
      self:HandleEvent(EVENTS.BaseCaptured)
      self:HandleEvent(EVENTS.Dead)

      -- We initialize the first set.
      for ObjectName, Object in pairs(self.Database) do
        if self:IsIncludeObject(Object) then
          self:Add(ObjectName, Object)
        else
          self:RemoveAirbasesByName(ObjectName)
        end
      end
    end

    return self
  end

  --- Stops the filtering.
  -- @param #SET_AIRBASE self
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:FilterStop()

    if _DATABASE then
      self:UnHandleEvent(EVENTS.BaseCaptured)
      self:UnHandleEvent(EVENTS.Dead)
    end

    return self
  end

  --- Base capturing event.
  -- @param #SET_AIRBASE self
  -- @param Core.Event#EVENT EventData
  function SET_AIRBASE:OnEventBaseCaptured(EventData)

    -- When a base got captured, we reevaluate the set.
    for ObjectName, Object in pairs(self.Database) do
      if self:IsIncludeObject(Object) then
        -- We add captured bases on yet in the set.
        self:Add(ObjectName, Object)
      else
        -- We remove captured bases that are not anymore part of the set.
        self:RemoveAirbasesByName(ObjectName)
      end
    end

  end

  --- Dead event.
  -- @param #SET_AIRBASE self
  -- @param Core.Event#EVENT EventData
  function SET_AIRBASE:OnEventDead(EventData)

    local airbaseName, airbase = self:FindInDatabase(EventData)

    if airbase and (airbase:IsShip() or airbase:IsHelipad()) then
      self:RemoveAirbasesByName(airbaseName)
    end

  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_AIRBASE self
  -- @param Core.Event#EVENTDATA Event Event data.
  -- @return #string The name of the AIRBASE.
  -- @return Wrapper.Airbase#AIRBASE The AIRBASE object.
  function SET_AIRBASE:AddInDatabase(Event)
    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_AIRBASE self
  -- @param Core.Event#EVENTDATA Event Event data.
  -- @return #string The name of the AIRBASE.
  -- @return Wrapper.Airbase#AIRBASE The AIRBASE object.
  function SET_AIRBASE:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_AIRBASE and call an iterator function for each AIRBASE, providing the AIRBASE and optional parameters.
  -- @param #SET_AIRBASE self
  -- @param #function IteratorFunction The function that will be called when there is an alive AIRBASE in the SET_AIRBASE. The function needs to accept a AIRBASE parameter.
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:ForEachAirbase(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Iterate the SET_AIRBASE while identifying the nearest @{Wrapper.Airbase#AIRBASE} from a @{Core.Point#COORDINATE}.
  -- @param #SET_AIRBASE self
  -- @param Core.Point#COORDINATE Coordinate A @{Core.Point#COORDINATE} object from where to evaluate the closest @{Wrapper.Airbase#AIRBASE}.
  -- @return Wrapper.Airbase#AIRBASE The closest @{Wrapper.Airbase#AIRBASE}.
  function SET_AIRBASE:FindNearestAirbaseFromPointVec2(Coordinate)
    --self:F2(Coordinate)

    local NearestAirbase = self:FindNearestObjectFromPointVec2(Coordinate)
    return NearestAirbase
  end

  ---
  -- @param #SET_AIRBASE self
  -- @param Wrapper.Airbase#AIRBASE MAirbase
  -- @return #SET_AIRBASE self
  function SET_AIRBASE:IsIncludeObject(MAirbase)
    --self:F2(MAirbase)

    local MAirbaseInclude = true

    if MAirbase then
      local MAirbaseName = MAirbase:GetName()

      if self.Filter.Coalitions then
        local MAirbaseCoalition = false
        for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
          local AirbaseCoalitionID = _DATABASE:GetCoalitionFromAirbase(MAirbaseName)
          --self:T(3({ "Coalition:", AirbaseCoalitionID, self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
          if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName] == AirbaseCoalitionID then
            MAirbaseCoalition = true
          end
        end
        --self:T(({ "Evaluated Coalition", MAirbaseCoalition })
        MAirbaseInclude = MAirbaseInclude and MAirbaseCoalition
      end

      if self.Filter.Categories and MAirbaseInclude then
        local MAirbaseCategory = false
        for CategoryID, CategoryName in pairs(self.Filter.Categories) do
          local AirbaseCategoryID = _DATABASE:GetCategoryFromAirbase(MAirbaseName)
          --self:T(3({ "Category:", AirbaseCategoryID, self.FilterMeta.Categories[CategoryName], CategoryName })
          if self.FilterMeta.Categories[CategoryName] and self.FilterMeta.Categories[CategoryName] == AirbaseCategoryID then
            MAirbaseCategory = true
          end
        end
        --self:T(({ "Evaluated Category", MAirbaseCategory })
        MAirbaseInclude = MAirbaseInclude and MAirbaseCategory
      end
      
      if self.Filter.Zones and MAirbaseInclude then
        local MAirbaseZone = false
        for ZoneName, Zone in pairs(self.Filter.Zones) do
          --self:T(("Zone:", ZoneName)
          local coord = MAirbase:GetCoordinate()
          if coord and Zone:IsCoordinateInZone(coord) then
            MAirbaseZone = true
          end
          --self:T(({ "Evaluated Zone", MSceneryZone })
        end
        MAirbaseInclude = MAirbaseInclude and MAirbaseZone
      end      
      
    end
    
    if self.Filter.Functions and MAirbaseInclude then
      local MClientFunc = self:_EvalFilterFunctions(MAirbase)
      MAirbaseInclude = MAirbaseInclude and MClientFunc
    end

    --self:T(2(MAirbaseInclude)
    return MAirbaseInclude
  end

end


do -- SET_ZONE
  
  ---
  -- @type SET_ZONE
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_ZONE} class to build sets of zones of various types.
  --
  -- ## SET_ZONE constructor
  --
  -- Create a new SET_ZONE object with the @{#SET_ZONE.New} method:
  --
  --    * @{#SET_ZONE.New}() creates a new SET_ZONE object.
  --
  -- ## Add or Remove ZONEs from SET_ZONE
  --
  -- ZONEs can be added and removed using the @{Core.Set#SET_ZONE.AddZonesByName} and @{Core.Set#SET_ZONE.RemoveZonesByName} respectively.
  -- These methods take a single ZONE name or an array of ZONE names to be added or removed from SET_ZONE.
  --
  -- ## SET_ZONE filter criteria
  --
  -- You can set filter criteria to build the collection of zones in SET_ZONE.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_ZONE.FilterPrefixes}() matches zone names.
  --
  -- Once the filter criteria have been set for the SET_ZONE, you can start filtering using:
  --
  --   * @{#SET_ZONE.FilterStart}() starts the filtering of the zones within the SET_ZONE.
  --
  -- ## SET_ZONE iterators
  --
  -- Once the filters have been defined and the SET_ZONE has been built, you can iterate the SET_ZONE with the available iterator methods.
  -- The iterator methods will walk the SET_ZONE set, and call for each airbase within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_ZONE:
  --
  --   * @{#SET_ZONE.ForEachZone}() calls a function for each zone it finds within the SET_ZONE.
  --
  -- ===
  -- @field #SET_ZONE SET_ZONE
  SET_ZONE = {
    ClassName = "SET_ZONE",
    Zones = {},
    Filter = {
      Prefixes = nil,
    },
      FilterMeta = {
    },
    Checktime = 5,
  }

  --- Creates a new SET_ZONE object, building a set of zones.
  -- @param #SET_ZONE self
  -- @return #SET_ZONE self
  -- @usage
  -- -- Define a new SET_ZONE Object. The DatabaseSet will contain a reference to all Zones.
  -- DatabaseSet = SET_ZONE:New()
  function SET_ZONE:New()
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.ZONES))
    
    --- Filter the set once
    -- @function [parent=#SET_ZONE] FilterOnce
    -- @param #SET_ZONE self
    -- @return #SET_ZONE self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_ZONE] FilterSetRegex
    -- @param #SET_ZONE self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_ZONE self
    
    return self
  end

  --- Add ZONEs by a search name to SET_ZONE.
  -- @param Core.Set#SET_ZONE self
  -- @param #string AddZoneNames A single name or an array of ZONE_BASE names.
  -- @return self
  function SET_ZONE:AddZonesByName(AddZoneNames)

    local AddZoneNamesArray = (type(AddZoneNames) == "table") and AddZoneNames or { AddZoneNames }

    for AddAirbaseID, AddZoneName in pairs(AddZoneNamesArray) do
      self:Add(AddZoneName, ZONE:FindByName(AddZoneName))
    end

    return self
  end

  --- Add ZONEs to SET_ZONE.
  -- @param Core.Set#SET_ZONE self
  -- @param Core.Zone#ZONE_BASE Zone A ZONE_BASE object.
  -- @return self
  function SET_ZONE:AddZone(Zone)

    self:Add(Zone:GetName(), Zone)

    return self
  end

  --- Remove ZONEs from SET_ZONE.
  -- @param Core.Set#SET_ZONE self
  -- @param Core.Zone#ZONE_BASE RemoveZoneNames A single name or an array of ZONE_BASE names.
  -- @return self
  function SET_ZONE:RemoveZonesByName(RemoveZoneNames)

    local RemoveZoneNamesArray = (type(RemoveZoneNames) == "table") and RemoveZoneNames or { RemoveZoneNames }

    for RemoveZoneID, RemoveZoneName in pairs(RemoveZoneNamesArray) do
      self:Remove(RemoveZoneName)
    end

    return self
  end

  --- Finds a Zone based on the Zone Name.
  -- @param #SET_ZONE self
  -- @param #string ZoneName
  -- @return Core.Zone#ZONE_BASE The found Zone.
  function SET_ZONE:FindZone(ZoneName)

    local ZoneFound = self.Set[ZoneName]
    return ZoneFound
  end

  --- Get a random zone from the set.
  -- @param #SET_ZONE self
  -- @param #number margin (Optional) Number of tries to find a zone. Default 100.
  -- @return Core.Zone#ZONE_BASE The random Zone.
  -- @return #nil if no zone in the collection or no zone was selected within margin tries.
  function SET_ZONE:GetRandomZone(margin)

    local margin = margin or 100
    if self:Count() ~= 0 then

      local Index = self.Index
      local ZoneFound = nil -- Core.Zone#ZONE_BASE

      -- Loop until a zone has been found.
      -- The :GetZoneMaybe() call will evaluate the probability for the zone to be selected.
      -- If the zone is not selected, then nil is returned by :GetZoneMaybe() and the loop continues!
      -- Stop after margin tries, so that zones with a low or zero probability cannot block the loop.
      local counter = 0
      while (not ZoneFound) and (counter < margin) do
        local ZoneRandom = math.random(1, #Index)
        ZoneFound = self.Set[Index[ZoneRandom]]:GetZoneMaybe()
        counter = counter + 1
      end

      return ZoneFound
    end

    return nil
  end

  --- Sets the zone's probability of being accepted on a draw by `GetRandomZone()`.
  -- @param #SET_ZONE self
  -- @param #string ZoneName The name of the zone in this set.
  -- @param #number ZoneProbability (Optional) Probability from `0` to `1`, where `1` is 100%. Defaults to `1`.
  function SET_ZONE:SetZoneProbability(ZoneName, ZoneProbability)
    local Zone = self:FindZone(ZoneName)
    Zone:SetZoneProbability(ZoneProbability)
  end

  --- Builds a set of ZONEs that contain the given string in their name.
  -- **ATTENTION!** Bad naming convention as this **does not** filter only **prefixes** but all zones that **contain** the string. 
  -- @param #SET_ZONE self
  -- @param #string Prefixes The string pattern(s) that need to be contained in the zone name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_ZONE self
  function SET_ZONE:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.Prefixes then
      self.Filter.Prefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.Prefixes[Prefix] = Prefix
    end
    return self
  end

  --- Starts the filtering.
  -- @param #SET_ZONE self
  -- @return #SET_ZONE self
  function SET_ZONE:FilterStart()

    if _DATABASE then

      -- We initialize the first set.
      for ObjectName, Object in pairs(self.Database) do
        if self:IsIncludeObject(Object) then
          self:Add(ObjectName, Object)
        else
          self:RemoveZonesByName(ObjectName)
        end
      end
    end

    self:HandleEvent(EVENTS.NewZone)
    self:HandleEvent(EVENTS.DeleteZone)

    return self
  end

  --- Stops the filtering for the defined collection.
  -- @param #SET_ZONE self
  -- @return #SET_ZONE self
  function SET_ZONE:FilterStop()

    self:UnHandleEvent(EVENTS.NewZone)
    self:UnHandleEvent(EVENTS.DeleteZone)

    return self
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_ZONE self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_ZONE:AddInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_ZONE self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_ZONE:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_ZONE and call an iterator function for each ZONE, providing the ZONE and optional parameters.
  -- @param #SET_ZONE self
  -- @param #function IteratorFunction The function that will be called when there is an alive ZONE in the SET_ZONE. The function needs to accept a AIRBASE parameter.
  -- @return #SET_ZONE self
  function SET_ZONE:ForEachZone(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Draw all zones in the set on the F10 map.
  -- @param #SET_ZONE self
  -- @param #number Coalition (Optional) Coalition: All=-1, Neutral=0, Red=1, Blue=2. Default -1=All.
  -- @param #table Color RGB color table {r, g, b}, e.g. {1,0,0} for red.
  -- @param #number Alpha (Optional) Transparency [0,1]. Default 1.
  -- @param #table FillColor (Optional) RGB color table {r, g, b}, e.g. {1,0,0} for red. Default is same as `Color` value.
  -- @param #number FillAlpha (Optional) Transparency [0,1]. Default 0.15.
  -- @param #number LineType (Optional) Line type: 0=No line, 1=Solid, 2=Dashed, 3=Dotted, 4=Dot dash, 5=Long dash, 6=Two dash. Default 1=Solid.
  -- @param #boolean ReadOnly (Optional) Mark is readonly and cannot be removed by users. Default false.
  -- @return #SET_ZONE self
  function SET_ZONE:DrawZone(Coalition, Color, Alpha, FillColor, FillAlpha, LineType, ReadOnly)
  
    for _,_zone in pairs(self.Set) do
      local zone=_zone --Core.Zone#ZONE
      zone:DrawZone(Coalition, Color, Alpha, FillColor, FillAlpha, LineType, ReadOnly)
    end

    return self
  end
  
  --- Get the average aggregated coordinate of this set of zones.
  -- @param #SET_ZONE self
  -- @return Core.Point#COORDINATE
  function SET_ZONE:GetAverageCoordinate()
    local x,y,z = 0,0,0
    local count = 0
    for _,_zone in pairs(self.Set) do
      local zone=_zone --Core.Zone#ZONE
      local vec3 = zone:GetVec3()
      x = x + vec3.x
      y = y + vec3.y
      z = z + vec3.z
      count = count + 1
    end
    if count > 1 then
      x = x/count
      y = y/count
      z = z/count
    end
    local coord = COORDINATE:New(x,y,z)
    return coord
  end

  --- Private function.
  -- @param #SET_ZONE self
  -- @param Core.Zone#ZONE_BASE MZone
  -- @return #SET_ZONE self
  function SET_ZONE:IsIncludeObject(MZone)
    --self:F2(MZone)

    local MZoneInclude = true

    if MZone then
      local MZoneName = MZone:GetName()

      if self.Filter.Prefixes then
        local MZonePrefix = false
        for ZonePrefixId, ZonePrefix in pairs(self.Filter.Prefixes) do
          if self:_SearchPattern(MZoneName, ZonePrefix, self.filterNoRegex, self.filterReplaceDash) then
            MZonePrefix = true
          end
        end
        MZoneInclude = MZoneInclude and MZonePrefix
      end
    end
    
    if self.Filter.Functions and MZoneInclude then
      local MClientFunc = self:_EvalFilterFunctions(MZone)
      MZoneInclude = MZoneInclude and MClientFunc
    end

    --self:T(2(MZoneInclude)
    return MZoneInclude
  end

  --- Handles the OnEventNewZone event for the Set.
  -- If the DATABASE already holds a zone with the same name, the set uses that zone, like the DATABASE, which keeps the first zone of a name.
  -- @param #SET_ZONE self
  -- @param Core.Event#EVENTDATA EventData
  function SET_ZONE:OnEventNewZone(EventData) -- R2.1

    --self:F({ "New Zone", EventData })

    local Zone = EventData.Zone
    if Zone and Zone.ZoneName then
      -- Use the zone of the DATABASE if the name is already taken, so that the set and the DATABASE hold the same zone.
      Zone = self.Database[Zone.ZoneName] or Zone
      if self:IsIncludeObject(Zone) then
        self:Add(Zone.ZoneName, Zone)
      end
    end
  end

  --- Handles the DeleteZone event and removes the deleted zone from the set, unless the zone has NoDestroy set.
  -- The zone is taken from the event, because the DATABASE has already removed it when this handler runs.
  -- Only the zone of the set is removed, not another instance with the same name.
  -- @param #SET_ZONE self
  -- @param Core.Event#EVENTDATA EventData
  function SET_ZONE:OnEventDeleteZone(EventData) -- R2.1
    --self:F3({ EventData })

    local Zone = EventData.Zone
    if Zone and Zone.ZoneName and not Zone.NoDestroy and self.Set[Zone.ZoneName] == Zone then
      self:Remove(Zone.ZoneName)
    end
  end

  --- Validate if a coordinate is in one of the zones in the set.
  -- Returns the ZONE object where the coordinate is located.
  -- If zones overlap, the first zone that validates the test is returned.
  -- @param #SET_ZONE self
  -- @param Core.Point#COORDINATE Coordinate The coordinate to be searched.
  -- @return Core.Zone#ZONE_BASE The zone (if any) that validates the coordinate location.
  function SET_ZONE:IsCoordinateInZone(Coordinate)

    for _, Zone in pairs(self:GetSet()) do
      local Zone = Zone -- Core.Zone#ZONE_BASE
      if Zone:IsCoordinateInZone(Coordinate) then
        return Zone
      end
    end

    return nil
  end
  
  --- Get the closest zone to a given coordinate.
  -- @param #SET_ZONE self
  -- @param Core.Point#COORDINATE Coordinate The reference coordinate from which the closest zone is determined.
  -- @return Core.Zone#ZONE_BASE The closest zone (if any).
  -- @return #number Distance to ref coordinate in meters.
  function SET_ZONE:GetClosestZone(Coordinate)

    local dmin=math.huge
    local zmin=nil
    for _, Zone in pairs(self:GetSet()) do
      local Zone = Zone -- Core.Zone#ZONE_BASE
      local d=Zone:Get2DDistance(Coordinate)
      if d<dmin then
        dmin=d
        zmin=Zone
      end
    end

    return zmin, dmin
  end  
  
  --- Set the check time for SET_ZONE:Trigger()
  -- @param #SET_ZONE self
  -- @param #number seconds (Optional) Check every seconds for objects entering or leaving the zone. Defaults to 5 secs.
  -- @return #SET_ZONE self
  function SET_ZONE:SetCheckTime(seconds)
    self.Checktime = seconds or 5
    return self
  end
  
  --- Start watching if the Object or Objects move into or out of our set of zones.
  -- @param #SET_ZONE self
  -- @param Wrapper.Controllable#CONTROLLABLE Objects Object or Objects to watch, can be of type UNIT, GROUP, CLIENT, or SET\_UNIT, SET\_GROUP, SET\_CLIENT
  -- @return #SET_ZONE self
  -- @usage
  --          -- Create a SET_GROUP and a SET_ZONE for this:
  -- 
  --          local groupset = SET_GROUP:New():FilterPrefixes("Aerial"):FilterStart()
  --          
  --          -- Trigger will check each zone of the SET_ZONE every 5 secs for objects entering or leaving from the groupset
  --          local zoneset = SET_ZONE:New():FilterPrefixes("Target Zone"):FilterOnce():Trigger(groupset)
  --          
  --          -- Draw zones on map so we see what's going on
  --          zoneset:ForEachZone(
  --            function(zone)
  --              zone:DrawZone(-1, {0,1,0}, Alpha, FillColor, FillAlpha, 4, ReadOnly)
  --            end 
  --         )
  --          
  --          -- This FSM function will be called for entering objects
  --          function zoneset:OnAfterEnteredZone(From,Event,To,Controllable,Zone)
  --            MESSAGE:New("Group "..Controllable:GetName() .. " entered zone "..Zone:GetName(),10,"Set Trigger"):ToAll()
  --          end
  --          
  --          -- This FSM function will be called for leaving objects
  --          function zoneset:OnAfterLeftZone(From,Event,To,Controllable,Zone)
  --            MESSAGE:New("Group "..Controllable:GetName() .. " left zone "..Zone:GetName(),10,"Set Trigger"):ToAll()
  --          end
  --          
  --          -- Stop watching after 1 hour
  --          zoneset:__TriggerStop(3600)
  --          -- Call :SetPartlyInside() on any zone (or SET_ZONE) if you want GROUPs to count as inside when any of their units enters even if they are far apart.
  --          -- Make sure to call :SetPartlyInside() before :Trigger()!.
  function SET_ZONE:Trigger(Objects)
    --self:I("Added Set_Zone Trigger")
    self:AddTransition("*","TriggerStart","TriggerRunning")
    self:AddTransition("*","EnteredZone","*")
    self:AddTransition("*","LeftZone","*")
    self:AddTransition("*","TriggerRunCheck","*")
    self:AddTransition("*","TriggerStop","TriggerStopped")
    self:TriggerStart()
    self.checkobjects = Objects
    if UTILS.IsInstanceOf(Objects,"SET_BASE") then
      self.objectset = Objects.Set
    else
      self.objectset = {Objects}
    end
    self:_TriggerCheck(true)
    self:__TriggerRunCheck(self.Checktime)
    return self
    
    ------------------------
    --- Pseudo Functions ---
    ------------------------
    
    --- Triggers the FSM event "TriggerStop". Stops the SET_ZONE Trigger.
    -- @function [parent=#SET_ZONE] TriggerStop
    -- @param #SET_ZONE self
  
    --- Triggers the FSM event "TriggerStop" after a delay. 
    -- @function [parent=#SET_ZONE] __TriggerStop
    -- @param #SET_ZONE self
    -- @param #number delay Delay in seconds.
    
    --- On After "EnteredZone" event. An observed object has entered the zone.
    -- @function [parent=#SET_ZONE] OnAfterEnteredZone
    -- @param #SET_ZONE self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Wrapper.Controllable#CONTROLLABLE Controllable The controllable entering the zone.
    -- @param Core.Zone#ZONE_BASE Zone The zone entered.
  
    --- On After "LeftZone" event. An observed object has left the zone.
    -- @function [parent=#SET_ZONE] OnAfterLeftZone
    -- @param #SET_ZONE self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Wrapper.Controllable#CONTROLLABLE Controllable The controllable leaving the zone.
    -- @param Core.Zone#ZONE_BASE Zone The zone left.
  end
  
  --- Toggle “partly-inside” handling for every zone in the set when those zones are used with :Trigger().
  -- * Call with no argument or **true** → enable for all.  
  -- * Call with **false** → disable again (handy if it was enabled before).
  -- @param #SET_ZONE self
  -- @return #SET_ZONE self
  function SET_ZONE:SetPartlyInside(state)
    for _,Zone in pairs(self.Set) do
        if Zone.SetPartlyInside then
            Zone:SetPartlyInside(state)
        end
    end
    return self
  end
  
  --- (Internal) Check if a trigger object is in a zone.
  -- With PartlyInside set on the zone, a GROUP is inside as soon as any of its units is inside. Otherwise the coordinate of the object is checked.
  -- @param #SET_ZONE self
  -- @param Wrapper.Controllable#CONTROLLABLE obj The object.
  -- @param Core.Zone#ZONE_BASE zone The zone.
  -- @return #boolean If true, the object is in the zone.
  function SET_ZONE:_IsTriggerObjectInZone(obj, zone)
    if zone.PartlyInside and obj.ClassName == "GROUP" then
      return obj:IsAnyInZone(zone) and true or false
    end
    return zone:IsCoordinateInZone(obj:GetCoordinate()) and true or false
  end

  --- (Internal) Check the assigned objects for being in/out of the zone
  -- @param #SET_ZONE self
  -- @param #boolean fromstart If true, do the init of the objects
  -- @return #SET_ZONE self
  function SET_ZONE:_TriggerCheck(fromstart)
    --self:I("_TriggerCheck | FromStart = "..tostring(fromstart))

    -- The in-zone state is kept per set and object name, so that triggers of other sets or zones with the same zone name do not interfere.
    if fromstart or not self.TriggerInZone then
      self.TriggerInZone = {}
    end

    if fromstart then
      for _,_object in pairs(self.objectset) do
        local obj = _object -- Wrapper.Controllable#CONTROLLABLE
        if obj and obj:IsAlive() then
          local TriggerInZone = {}
          self.TriggerInZone[obj:GetName()] = TriggerInZone
          for _,_zone in pairs(self.Set) do
            TriggerInZone[_zone.ZoneName] = self:_IsTriggerObjectInZone(obj, _zone)
            --self:I("Object "..obj:GetName().." is in zone = "..tostring(TriggerInZone[_zone.ZoneName]))
          end
        end
      end
    else
      for _,_object in pairs(self.objectset) do
        local obj = _object -- Wrapper.Controllable#CONTROLLABLE
        if obj and obj:IsAlive() then
          local ObjectName = obj:GetName()
          -- Check for pop-up objects
          if not self.TriggerInZone[ObjectName] then
            -- has not been tagged previously - wasn't in set!
            self.TriggerInZone[ObjectName] = {}
          end
          local TriggerInZone = self.TriggerInZone[ObjectName]
          for _,_zone in pairs(self.Set) do
            if not TriggerInZone[_zone.ZoneName] then
              -- has not been tagged previously - wasn't in set! 
              TriggerInZone[_zone.ZoneName] = false
            end
            -- is obj in this zone?
            local inzone = self:_IsTriggerObjectInZone(obj, _zone)
            --self:I("Object "..obj:GetName().." is in zone: "..tostring(inzone))
            if inzone and not TriggerInZone[_zone.ZoneName] then
              -- wasn't in zone before
              --self:I("Newly entered")
              self:__EnteredZone(0.5,obj,_zone)
              TriggerInZone[_zone.ZoneName] = true
            elseif (not inzone) and TriggerInZone[_zone.ZoneName] then
              -- has left the zone
              --self:I("Newly left")
              self:__LeftZone(0.5,obj,_zone)
              TriggerInZone[_zone.ZoneName] = false
            else
              --self:I("Not left or not entered, or something went wrong!")
            end
          end
        end
      end
    end 
    return self
  end
  
  --- (Internal) Check the assigned objects for being in/out of the zone
  -- @param #SET_ZONE self
  -- @param #string From
  -- @param #string Event
  -- @param #string to
  -- @return #SET_ZONE self
  function SET_ZONE:onafterTriggerRunCheck(From,Event,To)
    --self:I("onafterTriggerRunCheck")
    --self:I({From, Event, To})  
    if self:GetState() ~= "TriggerStopped" then
      self:_TriggerCheck()
      self:__TriggerRunCheck(self.Checktime)
    end
    return self
  end
end

do -- SET_ZONE_GOAL
  
  ---
  -- @type SET_ZONE_GOAL
  -- @extends Core.Set#SET_BASE

  --- A collection of ZONE_GOAL objects from `DATABASE.ZONES_GOAL`.
  -- When multiple objects are created with the same name, running and newly started sets both use the first registered instance.
  --
  -- ## SET_ZONE_GOAL constructor
  --
  -- Create a new SET_ZONE_GOAL object with the @{#SET_ZONE_GOAL.New} method:
  --
  --    * @{#SET_ZONE_GOAL.New}() creates a new SET_ZONE_GOAL object.
  --
  -- ## Add or Remove ZONEs from SET_ZONE_GOAL
  --
  -- Add a ZONE_GOAL object with @{Core.Set#SET_ZONE_GOAL.AddZone}().
  -- Remove one or more entries by name with @{Core.Set#SET_ZONE_GOAL.RemoveZonesByName}().
  --
  -- ## SET_ZONE_GOAL filter criteria
  --
  -- You can set filter criteria to build the collection of zones in SET_ZONE_GOAL.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_ZONE_GOAL.FilterPrefixes}() matches zone goal names.
  --
  -- `FilterStart()` reads registered zone goals and listens for zone-goal creation and deletion events.
  --
  --   * @{#SET_ZONE_GOAL.FilterStart}() starts the filtering of the zones within the SET_ZONE_GOAL.
  --
  -- ## SET_ZONE_GOAL iterators
  --
  -- Once the filters have been defined and the SET_ZONE_GOAL has been built, you can iterate the SET_ZONE_GOAL with the available iterator methods.
  -- Pass a callback to process each ZONE_GOAL object in the set.
  -- The following iterator methods are currently available within the SET_ZONE_GOAL:
  --
  --   * @{#SET_ZONE_GOAL.ForEachZone}() calls a function for each zone it finds within the SET_ZONE_GOAL.
  --
  -- ===
  -- @field #SET_ZONE_GOAL SET_ZONE_GOAL
  SET_ZONE_GOAL = {
    ClassName = "SET_ZONE_GOAL",
    Zones = {},
    Filter = {
      Prefixes = nil,
    },
      FilterMeta = {
    },
  }

  --- Creates a new SET_ZONE_GOAL object, building a set of zones.
  -- @param #SET_ZONE_GOAL self
  -- @return #SET_ZONE_GOAL self
  -- @usage
  -- -- Define a new SET_ZONE_GOAL Object. The DatabaseSet will contain a reference to all Zones.
  -- DatabaseSet = SET_ZONE_GOAL:New()
  function SET_ZONE_GOAL:New()
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.ZONES_GOAL))

    return self
  end

  --- Add ZONEs to SET_ZONE_GOAL.
  -- @param Core.Set#SET_ZONE_GOAL self
  -- @param Core.Zone#ZONE_BASE Zone A ZONE_BASE object.
  -- @return self
  function SET_ZONE_GOAL:AddZone(Zone)

    self:Add(Zone:GetName(), Zone)

    return self
  end

  --- Remove ZONEs from SET_ZONE_GOAL.
  -- @param Core.Set#SET_ZONE_GOAL self
  -- @param Core.Zone#ZONE_BASE RemoveZoneNames A single name or an array of ZONE_BASE names.
  -- @return self
  function SET_ZONE_GOAL:RemoveZonesByName(RemoveZoneNames)

    local RemoveZoneNamesArray = (type(RemoveZoneNames) == "table") and RemoveZoneNames or { RemoveZoneNames }

    for RemoveZoneID, RemoveZoneName in pairs(RemoveZoneNamesArray) do
      self:Remove(RemoveZoneName)
    end

    return self
  end

  --- Finds a Zone based on the Zone Name.
  -- @param #SET_ZONE_GOAL self
  -- @param #string ZoneName
  -- @return Core.Zone#ZONE_BASE The found Zone.
  function SET_ZONE_GOAL:FindZone(ZoneName)

    local ZoneFound = self.Set[ZoneName]
    return ZoneFound
  end

  --- Get a random zone from the set.
  -- @param #SET_ZONE_GOAL self
  -- @param #number margin (Optional) Number of tries to find a zone. Default 100.
  -- @return Core.Zone#ZONE_BASE The random Zone.
  -- @return #nil if no zone in the collection or no zone was selected within margin tries.
  function SET_ZONE_GOAL:GetRandomZone(margin)

    local margin = margin or 100
    if self:Count() ~= 0 then

      local Index = self.Index
      local ZoneFound = nil -- Core.Zone#ZONE_BASE

      -- Loop until a zone has been found.
      -- The :GetZoneMaybe() call will evaluate the probability for the zone to be selected.
      -- If the zone is not selected, then nil is returned by :GetZoneMaybe() and the loop continues!
      -- Stop after margin tries, so that zones with a low or zero probability cannot block the loop.
      local counter = 0
      while (not ZoneFound) and (counter < margin) do
        local ZoneRandom = math.random(1, #Index)
        ZoneFound = self.Set[Index[ZoneRandom]]:GetZoneMaybe()
        counter = counter + 1
      end

      return ZoneFound
    end

    return nil
  end

  --- Sets the zone goal's probability of being accepted on a draw by `GetRandomZone()`.
  -- @param #SET_ZONE_GOAL self
  -- @param #string ZoneName The name of the zone goal in this set.
  -- @param #number ZoneProbability (Optional) Probability from `0` to `1`, where `1` is 100%. Defaults to `1`.
  function SET_ZONE_GOAL:SetZoneProbability(ZoneName, ZoneProbability)
    local Zone = self:FindZone(ZoneName)
    Zone:SetZoneProbability(ZoneProbability)
  end

  --- Builds a set of ZONE_GOALs that contain the given string in their name.
  -- **ATTENTION!** Bad naming convention as this **does not** filter only **prefixes** but all zones that **contain** the string. 
  -- @param #SET_ZONE_GOAL self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the zone name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_ZONE_GOAL self
  function SET_ZONE_GOAL:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.Prefixes then
      self.Filter.Prefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.Prefixes[Prefix] = Prefix
    end
    return self
  end

  --- Starts the filtering.
  -- @param #SET_ZONE_GOAL self
  -- @return #SET_ZONE_GOAL self
  function SET_ZONE_GOAL:FilterStart()

    if _DATABASE then

      -- We initialize the first set.
      for ObjectName, Object in pairs(self.Database) do
        if self:IsIncludeObject(Object) then
          self:Add(ObjectName, Object)
        else
          self:RemoveZonesByName(ObjectName)
        end
      end
    end

    self:HandleEvent(EVENTS.NewZoneGoal)
    self:HandleEvent(EVENTS.DeleteZoneGoal)

    return self
  end

  --- Stops the filtering for the defined collection.
  -- @param #SET_ZONE_GOAL self
  -- @return #SET_ZONE_GOAL self
  function SET_ZONE_GOAL:FilterStop()

    self:UnHandleEvent(EVENTS.NewZoneGoal)
    self:UnHandleEvent(EVENTS.DeleteZoneGoal)

    return self
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_ZONE_GOAL:AddInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_ZONE_GOAL:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_ZONE_GOAL and call an iterator function for each ZONE, providing the ZONE and optional parameters.
  -- @param #SET_ZONE_GOAL self
  -- @param #function IteratorFunction The function that will be called when there is an alive ZONE in the SET_ZONE_GOAL. The function needs to accept a AIRBASE parameter.
  -- @return #SET_ZONE_GOAL self
  function SET_ZONE_GOAL:ForEachZone(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  ---
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Zone#ZONE_BASE MZone
  -- @return #SET_ZONE_GOAL self
  function SET_ZONE_GOAL:IsIncludeObject(MZone)
    --self:F2(MZone)

    local MZoneInclude = true

    if MZone then
      local MZoneName = MZone:GetName()

      if self.Filter.Prefixes then
        local MZonePrefix = false
        for ZonePrefixId, ZonePrefix in pairs(self.Filter.Prefixes) do
          if self:_SearchPattern(MZoneName, ZonePrefix, self.filterNoRegex, self.filterReplaceDash) then          
            MZonePrefix = true
          end
        end
        MZoneInclude = MZoneInclude and MZonePrefix
      end
    end
    
    if self.Filter.Functions and MZoneInclude then
      local MClientFunc = self:_EvalFilterFunctions(MZone)
      MZoneInclude = MZoneInclude and MClientFunc
    end

    --self:T(2(MZoneInclude)
    return MZoneInclude
  end

  --- Handles the NewZoneGoal event for the Set.
  -- If several zone goals have the same name, the set takes the instance the DATABASE holds, which is the first one.
  -- So a running set and a set started later contain the same object.
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Event#EVENTDATA EventData
  function SET_ZONE_GOAL:OnEventNewZoneGoal(EventData)

    local ZoneGoal = EventData.ZoneGoal
    if ZoneGoal and ZoneGoal.ZoneName then
      ZoneGoal = self.Database[ZoneGoal.ZoneName] or ZoneGoal
      if self:IsIncludeObject(ZoneGoal) then
        self:Add(ZoneGoal.ZoneName, ZoneGoal)
      end
    end
  end

  --- Handles the DeleteZoneGoal event and removes the deleted zone from the set, unless the zone has NoDestroy set.
  -- The zone is taken from the event, because the DATABASE has already removed it when this handler runs.
  -- Only the zone goal of the set is removed, not another instance with the same name.
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Event#EVENTDATA EventData
  function SET_ZONE_GOAL:OnEventDeleteZoneGoal(EventData) -- R2.1
    --self:F3({ EventData })

    local Zone = EventData.ZoneGoal
    if Zone and Zone.ZoneName and not Zone.NoDestroy and self.Set[Zone.ZoneName] == Zone then
      self:Remove(Zone.ZoneName)
    end
  end

  --- Validate if a coordinate is in one of the zones in the set.
  -- Returns the ZONE object where the coordiante is located.
  -- If zones overlap, the first zone that validates the test is returned.
  -- @param #SET_ZONE_GOAL self
  -- @param Core.Point#COORDINATE Coordinate The coordinate to be searched.
  -- @return Core.Zone#ZONE_BASE The zone that validates the coordinate location.
  -- @return #nil No zone has been found.
  function SET_ZONE_GOAL:IsCoordinateInZone(Coordinate)

    for _, Zone in pairs(self:GetSet()) do
      local Zone = Zone -- Core.Zone#ZONE_BASE
      if Zone:IsCoordinateInZone(Coordinate) then
        return Zone
      end
    end

    return nil
  end

end

do -- SET_OPSZONE
  
  ---
  -- @type SET_OPSZONE
  -- @extends Core.Set#SET_BASE

  --- A collection of OPSZONE objects from `DATABASE.OPSZONES`.
  -- When multiple OPSZONE objects are created with the same name, `DATABASE.OPSZONES` keeps the first one, so `FilterOnce()` and `FilterStart()` use the first instance.
  --
  -- ## SET_OPSZONE constructor
  --
  -- Create a new SET_OPSZONE object with the @{#SET_OPSZONE.New} method:
  --
  --    * @{#SET_OPSZONE.New}() creates a new SET_OPSZONE object.
  --
  -- ## Add or Remove ZONEs from SET_OPSZONE
  --
  -- Add an OPSZONE object with @{Core.Set#SET_OPSZONE.AddZone}().
  -- Remove one or more entries by name with @{Core.Set#SET_OPSZONE.RemoveZonesByName}().
  --
  -- ## SET_OPSZONE filter criteria
  --
  -- You can set filter criteria to build the collection of zones in SET_OPSZONE.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_OPSZONE.FilterPrefixes}() matches OPSZONE names.
  --
  -- `FilterStart()` reads registered OPSZONE objects and processes zone-goal events carrying an OPSZONE.
  -- `OPSZONE:New()` registers the OPSZONE in the DATABASE but raises no such event. An OPSZONE created after `FilterStart()` is therefore not added automatically.
  -- Add it with @{#SET_OPSZONE.AddZone}() or call @{#SET_OPSZONE.FilterOnce}() again.
  --
  --   * @{#SET_OPSZONE.FilterStart}() starts the filtering of the zones within the SET_OPSZONE.
  --
  -- ## SET_OPSZONE iterators
  --
  -- Once the filters have been defined and the SET_OPSZONE has been built, you can iterate the SET_OPSZONE with the available iterator methods.
  -- Pass a callback to process each OPSZONE object in the set.
  -- The following iterator methods are currently available within the SET_OPSZONE:
  --
  --   * @{#SET_OPSZONE.ForEachZone}() calls a function for each zone it finds within the SET_OPSZONE.
  --
  -- ===
  -- @field #SET_OPSZONE SET_OPSZONE
  SET_OPSZONE = {
    ClassName = "SET_OPSZONE",
    Zones = {},
    Filter = {
      Prefixes   = nil,
      Coalitions = nil,      
    },
    FilterMeta = {
      Coalitions = {
        red     = coalition.side.RED,
        blue    = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
    }, --FilterMeta
  }

  --- Creates a new SET_OPSZONE object, building a set of zones.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:New()
  
    -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.OPSZONES))
    
    --- Filter the set once
    -- @function [parent=#SET_OPSZONE] FilterOnce
    -- @param #SET_OPSZONE self
    -- @return #SET_OPSZONE self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_OPSZONE] FilterSetRegex
    -- @param #SET_OPSZONE self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_OPSZONE self
    
    return self
  end

  --- Add an OPSZONE to set.
  -- @param Core.Set#SET_OPSZONE self
  -- @param Ops.OpsZone#OPSZONE Zone The OPSZONE object.
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:AddZone(Zone)

    self:Add(Zone:GetName(), Zone)

    return self
  end 

  --- Remove ZONEs from SET_OPSZONE.
  -- @param Core.Set#SET_OPSZONE self
  -- @param #table RemoveZoneNames A single name or an array of OPSZONE names.
  -- @return #SET_OPSZONE  self
  function SET_OPSZONE:RemoveZonesByName(RemoveZoneNames)

    local RemoveZoneNamesArray = (type(RemoveZoneNames) == "table") and RemoveZoneNames or { RemoveZoneNames }
    
    --UTILS.EnsureTable(Object,ReturnNil)

    for RemoveZoneID, RemoveZoneName in pairs(RemoveZoneNamesArray) do
      self:Remove(RemoveZoneName)
    end

    return self
  end

  --- Finds a Zone based on its name.
  -- @param #SET_OPSZONE self
  -- @param #string ZoneName
  -- @return Ops.OpsZone#OPSZONE The found Zone.
  function SET_OPSZONE:FindZone(ZoneName)

    local ZoneFound = self.Set[ZoneName]
    
    return ZoneFound
  end

  --- Get a random zone from the set.
  -- @param #SET_OPSZONE self
  -- @param #number margin (Optional) Number of tries to find a zone. Default 100.
  -- @return Ops.OpsZone#OPSZONE The random Zone.
  -- @return #nil if no zone in the collection or no zone was selected within margin tries.
  function SET_OPSZONE:GetRandomZone(margin)

    local margin = margin or 100
    if self:Count() ~= 0 then

      local Index = self.Index
      local ZoneFound = nil -- Core.Zone#ZONE_BASE

      -- Loop until a zone has been found.
      -- The probability belongs to the zone of the OPSZONE. Its :GetZoneMaybe() call evaluates the probability for the zone to be selected.
      -- If the zone is not selected, then nil is returned by :GetZoneMaybe() and the loop continues!
      -- Stop after margin tries, so that zones with a low or zero probability cannot block the loop.
      local counter = 0
      while (not ZoneFound) and (counter < margin) do
        local ZoneRandom = math.random(1, #Index)
        local OpsZone = self.Set[Index[ZoneRandom]] --Ops.OpsZone#OPSZONE
        if OpsZone:GetZone():GetZoneMaybe() then
          ZoneFound = OpsZone
        end
        counter = counter + 1
      end

      return ZoneFound
    end

    return nil
  end

  --- Set a zone probability. The probability is set for the zone of the OPSZONE.
  -- @param #SET_OPSZONE self
  -- @param #string ZoneName The name of the zone.
  -- @param #number Probability The probability between 0 and 1. 0 = 0% and 1 = 100% probability.
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:SetZoneProbability(ZoneName, Probability)
    local OpsZone = self:FindZone(ZoneName) --Ops.OpsZone#OPSZONE
    OpsZone:GetZone():SetZoneProbability(Probability)
    return self
  end

  --- Builds a set of OPSZONEs that contain the given string in their name.
  -- **ATTENTION!** Bad naming convention as this **does not** filter only **prefixes** but all zones that **contain** the string. 
  -- @param #SET_OPSZONE self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the zone name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:FilterPrefixes(Prefixes, Clear)
  
    if Clear or not self.Filter.Prefixes then
      self.Filter.Prefixes = {}
    end
    
    Prefixes=UTILS.EnsureTable(Prefixes, false)
    
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.Prefixes[Prefix] = Prefix
    end
    
    return self
  end
   
  --- Builds a set of groups of coalitions. Possible current coalitions are red, blue and neutral.
  -- @param #SET_OPSZONE self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" or combinations as a table, for example `{"red", "neutral"}`.
  -- @return #SET_OPSZONE self

  --- Filters for the defined collection.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:FilterOnce()

    for ObjectName, Object in pairs(self.Database) do
    
      -- First remove the object (without creating an event).
      self:Remove(ObjectName, true)

      if self:IsIncludeObject(Object) then
        self:Add(ObjectName, Object)
      end
      
    end

    return self
  end
  
  --- Clear all filters. You still need to apply `FilterOnce()` to have an effect on the set.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:FilterClear()
  
    -- Clear the filters of this set instance.
    SET_BASE.FilterClear(self)

    return self
  end  


  --- Starts the filtering.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:FilterStart()

    if _DATABASE then

      -- We initialize the first set.
      for ObjectName, Object in pairs(self.Database) do
        if self:IsIncludeObject(Object) then
          self:Add(ObjectName, Object)
        else
          self:RemoveZonesByName(ObjectName)
        end
      end
    end

    self:HandleEvent(EVENTS.NewZoneGoal)
    self:HandleEvent(EVENTS.DeleteZoneGoal)

    return self
  end

  --- Stops the filtering for the defined collection.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:FilterStop()

    self:UnHandleEvent(EVENTS.NewZoneGoal)
    self:UnHandleEvent(EVENTS.DeleteZoneGoal)

    return self
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_OPSZONE self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_OPSZONE:AddInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_OPSZONE self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the AIRBASE
  -- @return #table The AIRBASE
  function SET_OPSZONE:FindInDatabase(Event)
    --self:F3({ Event })

    return Event.IniDCSUnitName, self.Database[Event.IniDCSUnitName]
  end

  --- Iterate the SET_OPSZONE and call an iterator function for each ZONE, providing the ZONE and optional parameters.
  -- @param #SET_OPSZONE self
  -- @param #function IteratorFunction The function that will be called when there is an alive ZONE in the SET_OPSZONE. The function needs to accept a AIRBASE parameter.
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:ForEachZone(IteratorFunction, ...)
    --self:F2(arg)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Private function that checks if an object is contained in the set or filtered.
  -- @param #SET_OPSZONE self
  -- @param Ops.OpsZone#OPSZONE MZone The OPSZONE object.
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:IsIncludeObject(MZone)
    --self:F2(MZone)

    local MZoneInclude = true

    if MZone then
    
      local MZoneName = MZone:GetName()

      if self.Filter.Prefixes then
      
        local MZonePrefix = false
        
        -- Loop over prefixes.
        for ZonePrefixId, ZonePrefix in pairs(self.Filter.Prefixes) do
        
          -- Prefix
          if self:_SearchPattern(MZoneName, ZonePrefix, self.filterNoRegex, self.filterReplaceDash) then
            MZonePrefix = true
            break --Break the loop as we found the prefix.
          end
          
        end
        
        MZoneInclude = MZoneInclude and MZonePrefix
      end
    
      -- Filter coalitions.
      if self.Filter.Coalitions then
      
        local MGroupCoalition = false
        
        local coalition=MZone:GetOwner()
        
        for _, CoalitionName in pairs(self.Filter.Coalitions) do
        
          if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName]==coalition then
            MGroupCoalition = true
            break -- Break the loop the coalition is contains.      
          end
          
        end
      
        MZoneInclude = MZoneInclude and MGroupCoalition
      end
    
    end    
    
    if self.Filter.Functions and MZoneInclude then
      local MClientFunc = self:_EvalFilterFunctions(MZone)
      MZoneInclude = MZoneInclude and MClientFunc
    end
    
    --self:T(2(MZoneInclude)
    return MZoneInclude
  end

  --- Handles the NewZoneGoal event for the Set.
  -- Only OPSZONE objects are added. Other zone goals, for example a ZONE_CAPTURE_COALITION with the same name, are ignored.
  -- If several OPSZONEs have the same name, the set takes the instance the DATABASE holds, which is the first one.
  -- @param #SET_OPSZONE self
  -- @param Core.Event#EVENTDATA EventData
  function SET_OPSZONE:OnEventNewZoneGoal(EventData)

    local OpsZone = EventData.ZoneGoal
    if OpsZone and OpsZone.ClassName == "OPSZONE" then
      local ZoneName = OpsZone:GetName()
      OpsZone = self.Database[ZoneName] or OpsZone
      if self:IsIncludeObject(OpsZone) then
        self:Add(ZoneName, OpsZone)
      end
    end
  end

  --- Handles the DeleteZoneGoal event and removes the deleted OPSZONE from the set, unless the zone has NoDestroy set.
  -- Only the OPSZONE object of the set is removed. Other zone goals with the same name are ignored.
  -- @param #SET_OPSZONE self
  -- @param Core.Event#EVENTDATA EventData
  function SET_OPSZONE:OnEventDeleteZoneGoal(EventData) -- R2.1
    --self:F3({ EventData })

    local OpsZone = EventData.ZoneGoal
    if OpsZone and OpsZone.ClassName == "OPSZONE" and not OpsZone.NoDestroy then
      local ZoneName = OpsZone:GetName()
      if self.Set[ZoneName] == OpsZone then
        self:Remove(ZoneName)
      end
    end
  end
  
  --- Start all opszones of the set.
  -- @param #SET_OPSZONE self
  -- @return #SET_OPSZONE self
  function SET_OPSZONE:Start()

    for _,_Zone in pairs(self:GetSet()) do
      local Zone = _Zone --Ops.OpsZone#OPSZONE
      if Zone:IsStopped() then
        Zone:Start()
      end
    end  

    return self
  end  

  --- Validate if a coordinate is in one of the zones in the set.
  -- Returns the ZONE object where the coordiante is located.
  -- If zones overlap, the first zone that validates the test is returned.
  -- @param #SET_OPSZONE self
  -- @param Core.Point#COORDINATE Coordinate The coordinate to be searched.
  -- @return Core.Zone#ZONE_BASE The zone that validates the coordinate location.
  -- @return #nil No zone has been found.
  function SET_OPSZONE:IsCoordinateInZone(Coordinate)

    for _,_Zone in pairs(self:GetSet()) do
      local Zone = _Zone --Ops.OpsZone#OPSZONE
      if Zone:GetZone():IsCoordinateInZone(Coordinate) then
        return Zone
      end
    end

    return nil
  end


  --- Get the closest OPSZONE from a given reference coordinate. Only started zones are considered.
  -- @param #SET_OPSZONE self
  -- @param Core.Point#COORDINATE Coordinate The reference coordinate from which the closest zone is determined.
  -- @param #table Coalitions Only consider the given coalition(s), *e.g.* `{coaliton.side.RED}` to find the closest red zone.
  -- @return Ops.OpsZone#OPSZONE The closest OPSZONE (if any).
  -- @return #number Distance to ref coordinate in meters.
  function SET_OPSZONE:GetClosestZone(Coordinate, Coalitions)
   
    Coalitions=UTILS.EnsureTable(Coalitions, true)

    local dmin=math.huge --#number
    local zmin=nil       --Ops.OpsZone#OPSZONE
    
    for _,_opszone in pairs(self:GetSet()) do
      local opszone=_opszone --Ops.OpsZone#OPSZONE
            
      local coal=opszone:GetOwner()
      
      if opszone:IsStarted() and (Coalitions==nil or (Coalitions and UTILS.IsInTable(Coalitions, coal))) then
      
        -- Get 2D distance.
        local d=opszone:GetZone():Get2DDistance(Coordinate)
        
        if d<dmin then        
          dmin=d
          zmin=opszone
        end
        
      end
    end

    return zmin, dmin
  end  

end


do -- SET_OPSGROUP
  
  ---
  -- @type SET_OPSGROUP
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the @{Core.Set#SET_OPSGROUP} class to build sets of OPS groups belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Contain a certain string pattern
  --
  -- ## SET_OPSGROUP constructor
  --
  -- Create a new SET_OPSGROUP object with the @{#SET_OPSGROUP.New} method:
  --
  --    * @{#SET_OPSGROUP.New}() creates a new SET_OPSGROUP object.
  --
  -- ## Add or Remove GROUP(s) from SET_OPSGROUP
  --
  -- GROUPS can be added and removed using the @{Core.Set#SET_OPSGROUP.AddGroupsByName} and @{Core.Set#SET_OPSGROUP.RemoveGroupsByName} respectively.
  -- These methods take a single GROUP name or an array of GROUP names to be added or removed from SET_OPSGROUP.
  --
  -- ## SET_OPSGROUP filter criteria
  --
  -- You can set filter criteria to define the set of groups within the SET_OPSGROUP.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_OPSGROUP.FilterCoalitions}() builds the SET_OPSGROUP with the groups belonging to the coalition(s).
  --    * @{#SET_OPSGROUP.FilterCategories}() builds the SET_OPSGROUP with the groups belonging to the category(ies).
  --    * @{#SET_OPSGROUP.FilterCountries}() builds the SET_OPSGROUP with the groups belonging to the country(ies).
  --    * @{#SET_OPSGROUP.FilterPrefixes}() matches group names.
  --    * @{#SET_OPSGROUP.FilterActive}() builds the SET_OPSGROUP with the groups that are only active. Groups that are inactive (late activation) won't be included in the set!
  --
  -- For the Category Filter, extra methods have been added:
  --
  --    * @{#SET_OPSGROUP.FilterCategoryAirplane}() builds the SET_OPSGROUP from airplanes.
  --    * @{#SET_OPSGROUP.FilterCategoryHelicopter}() builds the SET_OPSGROUP from helicopters.
  --    * @{#SET_OPSGROUP.FilterCategoryGround}() builds the SET_OPSGROUP from ground vehicles or infantry.
  --    * @{#SET_OPSGROUP.FilterCategoryShip}() builds the SET_OPSGROUP from ships.
  --
  --
  -- Once the filter criteria have been set for the SET_OPSGROUP, you can start filtering using:
  --
  --    * @{#SET_OPSGROUP.FilterStart}() filters GROUP objects and keeps the corresponding OPSGROUP members up to date.
  --    * @{#SET_BASE.FilterOnce}() applies the filters once without starting event handling.
  --
  --
  -- ## SET_OPSGROUP iterators
  --
  -- Once the filters have been defined and the SET_OPSGROUP has been built, you can iterate the SET_OPSGROUP with the available iterator methods.
  -- The iterator methods will walk the SET_OPSGROUP set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_OPSGROUP:
  --
  --   * @{#SET_OPSGROUP.ForEachGroup}() calls a function for each OPS group in the set.
  --
  -- ## Tracking OPS group removals
  --
  -- After @{#SET_OPSGROUP.FilterStart}(), the set handles `UnitLost`, `Dead`, `Crash` and `RemoveUnit`.
  -- The OPSGROUP stays in the set while @{Wrapper.Group#GROUP.HasUnits}() finds an existing unit, including an inactive one.
  -- If the unit still exists during the event, the set schedules a check with a delay of 0.01 seconds.
  -- Multiple events for the same member share the pending check. @{#SET_OPSGROUP.FilterStop}() cancels it.
  -- Calling `opsGroup:GetGroup():Destroy(false)` on the underlying GROUP sends no removal event.
  --
  -- The `OnAfterRemoved` callback receives the OPSGROUP that was in the set.
  --
  --        local SetHelicopter = SET_OPSGROUP:New():FilterPrefixes("Helicopter"):FilterStart()
  --
  --        function SetHelicopter:OnAfterRemoved(From, Event, To, GroupName, OpsGroup)
  --          self:I("OPS group removed from the set: " .. GroupName)
  --        end
  --
  --
  -- ===
  -- 
  -- @field #SET_OPSGROUP SET_OPSGROUP
  -- 
  SET_OPSGROUP = {
    ClassName = "SET_OPSGROUP",
    Filter = {
      Coalitions    = nil,
      Categories    = nil,
      Countries     = nil,
      GroupPrefixes = nil,
    },
    FilterMeta = {
      Coalitions = {
        red     = coalition.side.RED,
        blue    = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      },
      Categories = {
        plane      = Group.Category.AIRPLANE,
        helicopter = Group.Category.HELICOPTER,
        ground     = Group.Category.GROUND,
        ship       = Group.Category.SHIP,
      },
    }, -- FilterMeta
  }


  --- Creates an empty set of OPS groups. Inactive groups are eligible for inclusion by default.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP The new set.
  function SET_OPSGROUP:New()

    -- Inherit SET_BASE.
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.GROUPS)) -- #SET_OPSGROUP

    self.PendingGroupChecks = {}
    self:FilterActive(false)

    return self
  end

  --- Gets a **new** set that only contains alive groups.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:GetAliveSet()

    local AliveSet = SET_OPSGROUP:New()

    -- Clean the Set before returning with only the alive Groups.
    for GroupName, GroupObject in pairs(self.Set) do    
      local GroupObject=GroupObject --Wrapper.Group#GROUP
      
      if GroupObject and GroupObject:IsAlive() then      
        AliveSet:Add(GroupName, GroupObject)
      end
    end

    return AliveSet.Set or {}
  end
  
  --- Adds a GROUP or OPSGROUP object in the @{Core.Set#SET_OPSGROUP}, using a given ObjectName as the index.
  -- A GROUP is converted to an OPSGROUP.
  -- @param #SET_OPSGROUP self
  -- @param #string ObjectName The name of the object.
  -- @param Core.Base#BASE Object The GROUP or OPSGROUP object.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:Add(ObjectName, Object)
    --self:T(({ ObjectName = ObjectName, Object = Object })

    -- Without an object, e.g. AddGroupsByName() with an unknown name, there is nothing to add.
    if Object == nil then
      self:E("SET_OPSGROUP:Add - No object found for name " .. tostring(ObjectName))
      return self
    end

    -- Ensure that the existing element is removed from the Set before a new one is inserted to the Set
    if self.Set[ObjectName] then
      self:Remove(ObjectName, true)
    end
    
    local object=nil --Ops.OpsGroup#OPSGROUP
    if Object:IsInstanceOf("GROUP") then
    
      ---
      -- GROUP Object
      ---
    
      -- Fist, look up in the DATABASE if an OPSGROUP already exists.
      object=_DATABASE:FindOpsGroup(ObjectName)
    
      if not object then
      
        if Object:IsShip() then
          object=NAVYGROUP:New(Object)
        elseif Object:IsGround() then
          object=ARMYGROUP:New(Object)
        elseif Object:IsAir() then
          object=FLIGHTGROUP:New(Object)
        else
          env.error("ERROR: Unknown category of group object!")
        end
      end
      
    elseif Object:IsInstanceOf("OPSGROUP") then
      -- We already have an OPSGROUP.
      object=Object
    else
      env.error("ERROR: Object must be a GROUP or OPSGROUP!")
    end

    -- No OPSGROUP could be created.
    if object == nil then
      return self
    end
    
    -- Add object to set.
    self.Set[ObjectName]=object

    -- Add Object name to Index.
    table.insert(self.Index, ObjectName)

    -- Trigger Added event.
    self:Added(ObjectName, object)

    return self
  end
  
  --- Adds a @{Core.Base#BASE} object in the @{Core.Set#SET_BASE}, using the Object Name as the index.
  -- @param #SET_BASE self
  -- @param Ops.OpsGroup#OPSGROUP Object Ops group
  -- @return Core.Base#BASE The added BASE Object.
  function SET_OPSGROUP:AddObject(Object)
    self:Add(Object.groupname, Object)
  end  

  --- Add a GROUP or OPSGROUP object to the set.
  -- **NOTE** that an OPSGROUP is automatically created from the GROUP if it does not exist already.
  -- @param Core.Set#SET_OPSGROUP self
  -- @param Wrapper.Group#GROUP group The GROUP which should be added to the set. Can also be given as an #OPSGROUP object.
  -- @return Core.Set#SET_OPSGROUP self
  function SET_OPSGROUP:AddGroup(group)
  
    local groupname=group:GetName()
    
    self:Add(groupname, group)

    return self
  end

  --- Add GROUP(s) or OPSGROUP(s) to the set.
  -- @param Core.Set#SET_OPSGROUP self
  -- @param #string AddGroupNames A single name or an array of GROUP names.
  -- @return Core.Set#SET_OPSGROUP self
  function SET_OPSGROUP:AddGroupsByName(AddGroupNames)

    local AddGroupNamesArray = (type(AddGroupNames) == "table") and AddGroupNames or { AddGroupNames }

    for AddGroupID, AddGroupName in pairs(AddGroupNamesArray) do
      self:Add(AddGroupName, GROUP:FindByName(AddGroupName))
    end

    return self
  end

  --- Remove GROUP(s) or OPSGROUP(s) from the set.
  -- @param Core.Set#SET_OPSGROUP self
  -- @param Wrapper.Group#GROUP RemoveGroupNames A single name or an array of GROUP names.
  -- @return Core.Set#SET_OPSGROUP self
  function SET_OPSGROUP:RemoveGroupsByName(RemoveGroupNames)

    local RemoveGroupNamesArray = (type(RemoveGroupNames) == "table") and RemoveGroupNames or { RemoveGroupNames }

    for RemoveGroupID, RemoveGroupName in pairs(RemoveGroupNamesArray) do
      self:Remove(RemoveGroupName)
    end

    return self
  end

  --- Iterate the SET_OPSGROUP and count how many GROUPs and UNITs are alive.
  -- @param #SET_GROUP self
  -- @return #number The number of GROUPs alive.
  -- @return #number The number of UNITs alive.
  function SET_OPSGROUP:CountAlive()
    local CountG = 0
    local CountU = 0

    local Set = self:GetSet()

    for GroupID, GroupData in pairs(Set) do -- For each GROUP in SET_GROUP
      if GroupData and GroupData:IsAlive() then
        CountG = CountG + 1
        -- Count Units.
        CountU = CountU + GroupData:GetGroup():CountAliveUnits()
      end

    end

    return CountG, CountU
  end

  --- Finds an OPSGROUP based on the group name.
  -- @param #SET_OPSGROUP self
  -- @param #string GroupName Name of the group.
  -- @return Ops.OpsGroup#OPSGROUP The found OPSGROUP (FLIGHTGROUP, ARMYGROUP or NAVYGROUP) or `#nil` if the group is not in the set.
  function SET_OPSGROUP:FindGroup(GroupName)
    local GroupFound = self.Set[GroupName]
    return GroupFound
  end
  
  --- Finds a FLIGHTGROUP based on the group name.
  -- @param #SET_OPSGROUP self
  -- @param #string GroupName Name of the group.
  -- @return Ops.FlightGroup#FLIGHTGROUP The found FLIGHTGROUP or `#nil` if the group is not in the set.
  function SET_OPSGROUP:FindFlightGroup(GroupName)
    local GroupFound = self:FindGroup(GroupName)
    return GroupFound
  end
  
  --- Finds a ARMYGROUP based on the group name.
  -- @param #SET_OPSGROUP self
  -- @param #string GroupName Name of the group.
  -- @return Ops.ArmyGroup#ARMYGROUP The found ARMYGROUP or `#nil` if the group is not in the set.
  function SET_OPSGROUP:FindArmyGroup(GroupName)
    local GroupFound = self:FindGroup(GroupName)
    return GroupFound
  end  


  --- Finds a NAVYGROUP based on the group name.
  -- @param #SET_OPSGROUP self
  -- @param #string GroupName Name of the group.
  -- @return Ops.NavyGroup#NAVYGROUP The found NAVYGROUP or `#nil` if the group is not in the set.
  function SET_OPSGROUP:FindNavyGroup(GroupName)
    local GroupFound = self:FindGroup(GroupName)
    return GroupFound
  end  
    
  --- Builds a set of groups of coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_OPSGROUP self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral" or combinations as a table, for example `{"red", "neutral"}`.
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_OPSGROUP self

  --- Builds a set of groups out of categories.
  -- 
  -- Possible current categories are:
  -- 
  -- * "plane" for fixed wing groups
  -- * "helicopter" for rotary wing groups
  -- * "ground" for ground groups
  -- * "ship" for naval groups
  -- 
  -- @param #SET_OPSGROUP self
  -- @param #string Categories Can take the following values: "plane", "helicopter", "ground", "ship" or combinations as a table, for example `{"plane", "helicopter"}`.
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategories(Categories, Clear)
  
    if Clear or not self.Filter.Categories then
      self.Filter.Categories={}
    end
    
    if type(Categories)~="table" then
      Categories={Categories}
    end
    
    for CategoryID, Category in pairs(Categories) do
      self.Filter.Categories[Category] = Category
    end
    
    return self
  end

  --- Builds a set of groups out of ground category.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategoryGround()
    self:FilterCategories("ground")
    return self
  end

  --- Builds a set of groups out of airplane category.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategoryAirplane()
    self:FilterCategories("plane")
    return self
  end
  
  --- Builds a set of groups out of aicraft category (planes and helicopters).
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategoryAircraft()
    self:FilterCategories({"plane", "helicopter"})
    return self
  end  

  --- Builds a set of groups out of helicopter category.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategoryHelicopter()
    self:FilterCategories("helicopter")
    return self
  end

  --- Builds a set of groups out of ship category.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCategoryShip()
    self:FilterCategories("ship")
    return self
  end

  --- Builds a set of groups of defined countries.
  -- @param #SET_OPSGROUP self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterCountries(Countries, Clear)
  
    -- Create empty table if necessary.
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    
    -- Ensure input is a table.
    if type(Countries)~="table" then
      Countries={Countries}
    end
    
    -- Set filter.
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    
    return self
  end


  --- Builds a set of groups that contain the given string in their group name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all groups that **contain** the string. 
  -- @param #SET_OPSGROUP self
  -- @param #string Prefixes The string pattern(s) that needs to be contained in the group name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear If `true`, clear any previously defined filters.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterPrefixes(Prefixes, Clear)
  
    -- Create emtpy table if necessary.
    if Clear or not self.Filter.GroupPrefixes then
      self.Filter.GroupPrefixes={}
    end
    
    -- Ensure we have a table.
    if type(Prefixes)~="table" then
      Prefixes={Prefixes}
    end
    
    -- Set group prefixes.
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.GroupPrefixes[Prefix]=Prefix
    end
    
    return self
  end

  --- Includes only active groups when the activity filter is enabled.
  -- @param #SET_OPSGROUP self
  -- @param #boolean Active (Optional) Enable the activity filter. Defaults to `true`. Passing `false` disables this criterion.
  -- @return #SET_OPSGROUP self
  -- @usage
  -- local GroupSet = SET_OPSGROUP:New():FilterCoalitions("blue"):FilterActive():FilterOnce()
  -- -- Reapply the coalition filter with inactive groups included.
  -- GroupSet:FilterActive(false):FilterOnce()
  --
  function SET_OPSGROUP:FilterActive(Active)
    Active = Active or not (Active == false)
    self.Filter.Active = Active
    return self
  end


  --- Adds matching OPS groups and starts tracking births and unit losses.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterStart()

    if _DATABASE then
      self:_FilterStart()
      self:HandleEvent(EVENTS.Birth, self._EventOnBirth)
      self:HandleEvent(EVENTS.Dead, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.Crash, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.RemoveUnit, self._EventOnDeadOrCrash)
      self:HandleEvent(EVENTS.UnitLost, self._EventOnDeadOrCrash)
    end

    return self
  end

  --- Stops filtering and cancels pending loss checks, keeping the current set members.
  -- @param #SET_OPSGROUP self
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:FilterStop()

    if _DATABASE then
      self:UnHandleEvent(EVENTS.Birth)
      self:UnHandleEvent(EVENTS.Dead)
      self:UnHandleEvent(EVENTS.Crash)
      self:UnHandleEvent(EVENTS.RemoveUnit)
      self:UnHandleEvent(EVENTS.UnitLost)
    end

    self:_CancelGroupChecks()

    return self
  end
  
  --- Activate late activated groups in the set.
  -- @param #SET_OPSGROUP self
  -- @param #number Delay Delay in seconds.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:Activate(Delay)
    local Set = self:GetSet()
    for GroupID, GroupData in pairs(Set) do
      local group=GroupData --Ops.OpsGroup#OPSGROUP
      if group and group:IsAlive()==false then
        group:Activate(Delay)
      end
    end
    return self
  end  

  --- Handles the OnBirth event for the Set.
  -- @param #SET_OPSGROUP self
  -- @param Core.Event#EVENTDATA Event Event data.
function SET_OPSGROUP:_EventOnBirth(Event)
    --self:F3({ Event })

    if Event.IniDCSUnit and Event.IniDCSGroup then
        local DCSgroup = Event.IniDCSGroup --DCS#Group

        -- group:CountAliveUnits() alternative as this fails for Respawn/Teleport
        local CountAliveActive = 0
        for index, data in pairs(DCSgroup:getUnits()) do
            if data:isExist() and data:isActive() then
                CountAliveActive = CountAliveActive + 1
            end
        end

        if DCSgroup:getInitialSize() == DCSgroup:getSize() then

            local groupname, group = self:AddInDatabase(Event)

            -- group:CountAliveUnits() alternative
            if group and CountAliveActive == DCSgroup:getInitialSize() then
                if group and self:IsIncludeObject(group) then
                    self:Add(groupname, group)
                end
            end
        end
    end
  end

  --- Checks the underlying GROUP of the OPSGROUP stored in this set.
  -- @param #SET_OPSGROUP self
  -- @param Core.Event#EVENTDATA Event UnitLost, Dead, Crash or RemoveUnit event.
  function SET_OPSGROUP:_EventOnDeadOrCrash(Event)
    local name = Event.IniGroupName or Event.IniDCSGroupName
    local opsGroup = self:FindGroup(name)
    self:_CheckGroupLoss(Event, name, opsGroup and opsGroup:GetGroup())
  end

  --- Handles the Database to check on an event (birth) that the Object was added in the Database.
  -- This is required, because sometimes the _DATABASE birth event gets called later than the SET_BASE birth event!
  -- @param #SET_OPSGROUP self
  -- @param Core.Event#EVENTDATA Event Event data.
  -- @return #string The name of the GROUP.
  -- @return Wrapper.Group#GROUP The GROUP object.
  function SET_OPSGROUP:AddInDatabase(Event)
  
    if Event.IniObjectCategory==Object.Category.UNIT then
    
      if not self.Database[Event.IniDCSGroupName] then
        self.Database[Event.IniDCSGroupName] = GROUP:Register(Event.IniDCSGroupName)
      end
      
    end

    return Event.IniDCSGroupName, self.Database[Event.IniDCSGroupName]
  end

  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_BASE event or vise versa!
  -- @param #SET_OPSGROUP self
  -- @param Core.Event#EVENTDATA Event Event data table.
  -- @return #string The name of the GROUP.
  -- @return Wrapper.Group#GROUP The GROUP object.
  function SET_OPSGROUP:FindInDatabase(Event)
    return Event.IniDCSGroupName, self.Database[Event.IniDCSGroupName]
  end

  --- Iterate the set and call an iterator function for each OPSGROUP object.
  -- @param #SET_OPSGROUP self
  -- @param #function IteratorFunction The function that will be called for all OPSGROUPs in the set. **NOTE** that the function must have the OPSGROUP as first parameter!
  -- @param ... (Optional) arguments passed to the `IteratorFunction`.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:ForEachGroup(IteratorFunction, ...)

    self:ForEach(IteratorFunction, arg, self:GetSet())

    return self
  end

  --- Check include object.
  -- @param #SET_OPSGROUP self
  -- @param Wrapper.Group#GROUP MGroup The group that is checked for inclusion.
  -- @return #SET_OPSGROUP self
  function SET_OPSGROUP:IsIncludeObject(MGroup)
  
    -- Assume it is and check later if not.
    local MGroupInclude=true

    -- Filter active.
    if self.Filter.Active~=nil then
    
      local MGroupActive = false
      
      if self.Filter.Active==false or (self.Filter.Active==true and MGroup:IsActive()==true) then
        MGroupActive = true
      end
      
      MGroupInclude = MGroupInclude and MGroupActive
    end

    -- Filter coalitions.
    if self.Filter.Coalitions and MGroupInclude then
    
      local MGroupCoalition = false
      
      for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
        if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName]==MGroup:GetCoalition() then
          MGroupCoalition = true      
        end
      end
      
      MGroupInclude = MGroupInclude and MGroupCoalition
    end

    -- Filter categories.
    if self.Filter.Categories and MGroupInclude then
    
      local MGroupCategory = false
      
      for CategoryID, CategoryName in pairs(self.Filter.Categories) do
        if self.FilterMeta.Categories[CategoryName] and self.FilterMeta.Categories[CategoryName]==MGroup:GetCategory() then
          MGroupCategory = true
        end
      end
      
      MGroupInclude = MGroupInclude and MGroupCategory
    end

    -- Filter countries.
    if self.Filter.Countries and MGroupInclude then
      local MGroupCountry = false
      for CountryID, CountryName in pairs(self.Filter.Countries) do
        if country.id[CountryName] == MGroup:GetCountry() then
          MGroupCountry = true
        end
      end
      MGroupInclude = MGroupInclude and MGroupCountry
    end

    -- Filter "prefixes".
    if self.Filter.GroupPrefixes and MGroupInclude then
    
      local MGroupPrefix = false
      
      for GroupPrefixId, GroupPrefix in pairs(self.Filter.GroupPrefixes) do
        if self:_SearchPattern(MGroup:GetName(), GroupPrefix, self.filterNoRegex, self.filterReplaceDash) then
          MGroupPrefix = true
        end
      end
      
      MGroupInclude = MGroupInclude and MGroupPrefix
    end
    
    if self.Filter.Functions and MGroupInclude then
      local MClientFunc = self:_EvalFilterFunctions(MGroup)
      MGroupInclude = MGroupInclude and MClientFunc
    end
    
    return MGroupInclude
  end
  
end
            
do -- SET_SCENERY

  ---
  -- @type SET_SCENERY
  -- @extends Core.Set#SET_BASE

  --- Mission designers can use the SET_SCENERY class to build sets of scenery belonging to certain:
  --
  --  * Zone Sets
  --
  -- ## SET_SCENERY constructor
  --
  -- Create a new SET_SCENERY object with the @{#SET_SCENERY.New} method:
  --
  --    * @{#SET_SCENERY.New}() creates a new SET_SCENERY object.
  --
  -- ## Add or Remove SCENERY(s) from SET_SCENERY
  --
  -- SCENERYs can be added and removed using the @{Core.Set#SET_SCENERY.AddSceneryByName} and @{Core.Set#SET_SCENERY.RemoveSceneryByName} respectively.
  -- These methods take a single SCENERY name or an array of SCENERY names to be added or removed from SET_SCENERY.
  --
  -- ## SET_SCENERY filter criteria
  --
  -- N/A at the moment
  --    
  -- ## SET_SCENERY iterators
  --
  -- Once the filters have been defined and the SET_SCENERY has been built, you can iterate the SET_SCENERY with the available iterator methods.
  -- The iterator methods will walk the SET_SCENERY set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET_SCENERY:
  --
  --   * @{#SET_SCENERY.ForEachScenery}() calls a function for each alive object it finds within the SET_SCENERY.
  --
  -- ## SET_SCENERY atomic methods
  --
  -- N/A at the moment
  --
  -- ===
  -- @field #SET_SCENERY SET_SCENERY
  SET_SCENERY = {
    ClassName = "SET_SCENERY",
    Scenerys = {},
    Filter = {
      SceneryPrefixes = nil,
      SceneryRoles = nil,
      Zones = nil,
    },
  }

  --- Creates a new SET_SCENERY object. Scenery is **not** auto-registered in the Moose database, there are too many objects on each map. Hence we need to find them first. For this we are using a SET_ZONE. 
  -- @param #SET_SCENERY self
  -- @param #SET_ZONE ZoneSet SET_ZONE of ZONE objects as created by right-clicks on the map in the mission editor, choosing "assign as...". Rename the zones for grouping purposes, e.g. all sections of a bridge as "Bridge-1" to "Bridge-3".
  -- @return #SET_SCENERY
  -- @usage
  -- -- Define a new SET_SCENERY Object. This Object will contain a reference to all added Scenery Objects.
  --    ZoneSet = SET_ZONE:New():FilterPrefixes("Bridge"):FilterOnce()
  --    mysceneryset = SET_SCENERY:New(ZoneSet)
  function SET_SCENERY:New(ZoneSet)
  
    local zoneset = {}  
      -- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(zoneset)) -- Core.Set#SET_SCENERY
    
    local zonenames = {}
    
    if ZoneSet then
      for _,_zone in pairs(ZoneSet.Set) do
        --self:T(("Zone type handed: "..tostring(_zone.ClassName))
        table.insert(zonenames,_zone:GetName())
      end   
      self:AddSceneryByName(zonenames)
    end
    
    return self
  end
 
  --- Creates a new SET_SCENERY object. Scenery is **not** auto-registered in the Moose database, there are too many objects on each map. Hence we need to find them first. For this we scan the zone. 
  -- @param #SET_SCENERY self
  -- @param Core.Zone#ZONE Zone The zone to be scanned. Can be a ZONE_RADIUS (round) or a ZONE_POLYGON (e.g. Quad-Point)
  -- @param #boolean HasKey If true, the zone has a property name "SKey" which "Value" part will be searched in the Scenery type name.
  -- @return #SET_SCENERY
  function SET_SCENERY:NewFromZone(Zone,HasKey)
    local zone = Zone -- Core.Zone#ZONE_RADIUS
    if type(Zone) == "string" then
      zone = ZONE:FindByName(Zone)
    end
    zone:Scan({Object.Category.SCENERY})
    return zone:GetScannedSetScenery(HasKey)
  end
  
  --- Add SCENERY(s) to SET_SCENERY.
  -- @param #SET_SCENERY self
  -- @param Wrapper.Scenery#SCENERY AddScenery A single SCENERY object.
  -- @return #SET_SCENERY self
  function SET_SCENERY:AddScenery(AddScenery)
    --self:F2(AddScenery:GetName())

    self:Add(AddScenery:GetName(), AddScenery)

    return self
  end


  --- Add SCENERY(s) to SET_SCENERY.
  -- @param #SET_SCENERY self
  -- @param #string AddSceneryNames A single name or an array of SCENERY zone names.
  -- @return #SET_SCENERY self
  function SET_SCENERY:AddSceneryByName(AddSceneryNames)

    local AddSceneryNamesArray = (type(AddSceneryNames) == "table") and AddSceneryNames or { AddSceneryNames }

    --UTILS.PrintTableToLog(AddSceneryNamesArray)
    for AddSceneryID, AddSceneryName in pairs(AddSceneryNamesArray) do
      self:Add(AddSceneryName, SCENERY:FindByZoneName(AddSceneryName))
    end

    return self
  end

  --- Remove SCENERY(s) from SET_SCENERY.
  -- @param Core.Set#SET_SCENERY self
  -- @param Wrapper.Scenery#SCENERY RemoveSceneryNames A single name or an array of SCENERY zone names.
  -- @return self
  function SET_SCENERY:RemoveSceneryByName(RemoveSceneryNames)

    local RemoveSceneryNamesArray = (type(RemoveSceneryNames) == "table") and RemoveSceneryNames or { RemoveSceneryNames }

    for RemoveSceneryID, RemoveSceneryName in pairs(RemoveSceneryNamesArray) do
      self:Remove(RemoveSceneryName)
    end

    return self
  end

  --- Finds a Scenery in the SET, based on the Scenery Name.
  -- @param #SET_SCENERY self
  -- @param #string SceneryName
  -- @return Wrapper.Scenery#SCENERY The found Scenery.
  function SET_SCENERY:FindScenery(SceneryName)
    local SceneryFound = self.Set[SceneryName]
    return SceneryFound
  end

   --- Builds a set of scenery objects in zones.
  -- @param #SET_SCENERY self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_SCENERY self
  function SET_SCENERY:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      --self:T((zonename)
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end

  --- Builds a set of SCENERYs that contain the given string in their name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all scenery that **contain** the string. 
  -- @param #SET_SCENERY self
  -- @param #string Prefixes The string pattern(s) that need to be contained in the scenery name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_SCENERY self
  function SET_SCENERY:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.SceneryPrefixes then
      self.Filter.SceneryPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      --self:T((Prefix)
      self.Filter.SceneryPrefixes[Prefix] = Prefix
    end
    return self
  end
  
  --- Builds a set of SCENERYs that **contain** an exact match of the "ROLE" property.
  -- @param #SET_SCENERY self
  -- @param #string Role The string pattern(s) that needs to exactly match the scenery "ROLE" property from the ME quad-zone properties. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_SCENERY self
  function SET_SCENERY:FilterRoles(Role, Clear)
    if Clear or not self.Filter.SceneryRoles then
      self.Filter.SceneryRoles = {}
    end
    if type(Role) ~= "table" then
      Role = { Role }
    end
    for PrefixID, Prefix in pairs(Role) do
      --self:T(Prefix)
      self.Filter.SceneryRoles[Prefix] = Prefix
    end
    return self
  end
  
  --- Iterate the SET_SCENERY and count how many SCENERYSs are alive.
  -- @param #SET_SCENERY self
  -- @return #number The number of SCENERYSs alive.
  function SET_SCENERY:CountAlive()

    local Set = self:GetSet()

    local CountU = 0
    for UnitID, UnitData in pairs(Set) do
      if UnitData and UnitData:IsAlive() then
        CountU = CountU + 1
      end

    end

    return CountU
  end
  
  --- Get a table of alive objects.
  -- @param #SET_SCENERY self
  -- @return #table Table of alive objects
  -- @return Core.Set#SET_SCENERY SET of alive objects
  function SET_SCENERY:GetAliveSet()
    --self:F2()

    local AliveSet = SET_SCENERY:New()

    -- Clean the Set before returning with only the alive Groups.
    for GroupName, GroupObject in pairs(self.Set) do
      local GroupObject = GroupObject -- Wrapper.Group#GROUP
      if GroupObject then
        if GroupObject:IsAlive() then
          AliveSet:Add(GroupName, GroupObject)
        end
      end
    end

    return AliveSet.Set or {}, AliveSet
  end
  
  --- Iterate the SET_SCENERY and call an iterator function for each **alive** SCENERY, providing the SCENERY and optional parameters.
  -- @param #SET_SCENERY self
  -- @param #function IteratorFunction The function that will be called when there is an alive SCENERY in the SET_SCENERY. The function needs to accept a SCENERY parameter.
  -- @return #SET_SCENERY self
  function SET_SCENERY:ForEachScenery(IteratorFunction, ...)
    --self:F2(arg)
    self:ForEach(IteratorFunction, arg, self:GetSet())
    return self
  end

  --- Get the center coordinate of the SET_SCENERY.
  -- @param #SET_SCENERY self
  -- @return Core.Point#COORDINATE A new coordinate at the center of the bounding box of all objects in the set, or `nil` if the set is empty.
  function SET_SCENERY:GetCoordinate()

    -- Use the positions of all objects. Some scenery objects always have 0 life points and a destroyed object keeps its position.
    local Vec3 = self:_GetBoundingBoxCenterVec3(false)

    if Vec3 then
      return COORDINATE:NewFromVec3(Vec3)
    end

    return nil
  end

  --- [Internal] Determine if an object is to be included in the SET
  -- @param #SET_SCENERY self
  -- @param Wrapper.Scenery#SCENERY MScenery
  -- @return #SET_SCENERY self
  function SET_SCENERY:IsIncludeObject(MScenery)
    --self:T((MScenery.SceneryName)

    local MSceneryInclude = true
    
    if MScenery then
      local MSceneryName = MScenery:GetName()
      
      -- Filter Prefixes
      if self.Filter.SceneryPrefixes then
        local MSceneryPrefix = false
        for ZonePrefixId, ZonePrefix in pairs(self.Filter.SceneryPrefixes) do
          if self:_SearchPattern(MSceneryName, ZonePrefix, self.filterNoRegex, self.filterReplaceDash) then
            MSceneryPrefix = true
          end
        end
        MSceneryInclude = MSceneryInclude and MSceneryPrefix
      end
      
      if self.Filter.Zones then
        local MSceneryZone = false
        for ZoneName, Zone in pairs(self.Filter.Zones) do
          --self:T(("Zone:", ZoneName)
          local coord = MScenery:GetCoordinate()
          if coord and Zone:IsCoordinateInZone(coord) then
            MSceneryZone = true
          end
          --self:T(({ "Evaluated Zone", MSceneryZone })
        end
        MSceneryInclude = MSceneryInclude and MSceneryZone
      end

      -- Filter Roles
      if self.Filter.SceneryRoles then
        local MSceneryRole = false
        local Role = MScenery:GetProperty("ROLE") or "none"
        for ZoneRoleId, ZoneRole in pairs(self.Filter.SceneryRoles) do
          --self:T(({ "Role:", ZoneRole, Role })
          if ZoneRole == Role then
            MSceneryRole = true
          end
        end
        --self:T(({ "Evaluated Role ", MSceneryRole })
        MSceneryInclude = MSceneryInclude and MSceneryRole
      end
    end
    
    if self.Filter.Functions and MSceneryInclude then
      local MClientFunc = self:_EvalFilterFunctions(MScenery)
      MSceneryInclude = MSceneryInclude and MClientFunc
    end
    
    --self:T(2(MSceneryInclude)
    return MSceneryInclude
  end
  
  --- Applies the current criteria to the scenery already collected in this set.
  -- Removes entries that do not match. Use `New(ZoneSet)` or `NewFromZone(Zone)` to find scenery.
  -- @param #SET_SCENERY self
  -- @return #SET_SCENERY self
  function SET_SCENERY:FilterOnce()

    -- Collect the objects to remove first. Removing them while iterating over the same set with pairs() is undefined.
    -- Objects passing the filters are already in the set, so they are not added again.
    local RemoveNames = {}
    for ObjectName, Object in pairs(self:GetSet()) do
      --self:T((ObjectName)
      if not self:IsIncludeObject(Object) then
        table.insert(RemoveNames, ObjectName)
      end
    end

    for _, ObjectName in ipairs(RemoveNames) do
      self:Remove(ObjectName, true)
    end

    return self --FilteredSet
  end
  
  
  --- Count overall initial (Life0) lifepoints of the SET objects.
  -- @param #SET_SCENERY self
  -- @return #number LIfe0Points
  function SET_SCENERY:GetLife0()
    local life0 = 0
    self:ForEachScenery(
      function(obj)
        local Obj = obj -- Wrapper.Scenery#SCENERY
        life0 = life0 + Obj:GetLife0()
      end
   )
    return life0
  end
  
  --- Count overall current lifepoints of the SET objects.
  -- @param #SET_SCENERY self
  -- @return #number LifePoints
  function SET_SCENERY:GetLife()
    local life = 0
    self:ForEachScenery(
      function(obj)
        local Obj = obj -- Wrapper.Scenery#SCENERY
        life = life + Obj:GetLife()
      end
   )
    return life
  end
  
  --- Calculate current relative lifepoints of the SET objects, i.e. Life divided by Life0 as percentage value, eg 75 meaning 75% alive. 
  -- **CAVEAT**: Some objects change their life value or "hitpoints" **after** the first hit. Hence we will adjust the Life0 value to 120% 
  -- of the last life value if life exceeds life0 ata any point.
  -- Thus we will get a smooth percentage decrease, if you use this e.g. as success criteria for a bombing task.
  -- @param #SET_SCENERY self
  -- @return #number LifePoints, 0 if the set is empty or has no initial life points.
  function SET_SCENERY:GetRelativeLife()
    local life = self:GetLife()
    local life0 = self:GetLife0()
    --self:T(2(string.format("Set Lifepoints: %d life0 | %d life",life0,life))
    if life0 <= 0 then
      return 0
    end
    local rlife = math.floor((life / life0) * 100)
    return rlife
  end
  
end

-- TODO SET_DYNAMICCARGO

do -- SET_DYNAMICCARGO
  
  ---
  -- @type SET_DYNAMICCARGO
  -- @field #table Filter Table of filters.
  -- @field #table Set Table of objects.
  -- @field #table Index Table of indices.
  -- @field #table List Unused table.
  -- @field Core.Scheduler#SCHEDULER CallScheduler.
  -- @field #SET_DYNAMICCARGO.Filters Filter Filters.
  -- @field #number ZoneTimerInterval.
  -- @field Core.Timer#TIMER ZoneTimer Timer for active filtering of zones.
  -- @extends Core.Set#SET_BASE
  
  ---
  -- @type SET_DYNAMICCARGO.Filters
  -- @field #string Coalitions
  -- @field #string Types
  -- @field #string Countries
  -- @field #string StaticPrefixes
  -- @field #string Zones
  
  --- The @{Core.Set#SET_DYNAMICCARGO} class defines the functions that define a collection of objects form @{Wrapper.DynamicCargo#DYNAMICCARGO}.
  -- A SET provides iterators to iterate the SET.
  --- Mission designers can use the SET_DYNAMICCARGO class to build sets of cargos belonging to certain:
  --
  --  * Coalitions
  --  * Categories
  --  * Countries
  --  * Static types
  --  * Starting with certain prefix strings.
  --  * Etc.
  --
  -- ## SET_DYNAMICCARGO constructor
  --
  -- Create a new SET_DYNAMICCARGO object with the @{#SET_DYNAMICCARGO.New} method:
  --
  --    * @{#SET_DYNAMICCARGO.New}() creates a new SET_DYNAMICCARGO object.
  --
  -- ## SET_DYNAMICCARGO filter criteria
  --
  -- You can set filter criteria to define the set of objects within the SET_DYNAMICCARGO.
  -- Filter criteria are defined by:
  --
  --    * @{#SET_DYNAMICCARGO.FilterCoalitions}() builds the SET_DYNAMICCARGO with the objects belonging to the coalition(s).
  --    * @{#SET_DYNAMICCARGO.FilterTypes}() filters cargo by type name.
  --    * @{#SET_DYNAMICCARGO.FilterCountries}() builds the SET_DYNAMICCARGO with the objects belonging to the country(ies).
  --    * @{#SET_DYNAMICCARGO.FilterNamePattern}() and @{#SET_DYNAMICCARGO.FilterPrefixes}() match cargo names.
  --    * @{#SET_DYNAMICCARGO.FilterZones}() builds the SET_DYNAMICCARGO with the cargo within a @{Core.Zone#ZONE}.
  --    * @{#SET_DYNAMICCARGO.FilterFunction}() builds the SET_DYNAMICCARGO with a custom condition.
  --    * @{#SET_DYNAMICCARGO.FilterCurrentOwner}() builds the SET_DYNAMICCARGO with a specific owner name.
  --    * @{#SET_DYNAMICCARGO.FilterIsLoaded}() builds the SET_DYNAMICCARGO with the cargo in state LOADED.
  --    * @{#SET_DYNAMICCARGO.FilterIsNew}() builds the SET_DYNAMICCARGO with the cargo in state NEW.
  --    * @{#SET_DYNAMICCARGO.FilterIsUnloaded}() builds the SET_DYNAMICCARGO with the cargo in state UNLOADED.
  --    
  -- Once the filter criteria have been set for the SET\_DYNAMICCARGO, you can start and stop filtering using:
  --
  --   * @{#SET_DYNAMICCARGO.FilterStart}() starts the continuous filtering of the objects within the SET_DYNAMICCARGO.
  --   * @{#SET_DYNAMICCARGO.FilterStop}() stops the continuous filtering of the objects within the SET_DYNAMICCARGO.
  --   * @{#SET_DYNAMICCARGO.FilterOnce}() filters once for the objects within the SET_DYNAMICCARGO.
  --
  -- ## SET_DYNAMICCARGO iterators
  --
  -- Once the filters have been defined and the SET\_DYNAMICCARGO has been built, you can iterate the SET\_DYNAMICCARGO with the available iterator methods.
  -- The iterator methods will walk the SET\_DYNAMICCARGO set, and call for each element within the set a function that you provide.
  -- The following iterator methods are currently available within the SET\_DYNAMICCARGO:
  --
  --   * @{#SET_DYNAMICCARGO.ForEach}() calls a function for each alive dynamic cargo it finds within the SET\_DYNAMICCARGO.
  --
  -- ## SET_DYNAMICCARGO atomic methods
  --
  -- Various methods exist for a SET_DYNAMICCARGO to perform actions or calculations and retrieve results from the SET\_DYNAMICCARGO:
  --
  --   * @{#SET_DYNAMICCARGO.GetOwnerNames}() gets the distinct player names of current cargo owners.
  --   * @{#SET_DYNAMICCARGO.GetOwnerClientObjects}() gets client objects keyed by the owner's player name.
  --   * @{#SET_DYNAMICCARGO.GetStorageObjects}() gets storage objects keyed by cargo name.
  -- 
  -- ===
  -- @field #SET_DYNAMICCARGO SET_DYNAMICCARGO
  SET_DYNAMICCARGO = {
    ClassName = "SET_DYNAMICCARGO",
    Set = {},
    List = {},
    Index = {},
    Database = nil,
    CallScheduler = nil,
    Filter = {
      Coalitions = nil,
      Types = nil,
      Countries = nil,
      StaticPrefixes = nil,
      Zones = nil,
    },
    FilterMeta = {
      Coalitions = {
        red = coalition.side.RED,
        blue = coalition.side.BLUE,
        neutral = coalition.side.NEUTRAL,
      }
    },
    ZoneTimerInterval = 20,
    ZoneTimer = nil,
  }
  
  --- Creates a new SET_DYNAMICCARGO object, building a set of units belonging to a coalitions, categories, countries, types or with defined prefix names.
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO
  -- @usage
  -- -- Define a new SET_DYNAMICCARGO Object. This DBObject will contain a reference to all alive Statics.
  -- DBObject = SET_DYNAMICCARGO:New()
  function SET_DYNAMICCARGO:New()

    --- Inherits from BASE
    local self = BASE:Inherit(self, SET_BASE:New(_DATABASE.DYNAMICCARGO)) -- Core.Set#SET_DYNAMICCARGO
      
    --- Filter the set once
    -- @function [parent=#SET_DYNAMICCARGO] FilterOnce
    -- @param #SET_DYNAMICCARGO self
    -- @return #SET_DYNAMICCARGO self
    
    ---Set Regex Options for FilterPrefix function.
    -- @function [parent=#SET_DYNAMICCARGO] FilterSetRegex
    -- @param #SET_DYNAMICCARGO self
    -- @param #boolean NoRegex If true, switch off Regex pattern matching for FilterPrefixes.
    -- @param #boolean ReplaceDash If false, switch off dash "-" replacement in strings for FilterPrefixes.
    -- @return #SET_DYNAMICCARGO self
    
    return self
  end
  
  ---
  -- @param #SET_DYNAMICCARGO self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DCargo
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:IsIncludeObject(DCargo)
    --self:F2(DCargo)
    local DCargoInclude = true

    if self.Filter.Coalitions then
      local DCargoCoalition = false
      for CoalitionID, CoalitionName in pairs(self.Filter.Coalitions) do
        --self:T2({ "Coalition:", DCargo:GetCoalition(), self.FilterMeta.Coalitions[CoalitionName], CoalitionName })
        if self.FilterMeta.Coalitions[CoalitionName] and self.FilterMeta.Coalitions[CoalitionName] == DCargo:GetCoalition() then
          DCargoCoalition = true
        end
      end
      DCargoInclude = DCargoInclude and DCargoCoalition
    end

    if self.Filter.Types then
      local DCargoType = false
      for TypeID, TypeName in pairs(self.Filter.Types) do
        --self:T2({ "Type:", DCargo:GetTypeName(), TypeName })
        if TypeName == DCargo:GetTypeName() then
          DCargoType = true
        end
      end
      DCargoInclude = DCargoInclude and DCargoType
    end

    if self.Filter.Countries then
      local DCargoCountry = false
      for CountryID, CountryName in pairs(self.Filter.Countries) do
        --self:T2({ "Country:", DCargo:GetCountry(), CountryName })
        if country.id[CountryName] == DCargo:GetCountry() then
          DCargoCountry = true
        end
      end
      DCargoInclude = DCargoInclude and DCargoCountry
    end

    if self.Filter.StaticPrefixes then
      local DCargoPrefix = false
      for StaticPrefixId, StaticPrefix in pairs(self.Filter.StaticPrefixes) do
        if self:_SearchPattern(DCargo:GetName(), StaticPrefix, self.filterNoRegex, self.filterReplaceDash) then
          DCargoPrefix = true
        end
      end
      DCargoInclude = DCargoInclude and DCargoPrefix
    end
    
    if self.Filter.Zones then
      local DCargoZone = false
      for ZoneName, Zone in pairs(self.Filter.Zones) do
        --self:T2("In zone: "..ZoneName)
        if DCargo and DCargo:IsInZone(Zone) then
          DCargoZone = true
        end
      end
      DCargoInclude = DCargoInclude and DCargoZone
    end
    
    if self.Filter.Functions and DCargoInclude then
      local MClientFunc = self:_EvalFilterFunctions(DCargo)
      DCargoInclude = DCargoInclude and MClientFunc
    end
    
    --self:T2(DCargoInclude)
    return DCargoInclude
  end

  --- Builds a set of dynamic cargo of defined coalitions.
  -- Possible current coalitions are red, blue and neutral.
  -- @param #SET_DYNAMICCARGO self
  -- @param #string Coalitions Can take the following values: "red", "blue", "neutral".
  -- @return #SET_DYNAMICCARGO self
  
  --- Builds a set of dynamic cargo of defined dynamic cargo type names.
  -- @param #SET_DYNAMICCARGO self
  -- @param #string Types Can take those type name strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterTypes(Types, Clear)
    if Clear or not self.Filter.Types then
      self.Filter.Types = {}
    end
    if type(Types) ~= "table" then
      Types = { Types }
    end
    for TypeID, Type in pairs(Types) do
      self.Filter.Types[Type] = Type
    end
    return self
  end
  
  --- [User] Add a custom condition function.
  -- A function that ends without a `return` returns `nil` and rejects the object. Finish it with `return true` to accept all other objects.
  -- @function [parent=#SET_DYNAMICCARGO] FilterFunction
  -- @param #SET_DYNAMICCARGO self
  -- @param #function ConditionFunction Receives the DYNAMICCARGO followed by the optional arguments. Any return value other than `false` or `nil` passes.
  -- @param ... Condition function arguments if any.
  -- @return #SET_DYNAMICCARGO self
  -- @usage
  --          -- Image you want to exclude a specific DYNAMICCARGO from a SET:
  --          local cargoset = SET_DYNAMICCARGO:New():FilterCoalitions("blue"):FilterFunction(
  --          -- The function needs to take a DYNAMICCARGO object as first - and in this case, only - argument.
  --          function(dynamiccargo)
  --              local isinclude = true
  --              if dynamiccargo:GetName() == "Exclude Me" then isinclude = false end
  --              return isinclude
  --          end
  --         ):FilterOnce()
  --          BASE:I(cargoset:Flush())
  
  --- Builds a set of dynamic cargo of defined countries.
  -- Possible current countries are those known within DCS world.
  -- @param #SET_DYNAMICCARGO self
  -- @param #string Countries Can take those country strings known within DCS world.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterCountries(Countries, Clear)
    if Clear or not self.Filter.Countries then
      self.Filter.Countries = {}
    end
    if type(Countries) ~= "table" then
      Countries = { Countries }
    end
    for CountryID, Country in pairs(Countries) do
      self.Filter.Countries[Country] = Country
    end
    return self
  end

  --- Builds a set of DYNAMICCARGOs that contain the given string in their name.
  -- **Attention!** Bad naming convention as this **does not** filter only **prefixes** but all names that **contain** the string. LUA Regex applies.
  -- @param #SET_DYNAMICCARGO self
  -- @param #string Prefixes The string pattern(s) that need to be contained in the dynamic cargo name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterPrefixes(Prefixes, Clear)
    if Clear or not self.Filter.StaticPrefixes then
      self.Filter.StaticPrefixes = {}
    end
    if type(Prefixes) ~= "table" then
      Prefixes = { Prefixes }
    end
    for PrefixID, Prefix in pairs(Prefixes) do
      self.Filter.StaticPrefixes[Prefix] = Prefix
    end
    return self
  end
  
  --- Builds a set of DYNAMICCARGOs that contain the given string in their name.
  -- **Attention!** LUA Regex applies!
  -- @param #SET_DYNAMICCARGO self
  -- @param #string Patterns The string pattern(s) that need to be contained in the dynamic cargo name. Can also be passed as a `#table` of strings.
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterNamePattern(Patterns, Clear)
    return self:FilterPrefixes(Patterns, Clear)
  end
   
  --- Builds a set of DYNAMICCARGOs that are in state DYNAMICCARGO.State.LOADED (i.e. is on board of a Chinook).
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterIsLoaded()
    self:FilterFunction(
      function(cargo)
        if cargo and cargo.CargoState and cargo.CargoState == DYNAMICCARGO.State.LOADED then
          return true
        else
          return false
        end
      end
   )
    return self
  end
  
  --- Builds a set of DYNAMICCARGOs that are in state DYNAMICCARGO.State.LOADED (i.e. was on board of a Chinook previously and is now unloaded).
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterIsUnloaded()
    self:FilterFunction(
      function(cargo)
        if cargo and cargo.CargoState and cargo.CargoState == DYNAMICCARGO.State.UNLOADED then
          return true
        else
          return false
        end
      end
   )
    return self
  end
  
  --- Builds a set of DYNAMICCARGOs that are in state DYNAMICCARGO.State.NEW (i.e. new and never loaded into a Chinook).
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterIsNew()
    self:FilterFunction(
      function(cargo)
        if cargo and cargo.CargoState and cargo.CargoState == DYNAMICCARGO.State.NEW then
          return true
        else
          return false
        end
      end
   )
    return self
  end
  
  --- Builds a set of DYNAMICCARGOs that are owned at the moment by this player name.
  -- @param #SET_DYNAMICCARGO self
  -- @param #string PlayerName
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterCurrentOwner(PlayerName)
    self:FilterFunction(
      function(cargo)
        if cargo and cargo.Owner and self:_SearchPattern(cargo.Owner, PlayerName, self.filterNoRegex, self.filterReplaceDash) then
          return true
        else
          return false
        end
      end
   )
    return self
  end
  
  --- Builds a set of dynamic cargo in zones.
  -- @param #SET_DYNAMICCARGO self
  -- @param #table Zones Table of Core.Zone#ZONE Zone objects, or a Core.Set#SET_ZONE
  -- @param #boolean Clear (Optional) If `true`, clear any previously defined values of this filter.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterZones(Zones, Clear)
    if Clear or not self.Filter.Zones then
      self.Filter.Zones = {}
    end
    local zones = {}
    if Zones.ClassName and Zones.ClassName == "SET_ZONE" then
      zones = Zones.Set
    elseif type(Zones) ~= "table" or (type(Zones) == "table" and Zones.ClassName) then
      self:E("***** FilterZones needs either a table of ZONE Objects or a SET_ZONE as parameter!")
      return self     
    else
      zones = Zones
    end
    for _,Zone in pairs(zones) do
      local zonename = Zone:GetName()
      self.Filter.Zones[zonename] = Zone
    end
    return self
  end
  
  --- Starts the filtering.
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterStart()
    if _DATABASE then
      self:HandleEvent(EVENTS.NewDynamicCargo, self._EventHandlerDCAdd)
      self:HandleEvent(EVENTS.DynamicCargoRemoved, self._EventHandlerDCRemove)
      if self.Filter.Zones then
        -- Reuse the zone timer. TIMER:Start() replaces the native timer of a running zone timer.
        self.ZoneTimer = self.ZoneTimer or TIMER:New(self._ContinousZoneFilter, self)
        local timing = self.ZoneTimerInterval or 30
        self.ZoneTimer:Start(timing,timing)
      end
      self:_FilterStart()
    end

    return self
  end
  
    --- Stops the filtering.
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterStop()
    if _DATABASE then
      self:UnHandleEvent(EVENTS.NewDynamicCargo)
      self:UnHandleEvent(EVENTS.DynamicCargoRemoved)
      if self.ZoneTimer and self.ZoneTimer:IsRunning() then
        self.ZoneTimer:Stop()
      end
    end

    return self
  end
  
  --- [Internal] Private function for use of continous zone filter
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:_ContinousZoneFilter()   
    local Database = _DATABASE.DYNAMICCARGO  
    for ObjectName, Object in pairs(Database) do
      -- Look up the set by name. IsInSet() searches the whole set for every object.
      local IsInclude = self:IsIncludeObject(Object)
      local IsInSet = self.Set[ObjectName] ~= nil
      if IsInclude and not IsInSet then
        self:Add(ObjectName, Object)
      elseif (not IsInclude) and IsInSet then
        self:Remove(ObjectName)
      end
    end
    
    return self  
  end
  
  --- Handles the events for the Set.
  -- @param #SET_DYNAMICCARGO self
  -- @param Core.Event#EVENTDATA Event
  function SET_DYNAMICCARGO:_EventHandlerDCAdd(Event)
    if Event.IniDynamicCargo and Event.IniDynamicCargoName then
      if not _DATABASE.DYNAMICCARGO[Event.IniDynamicCargoName] then
        _DATABASE:AddDynamicCargo(Event.IniDynamicCargoName)
      end
      local ObjectName, Object = self:FindInDatabase(Event)
      if Object and self:IsIncludeObject(Object) then
        self:Add(ObjectName, Object)
      end
    end
    
    return self
  end
  
  --- Handles the remove event for dynamic cargo set.
  -- @param #SET_DYNAMICCARGO self
  -- @param Core.Event#EVENTDATA Event
  function SET_DYNAMICCARGO:_EventHandlerDCRemove(Event)
    -- The removed cargo may no longer have a DCS object. The event always carries the cargo name.
    if Event.IniDynamicCargoName then
      self:Remove(Event.IniDynamicCargoName)
    end
    
    return self
  end
  
  --- Handles the Database to check on any event that Object exists in the Database.
  -- This is required, because sometimes the _DATABASE event gets called later than the SET_DYNAMICCARGO event or vise versa!
  -- @param #SET_DYNAMICCARGO self
  -- @param Core.Event#EVENTDATA Event
  -- @return #string The name of the DYNAMICCARGO
  -- @return Wrapper.DynamicCargo#DYNAMICCARGO The DYNAMICCARGO object or `nil` if it is not in the database.
  function SET_DYNAMICCARGO:FindInDatabase(Event)
    return Event.IniDynamicCargoName, self.Database[Event.IniDynamicCargoName]
  end
  
  --- Set filter timer interval for FilterZones if using active filtering with FilterStart().
  -- @param #SET_DYNAMICCARGO self
  -- @param #number Seconds (Optional) Seconds between check intervals, defaults to 30. **Caution** - do not be too agressive with timing! Objects are usually not moving fast enough
  -- to warrant a check of below 10 seconds.
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterZoneTimer(Seconds) 
    self.ZoneTimerInterval = Seconds or 30
    return self
  end
  
  --- This filter is N/A for SET_DYNAMICCARGO
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterDeads()
    return self
  end

  --- This filter is N/A for SET_DYNAMICCARGO
  -- @param #SET_DYNAMICCARGO self
  -- @return #SET_DYNAMICCARGO self
  function SET_DYNAMICCARGO:FilterCrashes()
    return self
  end
  
  --- Gets the distinct player names of the current cargo owners.
  -- @param #SET_DYNAMICCARGO self
  -- @return #map<#string,#string> A map from each player name to itself.
  function SET_DYNAMICCARGO:GetOwnerNames()
    local owners = {}
    self:ForEach(
      function(cargo)
        if cargo and cargo.Owner then
          owners[cargo.Owner] = cargo.Owner
        end
      end
  )  
    return owners
  end
  
  --- Gets the storage objects associated with the cargo.
  -- @param #SET_DYNAMICCARGO self
  -- @return #map<#string,Wrapper.Storage#STORAGE> A map from cargo name to storage object.
  function SET_DYNAMICCARGO:GetStorageObjects()
    local owners = {}
    self:ForEach(
      function(cargo)
        if cargo and cargo.warehouse then
          owners[cargo.StaticName] = cargo.warehouse
        end
      end
  )  
    return owners
  end
  
  --- Gets the clients found for the current cargo owners.
  -- @param #SET_DYNAMICCARGO self
  -- @return #map<#string,Wrapper.Client#CLIENT> A map from player name to client. Only owners with a matching client are included.
  function SET_DYNAMICCARGO:GetOwnerClientObjects()
    local owners = {}
    self:ForEach(
      function(cargo)
        if cargo and cargo.Owner then
          local client = CLIENT:FindByPlayerName(cargo.Owner)
          if client then
            owners[cargo.Owner] = client
          end
        end
      end
  )  
    return owners
  end

end
