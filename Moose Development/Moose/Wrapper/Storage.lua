--- **Wrapper** - Warehouse storage of DCS airbases.
--
-- ## Main Features:
--
--    * Convenient access to DCS API functions
--
-- ===
--
-- ## Example Missions:
--
-- Demo missions can be found on [github](https://github.com/FlightControl-Master/MOOSE_Demos/tree/master/Wrapper/Storage).
--
-- ===
--
-- ### Author: **funkyfranky**
--
-- ===
-- @module Wrapper.Storage
-- @image Wrapper_Storage.png


--- STORAGE class.
-- @type STORAGE
-- @field #string ClassName Name of the class.
-- @field #number verbose Verbosity level.
-- @field #string lid Class id string for output to DCS log file.
-- @field DCS#Warehouse warehouse The DCS warehouse object.
-- @field DCS#Airbase airbase The DCS airbase object.
-- @field Core.Timer#TIMER SaverTimer The TIMER for autosave.
-- @extends Core.Base#BASE

--- *The capitalist cannot store labour-power in warehouses after he has bought it, as he may do with the raw material.* -- Karl Marx
--
-- ===
--
-- # The STORAGE Concept
--
-- The STORAGE class offers an easy-to-use wrapper interface to all DCS API functions of DCS warehouses.
-- We named the class STORAGE, because the name WAREHOUSE is already taken by another MOOSE class.
--
-- This class allows you to add and remove items to a DCS warehouse, such as aircraft, liquids, weapons and other equipment.
--
-- # Constructor
--
-- A DCS warehouse is associated with an airbase. Therefore, a `STORAGE` instance is automatically created, once an airbase is registered and added to the MOOSE database.
--
-- You can get the `STORAGE` object from the
--
--     -- Create a STORAGE instance of the Batumi warehouse
--     local storage=STORAGE:FindByName("Batumi")
--
-- An other way to get the `STORAGE` object is to retrieve it from the AIRBASE function `AIRBASE:GetStorage()`
--
--     -- Get storage instance of Batumi airbase
--     local Batumi=AIRBASE:FindByName("Batumi")
--     local storage=Batumi:GetStorage()
--
-- # Aircraft, Weapons and Equipment
--
-- ## Adding Items
--
-- To add aircraft, weapons and/or othe equipment, you can use the @{#STORAGE.AddItem}() function
--
--     storage:AddItem("A-10C", 3)
--     storage:AddItem("weapons.missiles.AIM_120C", 10)
--
-- This will add three A-10Cs and ten AIM-120C missiles to the warehouse inventory.
--
-- ## Setting Items
--
-- You can also explicitly set, how many items are in the inventory with the @{#STORAGE.SetItem}() function.
--
-- ## Removing Items
--
-- Items can be removed from the inventory with the @{#STORAGE.RemoveItem}() function.
--
-- ## Getting Amount
--
-- The number of items currently in the inventory can be obtained with the @{#STORAGE.GetItemAmount}() function
--
--     local N=storage:GetItemAmount("A-10C")
--     env.info(string.format("We currently have %d A-10Cs available", N))
--
-- # Liquids
--
-- Liquids can be added and removed by slightly different functions as described below. Currently there are four types of liquids
--
-- * Jet fuel `STORAGE.Liquid.JETFUEL`
-- * Aircraft gasoline `STORAGE.Liquid.GASOLINE`
-- * MW 50 `STORAGE.Liquid.MW50`
-- * Diesel `STORAGE.Liquid.DIESEL`
--
-- ## Adding Liquids
--
-- To add a certain type of liquid, you can use the @{#STORAGE.AddItem}(Type, Amount) function
--
--     storage:AddLiquid(STORAGE.Liquid.JETFUEL, 10000)
--     storage:AddLiquid(STORAGE.Liquid.DIESEL, 20000)
--
-- This will add 10,000 kg of jet fuel and 20,000 kg of diesel to the inventory.
--
-- ## Setting Liquids
--
-- You can also explicitly set the amount of liquid with the @{#STORAGE.SetLiquid}(Type, Amount) function.
--
-- ## Removing Liquids
--
-- Liquids can be removed with @{#STORAGE.RemoveLiquid}(Type, Amount) function.
--
-- ## Getting Amount
--
-- The current amount of a certain liquid can be obtained with the @{#STORAGE.GetLiquidAmount}(Type) function
--
--     local N=storage:GetLiquidAmount(STORAGE.Liquid.DIESEL)
--     env.info(string.format("We currently have %d kg of Diesel available", N))
--
--
-- # Inventory
--
-- The current inventory of the warehouse can be obtained with the @{#STORAGE.GetInventory}() function. This returns three tables with the aircraft, liquids and weapons:
--
--     local aircraft, liquids, weapons=storage:GetInventory()
--
--     UTILS.PrintTableToLog(aircraft)
--     UTILS.PrintTableToLog(liquids)
--     UTILS.PrintTableToLog(weapons)
--
-- # Weapon item names
-- 
-- `ENUMS.Storage.weapons` lists weapon and equipment names you can use with `STORAGE`, such as `ENUMS.Storage.weapons.bombs.Mk_82Y`.
-- 
-- # Persistence
-- 
-- Disk persistence requires `io` in the mission scripting environment. An explicit `Path` works with or without `lfs`.
-- When `Path` is omitted, the default is the DCS write directory from `lfs.writedir()`. If `lfs` is unavailable, files are resolved relative to the DCS working directory.
-- Only categories with limited stock are saved and loaded.
-- 
-- ## Save once
-- 
-- Save the current stock with @{#STORAGE.SaveToFile}.
--    
--      local Path = "C:\\Users\\UserName\\Saved Games\\DCS\\Missions"
--      local Filename = "Batumi"
--      storage:SaveToFile(Path,Filename)
--    
-- ### Autosave
-- 
--      storage:StartAutoSave(Path,Filename,300,true) -- Load existing files, then save every 300 seconds.
-- 
-- ### Stop Autosave
-- 
--      storage:StopAutoSave()
--    
-- ### Load saved stock
-- 
--      local Path = "C:\\Users\\UserName\\Saved Games\\DCS\\Missions"
--      local Filename = "Batumi"
--      storage:LoadFromFile(Path,Filename)
--    
--
-- @field #STORAGE
STORAGE = {
  ClassName          = "STORAGE",
  verbose            =     0,
}

--- Liquid types.
-- @type STORAGE.Liquid
-- @field #number JETFUEL Jet fuel (0).
-- @field #number GASOLINE Aviation gasoline (1).
-- @field #number MW50 MW50 (2).
-- @field #number DIESEL Diesel (3).
STORAGE.Liquid = {
  JETFUEL = 0,
  GASOLINE = 1,
  MW50 = 2,
  DIESEL = 3,
}

--- Liquid Names for the static cargo resource table.
-- @type STORAGE.LiquidName
-- @field #number JETFUEL "jet_fuel".
-- @field #number GASOLINE "gasoline".
-- @field #number MW50 "methanol_mixture".
-- @field #number DIESEL "diesel".
STORAGE.LiquidName = {
   GASOLINE = "gasoline",
   DIESEL =    "diesel",
   MW50 =  "methanol_mixture",
   JETFUEL = "jet_fuel",  
}

--- Storage types.
-- @type STORAGE.Type
-- @field #number WEAPONS weapons.
-- @field #number LIQUIDS liquids. Also see #list<#STORAGE.Liquid> for types of liquids.
-- @field #number AIRCRAFT aircraft.
STORAGE.Type = {
  WEAPONS = "weapons",
  LIQUIDS = "liquids",
  AIRCRAFT = "aircrafts",
}

--- STORAGE class version.
-- @field #string version
STORAGE.version="0.1.5"

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TODO list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- TODO: A lot...
-- DONE: Persistence

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a new STORAGE object from the DCS airbase object.
-- @param #STORAGE self
-- @param #string AirbaseName Name of the airbase.
-- @return #STORAGE self
function STORAGE:New(AirbaseName)

  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) -- #STORAGE

  self.airbase=Airbase.getByName(AirbaseName)

  if Airbase.getWarehouse and self.airbase then
    self.warehouse=self.airbase:getWarehouse()
  end

  self.lid = string.format("STORAGE %s | ", AirbaseName)

  return self
end

--- Create a new STORAGE object from an DCS static cargo object.
-- @param #STORAGE self
-- @param #string StaticCargoName Unit name of the static.
-- @return #STORAGE self
function STORAGE:NewFromStaticCargo(StaticCargoName)

  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) -- #STORAGE

  self.airbase=StaticObject.getByName(StaticCargoName)

  -- Fix: Warehouse.getCargoAsWarehouse() was called with nil if the static does not exist. Now checked.
  if Airbase.getWarehouse and self.airbase then
    self.warehouse=Warehouse.getCargoAsWarehouse(self.airbase)
  end

  self.lid = string.format("STORAGE %s | ", StaticCargoName)

  return self
end

--- Create a new STORAGE object from a Wrapper.DynamicCargo#DYNAMICCARGO object.
-- @param #STORAGE self
-- @param #string DynamicCargoName Unit name of the dynamic cargo.
-- @return #STORAGE self
function STORAGE:NewFromDynamicCargo(DynamicCargoName)

  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) -- #STORAGE

  self.airbase=Unit.getByName(DynamicCargoName) or StaticObject.getByName(DynamicCargoName)

  -- Fix: Warehouse.getCargoAsWarehouse() was called with nil if the cargo does not exist. Now checked.
  if Airbase.getWarehouse and self.airbase then
    self.warehouse=Warehouse.getCargoAsWarehouse(self.airbase)
  end

  self.lid = string.format("STORAGE %s | ", DynamicCargoName)

  return self
end


--- Airbases only - Find a STORAGE in the **_DATABASE** using the name associated airbase.
-- @param #STORAGE self
-- @param #string AirbaseName The Airbase Name.
-- @return #STORAGE self
function STORAGE:FindByName( AirbaseName )
  local storage = _DATABASE:FindStorage( AirbaseName )
  return storage
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- User API Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Set verbosity level.
-- @param #STORAGE self
-- @param #number VerbosityLevel (Optional) Level of output (higher=more). Default 0.
-- @return #STORAGE self
function STORAGE:SetVerbosity(VerbosityLevel)
  self.verbose=VerbosityLevel or 0
  if self.verbose > 1 then
    BASE:TraceOn()
    BASE:TraceClass("STORAGE")
  end
  return self
end


--- Adds the passed amount of a given item to the warehouse.
-- @param #STORAGE self
-- @param #string Name Name of the item to add.
-- @param #number Amount Amount of items to add.
-- @return #STORAGE self
function STORAGE:AddItem(Name, Amount)

  self:T(self.lid..string.format("Adding %d items of %s", Amount, UTILS.OneLineSerialize(Name)))

  self.warehouse:addItem(Name, Amount)

  return self
end


--- Sets the specified amount of a given item to the warehouse.
-- @param #STORAGE self
-- @param #string Name Name of the item.
-- @param #number Amount Amount of items.
-- @return #STORAGE self
function STORAGE:SetItem(Name, Amount)

  self:T(self.lid..string.format("Setting item %s to N=%d", UTILS.OneLineSerialize(Name), Amount))

  self.warehouse:setItem(Name, Amount)

  return self
end

--- Gets the amount of a given item currently present the warehouse.
-- @param #STORAGE self
-- @param #string Name Name of the item.
-- @return #number Amount of items.
function STORAGE:GetItemAmount(Name)

  -- Fix: Crashed if no DCS warehouse is available (object not found or DCS version without warehouses). Now returns 0.
  if not self.warehouse then return 0 end

  local N=self.warehouse:getItemCount(Name)

  return N
end



--- Removes the amount of the passed item from the warehouse.
-- @param #STORAGE self
-- @param #string Name Name of the item.
-- @param #number Amount Amount of items.
-- @return #STORAGE self
function STORAGE:RemoveItem(Name, Amount)

  self:T(self.lid..string.format("Removing N=%d of item %s", Amount, Name))

  self.warehouse:removeItem(Name, Amount)

  return self
end




--- Adds the passed amount of a given liquid to the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid.
-- @param #number Amount Amount of liquid to add.
-- @return #STORAGE self
function STORAGE:AddLiquid(Type, Amount)

  self:T(self.lid..string.format("Adding %d liquids of %s", Amount, self:GetLiquidName(Type)))

  self.warehouse:addLiquid(Type, Amount)

  return self
end


--- Sets the specified amount of a given liquid to the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid.
-- @param #number Amount Amount of liquid.
-- @return #STORAGE self
function STORAGE:SetLiquid(Type, Amount)

  self:T(self.lid..string.format("Setting liquid %s to N=%d", self:GetLiquidName(Type), Amount))

  self.warehouse:setLiquidAmount(Type, Amount)

  return self
end

--- Removes the amount of the given liquid type from the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid.
-- @param #number Amount Amount of liquid in kg to be removed.
-- @return #STORAGE self
function STORAGE:RemoveLiquid(Type, Amount)

  self:T(self.lid..string.format("Removing N=%d of liquid %s", Amount, self:GetLiquidName(Type)))

  self.warehouse:removeLiquid(Type, Amount)

  return self
end

--- Gets the amount of a given liquid currently present the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid.
-- @return #number Amount of liquid in kg.
function STORAGE:GetLiquidAmount(Type)

  -- Fix: Crashed if no DCS warehouse is available. Now returns 0.
  if not self.warehouse then return 0 end

  local N=self.warehouse:getLiquidAmount(Type)

  return N
end

--- Returns the name of the liquid from its numeric type.
-- @param #STORAGE self
-- @param #number Type Type of liquid.
-- @return #string Name of the liquid.
function STORAGE:GetLiquidName(Type)

  local name="Unknown"

  if Type==STORAGE.Liquid.JETFUEL then
    name = "Jet fuel"
  elseif Type==STORAGE.Liquid.GASOLINE then
    name = "Aircraft gasoline"
  elseif Type==STORAGE.Liquid.MW50 then
    name = "MW 50"
  elseif Type==STORAGE.Liquid.DIESEL then
    name = "Diesel"
  else
    self:E(self.lid..string.format("ERROR: Unknown liquid type %s", tostring(Type)))
  end

  return name
end

--- Adds the amount of a given type of aircraft, liquid, weapon currently present the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid or name of aircraft, weapon or equipment.
-- @param #number Amount Amount of given type to add. Liquids in kg.
-- @return #STORAGE self
function STORAGE:AddAmount(Type, Amount)

  if type(Type)=="number" then
    self:AddLiquid(Type, Amount)
  else
    self:AddItem(Type, Amount)
  end

  return self
end

--- Removes the amount of a given type of aircraft, liquid, weapon from the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid or name of aircraft, weapon or equipment.
-- @param #number Amount Amount of given type to remove. Liquids in kg.
-- @return #STORAGE self
function STORAGE:RemoveAmount(Type, Amount)

  if type(Type)=="number" then
    self:RemoveLiquid(Type, Amount)
  else
    self:RemoveItem(Type, Amount)
  end

  return self
end

--- Sets the amount of a given type of aircraft, liquid, weapon currently present the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid or name of aircraft, weapon or equipment.
-- @param #number Amount of given type. Liquids in kg.
-- @return #STORAGE self
function STORAGE:SetAmount(Type, Amount)

  if type(Type)=="number" then
    self:SetLiquid(Type, Amount)
  else
    self:SetItem(Type, Amount)
  end

  return self
end


--- Gets the amount of a given type of aircraft, liquid, weapon currently present the warehouse.
-- @param #STORAGE self
-- @param #number Type Type of liquid or name of aircraft, weapon or equipment.
-- @return #number Amount of given type. Liquids in kg.
function STORAGE:GetAmount(Type)

  local N=0
  if type(Type)=="number" then
    N=self:GetLiquidAmount(Type)
  else
    N=self:GetItemAmount(Type)
  end

  return N
end

--- Returns whether a given type of aircraft, liquid, weapon is set to be unlimited.
-- @param #STORAGE self
-- @param #string Type Name of aircraft, weapon or equipment or type of liquid (as `#number`).
-- @return #boolean If `true` the given type is unlimited or `false` otherwise.
function STORAGE:IsUnlimited(Type)

  -- Get current amount of type.
  local N=self:GetAmount(Type)

  local unlimited=false

  if N>0 then

    -- Remove one item.
    self:RemoveAmount(Type, 1)

    -- Get amount.
    local n=self:GetAmount(Type)

    -- If amount did not change, it is unlimited. DCS 2.9.33 returns 1000000 for every item of an unlimited category, so the check for 2^29 does not apply there.
    unlimited=unlimited or n > 2^29 or n==N

    -- Restore the original amount.
    -- Fix: Adding 1 back changed amounts below 1 (e.g. 0.25 kg of a liquid), because removing stops at 0. Now the original amount is set.
    if not unlimited then
      self:SetAmount(Type, N)
    end

    -- Debug info.
    self:T(self.lid..string.format("Type=%s: unlimited=%s (N=%d n=%d)", tostring(Type), tostring(unlimited), N, n))
  end

  return unlimited
end

--- Returns whether a given type of aircraft, liquid, weapon is set to be limited.
-- @param #STORAGE self
-- @param #number Type Type of liquid or name of aircraft, weapon or equipment.
-- @return #boolean If `true` the given type is limited or `false` otherwise.
function STORAGE:IsLimited(Type)

  local limited=not self:IsUnlimited(Type)

  return limited
end

--- Returns whether aircraft are unlimited.
-- @param #STORAGE self
-- @return #boolean If `true` aircraft are unlimited or `false` otherwise.
function STORAGE:IsUnlimitedAircraft()

  -- We test with a specific type but if it is unlimited, than all aircraft are.
  local unlimited=self:IsUnlimited("A-10C")

  return unlimited
end

--- Returns whether liquids are unlimited.
-- @param #STORAGE self
-- @return #boolean If `true` liquids are unlimited or `false` otherwise.
function STORAGE:IsUnlimitedLiquids()

  -- We test with a specific type but if it is unlimited, than all are.
  local unlimited=self:IsUnlimited(STORAGE.Liquid.DIESEL)

  return unlimited
end

--- Returns whether weapons and equipment are unlimited.
-- @param #STORAGE self
-- @return #boolean If `true` weapons and equipment are unlimited or `false` otherwise.
function STORAGE:IsUnlimitedWeapons()

  -- We test with a specific type but if it is unlimited, than all are.
  local unlimited=self:IsUnlimited(ENUMS.Storage.weapons.bombs.Mk_82)

  return unlimited
end

--- Returns whether aircraft are limited.
-- @param #STORAGE self
-- @return #boolean If `true` aircraft are limited or `false` otherwise.
function STORAGE:IsLimitedAircraft()

  -- We test with a specific type but if it is limited, than all are.
  local limited=self:IsLimited("A-10C")

  return limited
end

--- Returns whether liquids are limited.
-- @param #STORAGE self
-- @return #boolean If `true` liquids are limited or `false` otherwise.
function STORAGE:IsLimitedLiquids()

  -- We test with a specific type but if it is limited, than all are.
  local limited=self:IsLimited(STORAGE.Liquid.DIESEL)

  return limited
end

--- Returns whether weapons and equipment are limited.
-- @param #STORAGE self
-- @return #boolean If `true` liquids are limited or `false` otherwise.
function STORAGE:IsLimitedWeapons()

  -- We test with a specific type but if it is limited, than all are.
  local limited=self:IsLimited(ENUMS.Storage.weapons.bombs.Mk_82)

  return limited
end

--- Returns a full itemized list of everything currently in a warehouse.
-- Aircraft and weapons are only listed with an amount above 0. An unlimited category of aircraft or weapons is empty.
-- DCS can list a single name for items that share a stock. For example, `F-16C bl.50` can represent the stock also available as `F-16C bl.52d`.
-- If the warehouse is unavailable or the DCS inventory query fails, all three returned tables are empty.
-- @param #STORAGE self
-- @param #string Item (Optional) Passed to DCS, but DCS 2.9.33 ignores it and always returns the full inventory.
-- @return #table Amount per aircraft type name. Empty `{}` if aircraft are unlimited.
-- @return #table Amount in kg per liquid type (#STORAGE.Liquid). Liquids are listed even with 0. If liquids are unlimited, the amounts of the mission editor are listed.
-- @return #table Amount per weapon and equipment item name. Empty `{}` if weapons are unlimited.
function STORAGE:GetInventory(Item)

  -- Fix: Crashed if no DCS warehouse is available or getInventory() returned nil. Now empty tables are returned.
  local inventory=self.warehouse and self.warehouse:getInventory(Item) or {}

  return inventory.aircraft or {}, inventory.liquids or {}, inventory.weapon or {}
end

--- Save limited warehouse categories to CSV files with the suffixes `_Liquids.csv`, `_Aircraft.csv` and `_Weapons.csv`.
-- An empty limited category still replaces its previous file. Aircraft and weapons are saved as listed by DCS, including items outside @{Utilities.Enums#ENUMS.Storage}.
-- Each file is marked `(complete)` in its header and ends with an entry count. @{#STORAGE.LoadFromFile} checks these before restoring the complete stock of the category.
-- A failed DCS inventory query leaves all existing files in place. If one category is missing from the inventory, its file is kept.
-- Saving requires `io` in the mission scripting environment.
-- @param #STORAGE self
-- @param #string Path (Optional) Destination directory. Defaults to `lfs.writedir()` when available or the DCS working directory otherwise.
-- @param #string Filename The base name of the files. A file is overwritten when its category is saved.
-- @return #STORAGE self, or `false` if `io` is unavailable, no DCS warehouse is available or the inventory query fails.
function STORAGE:SaveToFile(Path,Filename)

    if not io then
      BASE:E("ERROR: io not desanitized. Can't save the files.")
      return false
    end

    -- Fix: Without a DCS warehouse all categories counted as limited, so empty files replaced the saved ones. Now nothing is saved.
    if not self.warehouse then
      self:E(self.lid.."ERROR: No DCS warehouse. Can't save the files.")
      return false
    end
  
    -- Check default path.
    if Path==nil and not lfs then
      BASE:E("WARNING: lfs not desanitized. File will be saved in DCS installation root directory rather than your given path.")
    end
    
    -- Fix: GetInventory() turns a failed DCS query into empty tables, which replaced the saved files. Now the query is checked and nothing is saved if it failed.
    local inventory = self.warehouse:getInventory()
    if type(inventory) ~= "table" then
      self:E(self.lid.."ERROR: Inventory query failed. Existing files are kept.")
      return false
    end

    -- Fix: Weapons were saved from the item list of ENUMS.Storage (1454 getItemCount calls, items missing in ENUMS were lost), now from the inventory like aircraft and liquids.
    -- Fix: A limited category that was used up is empty in the inventory, so no file was written and LoadFromFile() restored the old stock. Now the file of a limited category is always written.
    -- Fix: Unlimited liquids were saved with the values of the mission editor. Now unlimited categories are not saved.
    if self:IsLimitedLiquids() then
      self:_SaveInventoryFile(Path, Filename.."_Liquids.csv", "Liquids in Storage", inventory.liquids)
    end

    if self:IsLimitedAircraft() then
      self:_SaveInventoryFile(Path, Filename.."_Aircraft.csv", "Aircraft in Storage", inventory.aircraft)
    end

    if self:IsLimitedWeapons() then
      self:_SaveInventoryFile(Path, Filename.."_Weapons.csv", "Weapons and Materiel in Storage", inventory.weapon)
    end

  return self
end

--- Write one category of the inventory to a file: the header line "<Title> (complete):", one line "name=amount" per entry sorted by name, and the end line "End of Storage: N entries".
-- @param #STORAGE self
-- @param #string Path The path to use.
-- @param #string Filename The name of the file.
-- @param #string Title Title of the category in the header line, e.g. "Aircraft in Storage".
-- @param #table Inventory Amount per item name (aircraft, weapons) or liquid type. If `nil`, the category is missing in the DCS inventory and no file is written.
function STORAGE:_SaveInventoryFile(Path, Filename, Title, Inventory)

  if type(Inventory) ~= "table" then
    self:E(self.lid.."ERROR: Category missing in the inventory. Existing file is kept: "..tostring(Filename))
    return
  end

  local keys = {}
  for key in pairs(Inventory) do
    keys[#keys+1] = key
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)

  local lines = { Title.." (complete):" }
  for _, key in ipairs(keys) do
    lines[#lines+1] = tostring(key).."="..tostring(Inventory[key])
  end
  lines[#lines+1] = string.format("End of Storage: %d entries", #keys)

  UTILS.SaveToFile(Path, Filename, table.concat(lines, "\n").."\n")

  if self.verbose and self.verbose > 0 then
    self:I(self.lid.."Saving "..tostring(Path).."\\"..tostring(Filename))
  end
end

--- Load limited warehouse categories from CSV files with the suffixes `_Liquids.csv`, `_Aircraft.csv` and `_Weapons.csv`.
-- A complete file written by @{#STORAGE.SaveToFile} replaces the category stock. Items absent from the file are set to zero.
-- To apply a complete file, the loader needs valid data lines, a matching entry count in the closing line and the current DCS inventory for that category.
-- A file from an older version is a partial import. Only valid entries in the file are applied.
-- Loading requires `io` in the mission scripting environment.
-- @param #STORAGE self
-- @param #string Path (Optional) Directory containing the files. Defaults to `lfs.writedir()` when available or the DCS working directory otherwise.
-- @param #string Filename The base name of the files.
-- @return #STORAGE self, or `false` if `io` is unavailable or no DCS warehouse is available.
function STORAGE:LoadFromFile(Path,Filename)
 
 if not io then
      BASE:E("ERROR: io not desanitized. Can't read the files.")
    return false
  end

  -- Fix: Without a DCS warehouse, setting the loaded amounts crashed. Now nothing is loaded.
  if not self.warehouse then
    self:E(self.lid.."ERROR: No DCS warehouse. Can't load the files.")
    return false
  end
  
  -- Check default path.
  if Path==nil and not lfs then
    BASE:E("WARNING: lfs not desanitized. File will be read from DCS installation root directory rather than your give path.")
  end

  -- Fix: GetInventory() turns a failed DCS query into empty tables, so a complete file was applied without setting the missing entries to 0. Now the inventory is passed as nil and a complete file is rejected.
  local inventory = self.warehouse:getInventory()
  if type(inventory) ~= "table" then
    self:E(self.lid.."ERROR: Inventory query failed. Complete files are not applied.")
    inventory = {}
  end

  -- Fix: Aircraft and weapons used up to 0 are not listed in the inventory and were missing in the file, so they kept the stock of the mission editor after loading.
  -- Now a complete file defines the whole category: entries of the warehouse that are not in the file are set to 0.
  if self:IsLimitedLiquids() then
    self:_LoadInventoryFile(Path, Filename.."_Liquids.csv", "Liquids in Storage", inventory.liquids, true)
  end

  if self:IsLimitedAircraft() then
    self:_LoadInventoryFile(Path, Filename.."_Aircraft.csv", "Aircraft in Storage", inventory.aircraft)
  end

  if self:IsLimitedWeapons() then
    self:_LoadInventoryFile(Path, Filename.."_Weapons.csv", "Weapons and Materiel in Storage", inventory.weapon)
  end

  return self
end

--- Load one category from a file written by @{#STORAGE.SaveToFile}.
-- Data lines are "name=amount" with exactly one "=". A weapon name in the form "{a,b,c,d}" is read as wsType table.
-- A complete file has the header line "<Title> (complete):" and ends with "End of Storage: N entries". It is validated as a whole and then defines the whole category:
-- entries of the given inventory that are not in the file are set to 0.
-- A file with the header line "<Title>:" (older versions) is a partial import of the valid data lines.
-- @param #STORAGE self
-- @param #string Path The path to use.
-- @param #string Filename The name of the file.
-- @param #string Title Title of the category in the header line, e.g. "Aircraft in Storage".
-- @param #table Inventory Current amount per item name or liquid type of this category. If `nil` (inventory query failed), a complete file is rejected.
-- @param #boolean Liquids If `true`, the names are liquid types and read as numbers.
function STORAGE:_LoadInventoryFile(Path, Filename, Title, Inventory, Liquids)

  local file = tostring(Path).."\\"..tostring(Filename)

  local Ok, Lines = UTILS.LoadFromFile(Path, Filename)
  if not Ok then
    self:E("File could not be found: "..file)
    return
  end

  if self.verbose and self.verbose > 0 then
    self:I(self.lid.."Loading "..file)
  end

  -- Read the lines. Trailing white space (e.g. CR of an edited file) and empty lines are ignored.
  local complete = false
  local entries = nil
  local count = 0
  local malformed = 0
  local amounts = {}
  for _, line in ipairs(Lines) do
    line = string.gsub(line, "%s+$", "")
    if line == Title.." (complete):" then
      complete = true
    elseif line == Title..":" then
      -- Header of older versions.
    elseif string.find(line, "^End of Storage: %d+ entries$") then
      entries = tonumber(string.match(line, "%d+"))
    elseif line ~= "" then
      count = count + 1
      local name, value = string.match(line, "^([^=]+)=([^=]+)$")
      local amount = tonumber(value)
      if name and amount then
        if Liquids then
          name = tonumber(name)
        elseif string.find(name, "{") == 1 then
          local wsType = {}
          for _, part in ipairs(UTILS.Split(string.gsub(name, "[{}]", ""), ",")) do
            wsType[#wsType+1] = tonumber(part) or part
          end
          name = wsType
        end
      else
        name = nil
      end
      if name ~= nil then
        amounts[name] = amount
      else
        malformed = malformed + 1
      end
    end
  end

  -- A complete file must be valid as a whole, otherwise it could empty the category.
  if complete then
    local reason = nil
    if malformed > 0 then
      reason = string.format("%d malformed lines", malformed)
    elseif entries ~= count then
      reason = string.format("end line expects %s entries, file has %d (truncated?)", tostring(entries), count)
    elseif type(Inventory) ~= "table" then
      reason = "inventory query failed"
    end
    if reason then
      self:E(self.lid.."ERROR: File rejected, "..reason..". Nothing changed: "..file)
      return
    end

    -- Set entries missing in the file to 0.
    for name in pairs(Inventory) do
      if amounts[name] == nil then
        self:SetAmount(name, 0)
      end
    end
  elseif malformed > 0 then
    self:E(self.lid..string.format("WARNING: %d malformed lines skipped in %s", malformed, file))
  end

  for name, amount in pairs(amounts) do
    self:SetAmount(name, amount)
  end
end

--- Start periodic saves with @{#STORAGE.SaveToFile}.
-- @param #STORAGE self
-- @param #string Path (Optional) Directory used for both saving and the initial load. Uses the same default as @{#STORAGE.SaveToFile}.
-- @param #string Filename The base name of the files.
-- @param #number Interval (Optional) Delay to the first save and interval between saves in seconds. Defaults to 300.
-- @param #boolean LoadOnce (Optional) Attempt to load saved stock before starting the timer. Defaults to `true`. Pass `false` to skip the initial load.
-- @return #STORAGE self
function STORAGE:StartAutoSave(Path,Filename,Interval,LoadOnce)
  if LoadOnce ~= false then
    self:LoadFromFile(Path,Filename)
  end
  local interval = Interval or 300
  -- Fix: A second call started a second timer, the first one could not be stopped any more. Now a running autosave is stopped first.
  self:StopAutoSave()
  self.SaverTimer = TIMER:New(STORAGE.SaveToFile,self,Path,Filename)
  self.SaverTimer:Start(interval,interval)
  return self
end

--- Stop a running STORAGE autosave process.
-- @param #STORAGE self
-- @return #STORAGE self
function STORAGE:StopAutoSave()
  if self.SaverTimer and self.SaverTimer:IsRunning() then
    self.SaverTimer:Stop()
    self.SaverTimer = nil
  end
  return self
end

--- Try to find the #STORAGE object of one of the many "H"-Helipads in Syria. You need to put a (small, round) zone on top of it, because the name is not unique(!).
-- @param #STORAGE self
-- @param #string ZoneName The name of the zone where to find the helipad.
-- @return #STORAGE self or nil if not found.
function STORAGE:FindSyriaHHelipadWarehouse(ZoneName)
 local findzone = ZONE:New(ZoneName)
 local base = world.getAirbases()
 for i = 1, #base do
   local info = {}
   --info.desc = Airbase.getDesc(base[i])
   info.callsign = Airbase.getCallsign(base[i])
   info.id = Airbase.getID(base[i])
   --info.cat = Airbase.getCategory(base[i])
   info.point = Airbase.getPoint(base[i])
   info.coordinate = COORDINATE:NewFromVec3(info.point)
   info.DCSObject = base[i]
   --if Airbase.getUnit(base[i]) then
       --info.unitId = Airbase.getUnit(base[i]):getID()
   --end
   if info.callsign == "H" and findzone:IsCoordinateInZone(info.coordinate) then
    info.warehouse = info.DCSObject:getWarehouse()
    info.Storage = STORAGE:New(info.callsign..info.id)
    info.Storage.airbase = info.DCSObject
    info.Storage.warehouse = info.warehouse         
    return info.Storage
   end
 end
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
