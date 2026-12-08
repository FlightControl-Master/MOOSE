--- **Core** - FSMs (Finite State Machines) are objects that model and control long lasting processes and workflows.
--
-- ===
--
-- ## Features:
--
--   * Provide a base class to model your own state machines.
--   * Trigger events synchronously.
--   * Trigger events asynchronously.
--   * Handle events before or after the event was triggered.
--   * Handle state transitions before and after the state change caused by an event.
--   * Embed FSMs as sub-processes in a main FSM.
--   * For internal MOOSE purposes, further state machines have been designed:
--     - to handle controllables (groups and units).
--     - to handle sets of objects.
--
-- ===
--
-- A Finite State Machine (FSM) models a process flow that transitions between various **States** through triggered **Events**.
--
-- An FSM can only be in one of a finite number of states.
-- The machine is in only one state at a time; the state it is in at any given time is called the **current state**.
-- It can change from one state to another when initiated by an **__internal__ or __external__ triggering event**, which is called a **transition**.
-- An **FSM implementation** is defined by **a list of its states**, **its initial state**, and **the triggering events** for **each possible transition**.
-- An FSM implementation consists of **two parts**: a set of **state transition rules**, and a set of **state transition handlers** implementing those transitions.
--
-- The FSM class supports a **hierarchical implementation of a Finite State Machine**,
-- that is, it allows to **embed existing FSM implementations in a master FSM**.
-- FSM hierarchies allow for efficient FSM re-use, **not having to re-invent the wheel every time again** when designing complex processes.
--
-- ![Workflow Example](..\Presentations\FSM\Dia2.JPG)
--
-- The above diagram shows a graphical representation of an FSM implementation for a **Task**, which guides a human player towards a zone,
-- orders the player to destroy x targets and accounts the results.
-- Other examples of ready made FSMs could be:
--
--   * Route a plane to a zone flown by a human.
--   * Detect targets by an AI and report to humans.
--   * Account for destroyed targets by human players.
--   * Handle AI infantry to deploy from or embark to a helicopter or airplane or vehicle.
--   * Let an AI patrol a zone.
--
-- The **MOOSE framework** extensively uses the FSM class and derived FSM\_ classes,
-- because **the goal of MOOSE is to simplify mission design complexity for mission building**.
-- By efficiently utilizing the FSM class and derived classes, MOOSE allows mission designers to quickly build processes.
-- **Ready made FSM-based implementation classes** exist within the MOOSE framework that **can easily be re-used,
-- and tailored** by mission designers through **the implementation of Transition Handlers**.
-- Detailed explanations and API specifics are given below. The specifics of the derived FSM classes are described in their class documentation.
--
-- ## Disclaimer
--
-- The FSM class development is based on a finite state machine implementation made by Kyle Conroy.
-- The state machine can be found on [github](https://github.com/kyleconroy/lua-state-machine).
-- I've reworked this development (taken the concept), and created a **hierarchical state machine** out of it, embedded within the DCS simulator.
-- Additionally, I've added extendability and created an API that allows seamless FSM implementation.
--
-- The following derived classes are available in the MOOSE framework and implement a specialized form of an FSM:
--
--   * @{#FSM_CONTROLLABLE}: Models Finite State Machines for @{Wrapper.Controllable}s, which are @{Wrapper.Group}s, @{Wrapper.Unit}s, @{Wrapper.Client}s.
  --   * @{#FSM_SET}: Provides a @{Core.Set} to the handlers of a workflow involving multiple objects.
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions: **funkyfranky**
--
-- ===
--
-- @module Core.Fsm
-- @image Core_Finite_State_Machine.JPG

do -- FSM

  --- FSM class
  -- @type FSM
  -- @field #string ClassName Name of the class.
  -- @field Core.Scheduler#SCHEDULER CallScheduler The scheduler for delayed FSM events.
  -- @field #table options Options local to this FSM instance.
  -- @field #table subs Sub-process rules indexed by source state and event name.
  -- @field #table Scores Scores.
  -- @field #string current Current state name.
  -- @extends Core.Base#BASE

  --- A Finite State Machine (FSM) models a process flow that transitions between various **States** through triggered **Events**.
  --
  -- An FSM can only be in one of a finite number of states.
  -- The machine is in only one state at a time; the state it is in at any given time is called the **current state**.
  -- It can change from one state to another when initiated by an **__internal__ or __external__ triggering event**, which is called a **transition**.
  -- An **FSM implementation** is defined by **a list of its states**, **its initial state**, and **the triggering events** for **each possible transition**.
  -- An FSM implementation consists of **two parts**: a set of **state transition rules**, and a set of **state transition handlers** implementing those transitions.
  --
  -- The FSM class supports a **hierarchical implementation of a Finite State Machine**,
  -- that is, it allows to **embed existing FSM implementations in a master FSM**.
  -- FSM hierarchies allow for efficient FSM re-use, **not having to re-invent the wheel every time again** when designing complex processes.
  --
  -- ![Workflow Example](..\Presentations\FSM\Dia2.JPG)
  --
  -- The above diagram shows a graphical representation of an FSM implementation for a **Task**, which guides a human player towards a zone,
  -- orders the player to destroy x targets and accounts the results.
  -- Other examples of ready made FSMs could be:
  --
  --   * route a plane to a zone flown by a human
  --   * detect targets by an AI and report to humans
  --   * account for destroyed targets by human players
  --   * handle AI infantry to deploy from or embark to a helicopter or airplane or vehicle
  --   * let an AI patrol a zone
  --
  -- The **MOOSE framework** extensively uses the FSM class and derived FSM\_ classes,
  -- because **the goal of MOOSE is to simplify mission design complexity for mission building**.
  -- By efficiently utilizing the FSM class and derived classes, MOOSE allows mission designers to quickly build processes.
  -- **Ready made FSM-based implementation classes** exist within the MOOSE framework that **can easily be re-used,
  -- and tailored** by mission designers through **the implementation of Transition Handlers**.
  --
  -- ![Transition Rules and Transition Handlers and Event Triggers](..\Presentations\FSM\Dia3.JPG)
  --
  -- The FSM class is the base class of all FSM\_ derived classes. It implements the main functionality to define and execute Finite State Machines.
  -- The derived FSM\_ classes extend the Finite State Machine functionality to run a workflow process for a specific purpose or component.
  --
  -- Finite State Machines have **Transition Rules**, **Transition Handlers** and **Event Triggers**.
  --
  -- The **Transition Rules** define the "Process Flow Boundaries", that is,
  -- the path that can be followed hopping from state to state upon triggered events.
  -- If an event is triggered and there is no valid path for that event from the current state,
  -- the event is ignored: the state does not change and no handler is called.
  --
  -- The **Transition Handlers** are special methods that can be defined by the mission designer, following a defined syntax.
  -- If the FSM object finds a method of such a handler, then the method will be called by the FSM, passing specific parameters.
  -- The method can then define its own custom logic to implement the FSM workflow, and to conduct other actions.
  --
  -- The **Event Triggers** are methods that are defined by the FSM, which the mission designer can use to implement the workflow.
  -- Most of the time, these Event Triggers are used within the Transition Handler methods, so that a workflow is created running through the state machine.
  --
  -- As explained above, a FSM supports **Linear State Transitions** and **Hierarchical State Transitions**, and both can be mixed to make a comprehensive FSM implementation.
  -- The below documentation has a separate chapter explaining both transition modes, taking into account the **Transition Rules**, **Transition Handlers** and **Event Triggers**.
  --
  -- ## FSM Linear Transitions
  --
  -- Linear Transitions are Transition Rules allowing an FSM to transition from one or multiple possible **From** state(s) towards a **To** state upon a Triggered **Event**.
  -- The Linear transition rule evaluation will always be done from the **current state** of the FSM.
  -- If no valid Transition Rule can be found, the event is ignored and the FSM stays in its current state.
  --
  -- ### FSM Transition Rules
  --
  -- The FSM has transition rules that it follows and validates, as it walks the process.
  -- These rules define when an FSM can transition from a specific state towards an other specific state upon a triggered event.
  --
  -- The method @{#FSM.AddTransition}() specifies a new possible Transition Rule for the FSM.
  --
  -- The initial state can be defined using the method @{#FSM.SetStartState}(). The default start state of an FSM is "none".
  --
  -- Find below an example of a Linear Transition Rule definition for an FSM.
  --
  --      local FsmSwitch = FSM:New() -- Core.Fsm#FSM
  --      FsmSwitch:SetStartState( "Off" )
  --      FsmSwitch:AddTransition( "Off", "SwitchOn", "On" )
  --      FsmSwitch:AddTransition( "Off", "SwitchMiddle", "Middle" )
  --      FsmSwitch:AddTransition( "On", "SwitchOff", "Off" )
  --      FsmSwitch:AddTransition( "Middle", "SwitchOff", "Off" )
  --
  -- The above code snippet models a 3-way switch Linear Transition:
  --
  --    * It can be switched **On** by triggering event **SwitchOn**.
  --    * It can be switched to the **Middle** position, by triggering event **SwitchMiddle**.
  --    * It can be switched **Off** by triggering event **SwitchOff**.
  --    * Note that once the Switch is **On** or **Middle**, it can only be switched **Off**.
  --
  -- #### Some additional comments:
  --
  -- Note that Linear Transition Rules **can be declared in a few variations**:
  --
  --    * The From states can be **a table of strings**, indicating that the transition rule will be valid **if the current state** of the FSM is **one of the given From states**.
  --    * The From state can be **"*"**, which applies when the event has no rule for the current state.
  --    * The To state can be a **"*"**, indicating that the FSM **stays in its current state**.
  --
  -- The below code snippet shows how the two last lines can be rewritten and condensed.
  --
  --      FsmSwitch:AddTransition( { "On",  "Middle" }, "SwitchOff", "Off" )
  --
  -- ### Transition Handling
  --
  -- ![Transition Handlers](..\Presentations\FSM\Dia4.JPG)
  --
  -- An FSM transitions in **4 moments** when an Event is being triggered and processed.
  -- The mission designer can define specific logic for each moment in methods following a defined naming syntax.
  -- These methods define the flow of the FSM process, because the FSM events are typically triggered within those methods.
  --
  --    * To handle **State** transition moments, create methods starting with OnLeave or OnEnter concatenated with the State name.
  --    * To handle **Event** transition moments, create methods starting with OnBefore or OnAfter concatenated with the Event name.
  --
  -- For a linear transition, OnBefore*Event* and OnLeave*From* run before the state update.
  -- OnAfter*Event* and OnEnter*To* follow in that order. A sub-process returning to its parent runs its OnEnter handlers before its OnAfter handlers.
  --
  -- #### Lower case and upper case handlers
  --
  -- For these four steps, the FSM calls the lower-case handler first and then the upper-case handler when both are defined and the transition continues.
  --
  --    * **onbefore**, **onleave**, **onafter**, **onenter**: Used by the MOOSE classes to implement their own logic, e.g. ARTY:onafterStop().
  --    * **OnBefore**, **OnLeave**, **OnAfter**, **OnEnter**: Intended for the mission designer, to add behavior to a MOOSE class without replacing its logic.
  --
  -- A mission script that defines a lower case handler of a MOOSE class replaces the logic of that class for the transition.
  -- So mission scripts should use the upper case handlers, unless they deliberately want to change the behavior of the class.
  -- For an FSM of your own, both variants work the same way.
  --
  -- The optional **onstatechange**( From, Event, To, ... ) handler runs after the OnAfter and OnEnter handlers.
  -- A parent event that starts a sub-process skips these handlers in the parent.
  --
  -- #### Example: Handler order and parameters
  --
  --     local Light = FSM:New()
  --     Light:SetStartState( "Green" )
  --     Light:AddTransition( "Green", "Switch", "Red" )
  --
  --     function Light:OnBeforeSwitch( From, Event, To, Count, Note, Text ) self:I( "OnBeforeSwitch" ) end
  --     function Light:OnLeaveGreen( From, Event, To, Count, Note, Text )   self:I( "OnLeaveGreen" )   end
  --     function Light:OnAfterSwitch( From, Event, To, Count, Note, Text )  self:I( "OnAfterSwitch" )  end
  --     function Light:OnEnterRed( From, Event, To, Count, Note, Text )     self:I( "OnEnterRed" )     end
  --
  --     Light:Switch( 1, nil, "x" )
  --
  -- What happens:
  --
  --   * Switch() is processed immediately. The handlers are called in the order OnBeforeSwitch, OnLeaveGreen, OnAfterSwitch, OnEnterRed.
  --   * The state changes from "Green" to "Red" between OnLeaveGreen and OnAfterSwitch.
  --   * Each handler receives From = "Green", Event = "Switch", To = "Red", followed by Count = 1, Note = nil and Text = "x".
  --   * A second Light:Switch() does nothing, because there is no transition rule for Switch from state "Red".
  --
  -- #### Example: Cancel a transition
  --
  --     local Door = FSM:New()
  --     Door:SetStartState( "Closed" )
  --     Door:AddTransition( "Closed", "Open", "Open" )
  --     Door.Locked = true
  --
  --     function Door:OnBeforeOpen( From, Event, To )
  --       if self.Locked then
  --         return false
  --       end
  --     end
  --
  --     local Result = Door:Open()  -- Result is false, the door stays "Closed".
  --     Door.Locked = false
  --     Door:Open()                 -- The door is "Open" now.
  --
  -- What happens:
  --
  --   * In the first call, OnBeforeOpen returns false. The transition is cancelled: the state stays "Closed",
  --     no other handler is called, and Open() returns false.
  --   * In the second call, OnBeforeOpen returns nothing, so the transition is done and the state becomes "Open".
  --
  -- #### Example: Class logic and mission handlers
  --
  --     -- Place an artillery group named "Artillery" in the mission first.
  --     local Artillery = ARTY:New( GROUP:FindByName( "Artillery" ) )
  --     function Artillery:OnAfterStart( Controllable, From, Event, To )
  --       MESSAGE:New( "Artillery started", 10 ):ToAll()
  --     end
  --
  --     Artillery:Start()
  --
  -- What happens:
  --
  --   * Start() calls ARTY:onafterStart() first to initialize the artillery, then Artillery:OnAfterStart() to show the message.
  --   * Defining Artillery:onafterStart() would replace the class's initialization handler.
  --
  -- **The OnLeave and OnBefore transition methods may return false, which will cancel the transition!**
  -- A cancelled synchronous event returns false.
  --
  -- FSM and FSM_CONTROLLABLE catch handler errors, write the handler name and error to the DCS log, and continue processing the transition.
  -- FSM_SET calls its handlers directly, so their errors propagate to the caller.
  --
  -- Transition Handler methods need to follow the above specified naming convention, and they receive parameters from the FSM.
  -- These parameters are in this order: From, Event, To:
  --
  --    * From = A string containing the From state.
  --    * Event = A string containing the Event name that was triggered.
  --    * To = A string containing the To state.
  --
  -- In addition, each of these methods receives the arguments that were passed to the Event Trigger. See the example in the section Event Triggers below.
  --
  -- ### Event Triggers
  --
  -- ![Event Triggers](..\Presentations\FSM\Dia5.JPG)
  --
  -- The FSM creates two **Event Trigger methods** for each Event.
  -- Events can be triggered in two modes, **synchronous** and **asynchronous**:
  --
  --    * The method **FSM:Event( ... )** triggers an Event that will be processed **synchronously**, i.e. **immediately**.
  --    * The method **FSM:__Event( Delay, ... )** triggers an Event that will be processed **asynchronously** after __Delay__ seconds.
  --      The two leading underscores mark the delayed variant of the Event Trigger. The first parameter is always the delay.
  --
  -- For example, AddTransition( "Green", "Switch", "Red" ) creates the methods **Switch()** and **__Switch( Delay )**.
  --
  -- The distinction between these 2 Event Trigger methods is important to understand. An asynchronous call schedules the Event Trigger to be executed at a later time,
  -- and processing just continues. Synchronous Event Trigger methods are useful to change the state of the FSM immediately, but may have a larger processing impact.
  --
  -- The following example demonstrates the difference between synchronous and asynchronous Event Triggering.
  --
  --       function MyFsm:OnAfterEvent( From, Event, To, Amount, Data )
  --         self:I( { Amount = Amount, Value = Data.Value } )
  --       end
  --
  --       local Amount = 1
  --       local Data = { Value = 1 }
  --       MyFsm:__Event( 5, Amount, Data )
  --
  --       Amount = Amount + 1
  --       Data.Value = Data.Value + 1
  --       MyFsm:Event( Amount, Data )
  --
  -- In this example, the **:OnAfterEvent**() Transition Handler will be called whenever **Event** is processed.
  -- The last line triggers the **Event** synchronously, so the handler runs immediately.
  -- The **__Event**( 5, ... ) line triggers the **Event** asynchronously, so the handler runs after 5 seconds.
  --
  -- The output of this code fragment will be:
  --
  --    * Amount = 2, Value = 2 (immediately)
  --    * Amount = 1, Value = 2 (after 5 seconds)
  --
  -- The arguments of an asynchronous event are stored when the event is triggered. A number or string keeps the value it had at that time.
  -- A table or object, however, is passed by reference, so the handler sees the changes made in the meantime.
  -- So be careful when passing tables and objects in asynchronous processing!
  --
  -- Event arguments are passed to the handlers as given, including nil values in the middle or at the end.
  --
  -- #### Positive and negative delays
  --
  -- The sign of the delay decides what happens if the same event is already scheduled:
  --
  --    * **Positive or zero delay**, e.g. **FSM:__Event( 5 )**. Each call schedules its own event. The transition rules still apply when each event fires.
  --      A delay of zero schedules the event for the next timer opportunity.
  --    * **Negative delay**, e.g. **FSM:__Event( -5 )**: The event is scheduled after 5 seconds, but only if the same event is not already waiting from an earlier call with a negative delay.
  --      Otherwise the call is ignored. This keeps at most one event scheduled with a negative delay per event name and FSM instance.
  --      The lock ends when the scheduled event is processed, also if its transition is not possible at that time.
  --      Synchronous calls and calls with a non-negative delay are independent of this lock.
  --
  -- A delay is required. **FSM:__Event()** without a delay raises an error.
  --
  -- #### Example: Positive and negative delays
  --
  --     local Radar = FSM:New()
  --     Radar:SetStartState( "On" )
  --     Radar:AddTransition( "*", "Ping", "*" )
  --
  --     function Radar:OnAfterPing( From, Event, To, Text )
  --       self:I( Text )
  --     end
  --
  --     Radar:__Ping( 5, "first" )
  --     Radar:__Ping( 5, "second" )
  --     Radar:__Ping( -5, "third" )
  --     Radar:__Ping( -1, "fourth" )
  --     Radar:Ping( "now" )
  --
  -- What happens:
  --
  --   * "now" is logged immediately, because Ping() is synchronous.
  --   * After 5 seconds, "first", "second" and "third" are logged. Each positive delay schedules its own event.
  --   * "fourth" is never logged. When __Ping( -1 ) is called, the event "third" from the negative delay -5 is still waiting, so the call is ignored.
  --
  -- #### Example: Status loop
  --
  --     local Monitor = FSM:New()
  --     Monitor:SetStartState( "Stopped" )
  --     Monitor:AddTransition( "Stopped", "Start", "Running" )
  --     Monitor:AddTransition( "*", "Status", "*" )
  --     Monitor:AddTransition( "*", "Stop", "Stopped" )
  --
  --     function Monitor:OnAfterStart( From, Event, To )
  --       self:__Status( -10 )
  --     end
  --
  --     function Monitor:OnAfterStatus( From, Event, To )
  --       self:I( "Status in state " .. To )
  --       if self:Is( "Running" ) then
  --         self:__Status( -10 )
  --       end
  --     end
  --
  --     Monitor:Start()
  --     Monitor:__Status( -10 )  -- Ignored, a Status event is already waiting.
  --
  -- What happens:
  --
  --   * Start() changes the state to "Running" and OnAfterStart schedules the first Status event in 10 seconds.
  --   * The second __Status( -10 ) is ignored, so there is only one status loop. With a positive delay, there would be two loops running in parallel.
  --   * Every 10 seconds, OnAfterStatus logs the state and schedules the next Status event.
  --   * If Monitor:Stop() is called at 35 seconds, the Status event scheduled for 40 seconds still runs, because the base FSM keeps pending events after Stop.
  --     It logs "Status in state Stopped" and does not schedule a new event, so the loop ends.
  --
  -- Delayed events stay scheduled when the FSM changes its state. For the FSM base class, this also applies to a **Stop** event:
  -- pending events still run afterwards, and their transition rules decide whether they have an effect.
  -- To let queued events expire without taking a transition, define their rules to exclude the stopped state.
  -- To remove the schedules immediately, call **self.CallScheduler:Clear()** in the Stop handler.
  -- @{#FSM_CONTROLLABLE} and the classes derived from it release all pending delayed events when a Stop event is accepted, before the OnAfterStop and OnEnterStopped handlers run.
  --
  -- ### Linear Transition Example
  --
  -- This example is fully implemented in the MOOSE test mission on GitHub: [FSM-100 - Transition Explanation](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/master/Core/FSM/FSM-100%20-%20Transition%20Explanation)
  --
  -- It models a unit standing still near Batumi, and flaring every 5 seconds while switching between a Green flare and a Red flare.
  -- The purpose of this example is not to show how exciting flaring is, but it demonstrates how a Linear Transition FSM can be build.
  -- Have a look at the source code. The source code is also further explained below in this section.
  --
  -- The example creates a new FsmDemo object from class FSM.
  -- It will set the start state of FsmDemo to state **Green**.
  -- Two Linear Transition Rules are created, where upon the event **Switch**,
  -- the FsmDemo will transition from state **Green** to **Red** and from **Red** back to **Green**.
  --
  -- ![Transition Example](..\Presentations\FSM\Dia6.JPG)
  --
  --      local FsmDemo = FSM:New() -- #FsmDemo
  --      FsmDemo:SetStartState( "Green" )
  --      FsmDemo:AddTransition( "Green", "Switch", "Red" )
  --      FsmDemo:AddTransition( "Red", "Switch", "Green" )
  --
  -- In the above example, the FsmDemo could flare every 5 seconds a Green or a Red flare into the air.
  -- The next code implements this through the event handling method **OnAfterSwitch**.
  --
  -- ![Transition Flow](..\Presentations\FSM\Dia7.JPG)
  --
  --      function FsmDemo:OnAfterSwitch( From, Event, To, FsmUnit )
  --        self:T( { From, Event, To, FsmUnit } )
  --
  --        if From == "Green" then
  --          FsmUnit:Flare(FLARECOLOR.Green)
  --        else
  --          if From == "Red" then
  --            FsmUnit:Flare(FLARECOLOR.Red)
  --          end
  --        end
  --        self:__Switch( 5, FsmUnit ) -- Trigger the next Switch event to happen in 5 seconds.
  --      end
  --
  --      FsmDemo:__Switch( 5, FsmUnit ) -- Trigger the first Switch event to happen in 5 seconds.
  --
  -- The OnAfterSwitch implements a loop. The last line of the code fragment triggers the Switch Event within 5 seconds.
  -- Upon the event execution (after 5 seconds), the OnAfterSwitch method of FsmDemo is called (note the colon notation ":").
  -- The OnAfterSwitch method receives from the FSM the 3 transition parameter details ( From, Event, To ),
  -- and one additional parameter that was given when the event was triggered, which is in this case the Unit that is used within OnAfterSwitch.
  --
  --      function FsmDemo:OnAfterSwitch( From, Event, To, FsmUnit )
  --
  -- For debugging reasons the received parameters are traced within the DCS.log.
  --
  --         self:T( { From, Event, To, FsmUnit } )
  --
  -- The method will check if the From state received is either "Green" or "Red" and will flare the respective color from the FsmUnit.
  --
  --        if From == "Green" then
  --          FsmUnit:Flare(FLARECOLOR.Green)
  --        else
  --          if From == "Red" then
  --            FsmUnit:Flare(FLARECOLOR.Red)
  --          end
  --        end
  --
  -- It is important that the Switch event is triggered again, otherwise the FsmDemo would stop working after the first Event has been handled.
  --
  --        FsmDemo:__Switch( 5, FsmUnit ) -- Trigger the next Switch event to happen in 5 seconds.
  --
  -- The code fragment below extends the FsmDemo with a **Linear Transition Rule** that has multiple **From states declared as a table**.
  -- The new event **Stop** will cancel the Switching process.
  -- The transition for event Stop can be executed if the current state of the FSM is either "Red" or "Green".
  --
  --      local FsmDemo = FSM:New() -- #FsmDemo
  --      FsmDemo:SetStartState( "Green" )
  --      FsmDemo:AddTransition( "Green", "Switch", "Red" )
  --      FsmDemo:AddTransition( "Red", "Switch", "Green" )
  --      FsmDemo:AddTransition( { "Red", "Green" }, "Stop", "Stopped" )
  --
  -- The transition for event Stop can also be simplified, as any current state of the FSM is valid.
  --
  --      FsmDemo:AddTransition( "*", "Stop", "Stopped" )
  --
  -- So... When FsmDemo:Stop() is being triggered, the state of FsmDemo will transition from Red or Green to Stopped.
  -- As no transition handler is defined for that transition, no new event is triggered, and the FsmDemo process flow halts.
  --
  -- ## FSM Hierarchical Transitions
  --
  -- Hierarchical Transitions allow to re-use readily available and implemented FSMs.
  -- This is very useful for mission building, where mission designers build complex processes and workflows
  -- by combining smaller FSMs into one single FSM.
  --
  -- The FSM can embed **Sub-FSMs** that will execute and return **multiple possible Return (End) States**.
  -- Depending upon **which state is returned**, the main FSM can continue the flow **triggering specific events**.
  --
  -- The method @{#FSM.AddProcess}() adds a new Sub-FSM to the FSM.
  --
  -- The flow of a Sub-FSM is:
  --
  --    * The Sub-FSM is added for a single **From** state and an **Event** of the main FSM. A table of states or "*" is not supported.
  --    * When the main FSM is in the From state and the Event is triggered, the main FSM stays in the From state and triggers the **Start** event of the Sub-FSM.
  --      The OnAfter and OnEnter handlers of this Event in the main FSM are not called.
  --    * The Sub-FSM defines its end states with @{#FSM.AddEndState}(). The ReturnEvents table of AddProcess maps each end state to an event of the main FSM.
  --    * When the Sub-FSM enters a mapped end state and its parent is still waiting, it calls its own OnEnter handlers before its OnAfter handlers.
  --      Then the **state of the main FSM is set to the end state name** of the Sub-FSM, and the return event of the main FSM is triggered.
  --      The transition rule for the return event must therefore accept the end state of the Sub-FSM as From state, for example with "*".
  --    * The Sub-FSM returns only while the main FSM is still in the From state that started it and has taken no transition out of that state since then.
  --      A Stop transition out of that state ends the wait, even if a subsequent Start brings the main FSM back to the same state.
  --    * When the Sub-FSM accepts its Start event, it clears all of its pending delayed events and binds the new run to the waiting parent.
  --      This happens before the child's OnAfter and OnEnter handlers, which can schedule events for the new run.
  --      A rejected Start keeps the existing binding and pending delayed events.
  --    * A return belongs to the run that reached the end state. If a handler of the end state starts a new run, only the new run returns.
  --    * While the Sub-FSM is running, i.e. it is neither in its start state nor in an end state, the Event of the main FSM is rejected.
  --      The synchronous Event trigger returns false in this case.
  --    * @{#FSM.SetProcess}() replaces the Sub-FSM that is started by the next Event.
  --
  -- #### Example: Sub-process
  --
  --     -- The sub-process refuels an aircraft. It ends in "Full" or "Aborted".
  --     local Refuel = FSM:New()
  --     Refuel:SetStartState( "Idle" )
  --     Refuel:AddTransition( { "Idle", "Full", "Aborted" }, "Start", "Refueling" )
  --     Refuel:AddTransition( "Refueling", "Done", "Full" )
  --     Refuel:AddTransition( "Refueling", "Abort", "Aborted" )
  --     Refuel:AddEndState( "Full" )
  --     Refuel:AddEndState( "Aborted" )
  --
  --     function Refuel:OnAfterStart( From, Event, To )
  --       self:__Done( 60 )
  --     end
  --
  --     -- The main FSM starts the sub-process with the event Refuel in state "Parked".
  --     local Mission = FSM:New()
  --     Mission:SetStartState( "Parked" )
  --     Mission:AddProcess( "Parked", "Refuel", Refuel, { Full = "Ready", Aborted = "Grounded" } )
  --     Mission:AddTransition( "Parked", "Stop", "Stopped" )
  --     Mission:AddTransition( "*", "Ready", "ReadyForTakeoff" )
  --     Mission:AddTransition( "*", "Grounded", "Grounded" )
  --
  --     Mission:Refuel()
  --
  -- What happens:
  --
  --   * Mission:Refuel() keeps the Mission in state "Parked" and triggers Refuel:Start(). The Refuel FSM changes to "Refueling" and schedules Done in 60 seconds.
  --     The OnAfterRefuel and OnEnterParked handlers of the Mission are not called.
  --   * Another Mission:Refuel() while the Refuel FSM is "Refueling" is rejected and returns false.
  --   * After 60 seconds, Done changes the Refuel FSM to its end state "Full". The ReturnEvents table maps "Full" to the event "Ready" of the Mission.
  --   * The state of the Mission is set to "Full", and Mission:Ready() changes it to "ReadyForTakeoff". This works because the transition rule for Ready uses "*" as From state.
  --   * If the Mission had been stopped in the meantime, the Refuel FSM would still end in "Full", but the Mission would not be changed.
  --
  -- ===
  --
  -- @field #FSM
  FSM = {
    ClassName = "FSM",
  }

  --- Creates a new FSM object.
  -- @param #FSM self
  -- @return #FSM
  function FSM:New()

    -- Inherits from BASE
    self = BASE:Inherit( self, BASE:New() )

    -- Each FSM has its own options table. A global variable named options must not leak into the FSM.
    self.options = {}
    self.current = "none"
    self.Events = {}
    self.subs = {}
    self.endstates = {}

    self.Scores = {}

    self._StartState = "none"
    self._Transitions = {}
    self._Processes = {}
    self._EndStates = {}
    self._Scores = {}
    self._EventSchedules = {}

    -- Number of state changes. A waiting sub-process returns only if the parent has not left its state since the start.
    self._StateEpoch = 0

    -- Number of accepted starts as sub-process. A return belongs to the run that reached the end state.
    self._RunID = 0

    self.CallScheduler = SCHEDULER:New( self )

    return self
  end

  --- Sets the start state of the FSM. The current state is set to this state as well.
  -- @param #FSM self
  -- @param #string State A string defining the start state.
  function FSM:SetStartState( State )
    self._StartState = State
    self.current = State
  end

  --- Returns the start state of the FSM.
  -- @param #FSM self
  -- @return #string A string containing the start state.
  function FSM:GetStartState()
    return self._StartState or {}
  end

  --- Add a new transition rule to the FSM.
  -- A transition rule defines when and if the FSM can transition from a state towards another state upon a triggered event.
  -- @param #FSM self
  -- @param #string|#table From The source state, a list of source state names, or "*" as a fallback for any state without an explicit rule for this event.
  -- @param #string Event The Event name.
  -- @param #string To The To state, or "*" to stay in the current state.
  function FSM:AddTransition( From, Event, To )

    local Transition = {}
    Transition.From = From
    Transition.Event = Event
    Transition.To = To

    -- Debug message.
    --self:T3( Transition )
    
    self._Transitions[Transition] = Transition
    self:_eventmap( self.Events, Transition )
  end

  --- Returns a table of the transition rules defined within the FSM.
  -- @param #FSM self
  -- @return #table Transitions.
  function FSM:GetTransitions()
    return self._Transitions or {}
  end

  --- Add a sub-process FSM that is started when the Event is triggered in the From state.
  -- See the section about hierarchical transitions in the FSM documentation.
  -- @param #FSM self
  -- @param #string From The From state. Must be a single state name. A table of states or "*" is not supported.
  -- @param #string Event The Event name.
  -- @param Core.Fsm#FSM Process The sub-process FSM. Its Start event must be valid in each state from which it should start.
  -- @param #table ReturnEvents (Optional) Maps child end states to parent events, e.g. { Success = "Finish" }. Unmapped end states finish without returning.
  -- @return Core.Fsm#FSM The sub-process FSM.
  function FSM:AddProcess( From, Event, Process, ReturnEvents )
    --self:T3( { From, Event } )

    -- Sub-processes are looked up by the exact From state, so a table of states or "*" would never start them.
    if type( From ) ~= "string" or From == "*" then
      error( "FSM:AddProcess() requires a single From state name, got " .. tostring( From ) .. " for event " .. tostring( Event ) )
    end

    local Sub = {}
    Sub.From = From
    Sub.Event = Event
    Sub.fsm = Process
    Sub.StartEvent = "Start"
    Sub.ReturnEvents = ReturnEvents

    self._Processes[Sub] = Sub

    self:_submap( self.subs, Sub, nil )

    self:AddTransition( From, Event, From )

    return Process
  end

  --- Returns a table of the sub-process rules defined within the FSM.
  -- @param #FSM self
  -- @return #table Sub-process rules with the fields From, Event, fsm, StartEvent and ReturnEvents.
  function FSM:GetProcesses()

    self:F( { Processes = self._Processes } )

    return self._Processes or {}
  end

  --- Returns the sub-process that is started by an event in a state.
  -- Raises an error if no such sub-process exists.
  -- @param #FSM self
  -- @param #string From The From state.
  -- @param #string Event The Event name.
  -- @return #FSM The sub-process FSM.
  function FSM:GetProcess( From, Event )

    for ProcessID, Process in pairs( self:GetProcesses() ) do
      if Process.From == From and Process.Event == Event then
        return Process.fsm
      end
    end

    error( "Sub-Process from state " .. From .. " with event " .. Event .. " not found!" )
  end

  --- Replaces the sub-process that is started by an event in a state.
  -- Raises an error if no such sub-process exists.
  -- @param #FSM self
  -- @param #string From The From state.
  -- @param #string Event The Event name.
  -- @param #FSM Fsm The new sub-process FSM.
  -- @return #boolean True if the sub-process was replaced.
  function FSM:SetProcess( From, Event, Fsm )

    for ProcessID, Process in pairs( self:GetProcesses() ) do
      if Process.From == From and Process.Event == Event then
        Process.fsm = Fsm
        return true
      end
    end

    error( "Sub-Process from state " .. From .. " with event " .. Event .. " not found!" )
  end

  --- Marks a state as an end state for a sub-process.
  -- A return requires a mapped parent event and a parent that is still waiting for this run.
  -- @param #FSM self
  -- @param #string State The FSM state.
  function FSM:AddEndState( State )
    self._EndStates[State] = State
    self.endstates[State] = State
  end

  --- Returns the End states.
  -- @param #FSM self
  -- @return #table End states.
  function FSM:GetEndStates()
    return self._EndStates or {}
  end

  --- Adds a score for the FSM to be achieved.
  -- @param #FSM self
  -- @param #string State The state of the process when the score needs to be given. (See the relevant state descriptions of the process.)
  -- @param #string ScoreText A text describing the score that is given according to the status.
  -- @param #number Score A number providing the score of the status.
  -- @return #FSM self
  function FSM:AddScore( State, ScoreText, Score )
    self:F( { State, ScoreText, Score } )

    self._Scores[State] = self._Scores[State] or {}
    self._Scores[State].ScoreText = ScoreText
    self._Scores[State].Score = Score

    return self
  end

  --- Adds a score for a sub-process to be achieved.
  -- @param #FSM self
  -- @param #string From The From state of the main process.
  -- @param #string Event The Event of the main process.
  -- @param #string State The state of the sub-process when the score needs to be given. (See the relevant state descriptions of the process.)
  -- @param #string ScoreText A text describing the score that is given according to the status.
  -- @param #number Score A number providing the score of the status.
  -- @return #FSM The sub-process FSM.
  function FSM:AddScoreProcess( From, Event, State, ScoreText, Score )
    self:F( { From, Event, State, ScoreText, Score } )

    local Process = self:GetProcess( From, Event )

    Process._Scores[State] = Process._Scores[State] or {}
    Process._Scores[State].ScoreText = ScoreText
    Process._Scores[State].Score = Score
    
    --self:T3( Process._Scores )
  
    return Process
  end

  --- Returns a table with the scores defined.
  -- @param #FSM self
  -- @return #table Scores.
  function FSM:GetScores()
    return self._Scores or {}
  end

  --- Returns a table with the Subs defined.
  -- @param #FSM self
  -- @return #table Sub-process rules indexed by From state and Event name. Each event entry holds the rules registered for that pair.
  function FSM:GetSubs()
    return self.subs
  end

  --- Load transition handlers from a table. Each key is the handler name, e.g. "OnAfterStart", and each value the handler function.
  -- @param #FSM self
  -- @param #table CallBackTable Table of handler functions.
  function FSM:LoadCallBacks( CallBackTable )

    for name, callback in pairs( CallBackTable or {} ) do
      self[name] = callback
    end

  end

  --- Event map.
  -- @param #FSM self
  -- @param #table Events Events.
  -- @param #table EventStructure Event structure.
  function FSM:_eventmap( Events, EventStructure )
  
      local Event = EventStructure.Event
      local __Event = "__" .. EventStructure.Event
      
      self[Event] = self[Event] or self:_create_transition(Event)
      self[__Event] = self[__Event] or self:_delayed_transition(Event)
      
      -- Debug message.
      --self:T3( "Added methods: " .. Event .. ", " .. __Event )
      
      Events[Event] = self.Events[Event] or { map = {} }
      self:_add_to_map( Events[Event].map, EventStructure )
  
  end

  --- Sub maps.
  -- @param #FSM self
  -- @param #table subs Subs.
  -- @param #table sub Sub.
  -- @param #string name Name.
  function FSM:_submap( subs, sub, name )

    subs[sub.From] = subs[sub.From] or {}
    subs[sub.From][sub.Event] = subs[sub.From][sub.Event] or {}

    -- Make the reference table weak.
    -- setmetatable( subs[sub.From][sub.Event], { __mode = "k" } )

    -- The same entry as in _Processes, so SetProcess() also changes the sub-process that is started.
    sub.ReturnEvents = sub.ReturnEvents or {} -- these events need to be given to find the correct continue event ... if none given, the processing will stop.
    sub.name = name
    sub.fsmparent = self
    subs[sub.From][sub.Event][sub] = sub

  end

  --- Call handler.
  -- @param #FSM self
  -- @param #string step Step "onafter", "onbefore", "onenter", "onleave".
  -- @param #string trigger Trigger.
  -- @param #table params Parameters.
  -- @param #string EventName Event name.
  -- @return Value.
  function FSM:_call_handler( step, trigger, params, EventName )
    -- env.info(string.format("FF T=%.3f _call_handler step=%s, trigger=%s, event=%s", timer.getTime(), step, trigger, EventName))

    local handler = step .. trigger

    if self[handler] then

      --[[
      if step == "onafter" or step == "OnAfter" then
        self:T( ":::>" .. step .. params[2] .. " : " .. params[1] .. " >> " .. params[2] .. ">" .. step .. params[2] .. "()" .. " >> " .. params[3] )
      elseif step == "onbefore" or step == "OnBefore" then
        self:T( ":::>" .. step .. params[2] .. " : " .. params[1] .. " >> " .. step .. params[2] .. "()" .. ">" .. params[2] .. " >> " .. params[3] )
      elseif step == "onenter" or step == "OnEnter" then
        self:T( ":::>" .. step .. params[3] .. " : " .. params[1] .. " >> " .. params[2] .. " >> "  .. step .. params[3] .. "()" .. ">" .. params[3] )
      elseif step == "onleave" or step == "OnLeave" then
        self:T( ":::>" .. step .. params[1] .. " : " .. params[1] .. ">" .. step .. params[1] .. "()" .. " >> " .. params[2] .. " >> " .. params[3] )
      else
        self:T( ":::>" .. step .. " : " .. params[1] .. " >> " .. params[2] .. " >> " .. params[3] )
      end
      ]]

      -- Error handler.
      local ErrorHandler = function( errmsg )
        env.info( "Error in FSM handler " .. handler .. ": " .. tostring( errmsg ) )
        if BASE.Debug ~= nil then
          env.info( BASE.Debug.traceback() )
        end
        return errmsg
      end

      -- return self[handler](self, unpack( params ))

      -- Protected call. Parameters built without a count (n) are unpacked by their length.
      local Result, Value = xpcall( function()
        return self[handler]( self, unpack( params, 1, params.n or #params ) )
      end, ErrorHandler )
      return Value
    end

  end

  --- Process an event: check the transition rules, call the handlers and start or return from sub-processes.
  -- @param #FSM self
  -- @param #string EventName Event name.
  -- @param ... Arguments.
  -- @return #boolean False if the transition was cancelled, otherwise nil.
  function FSM._handler( self, EventName, ... )

    local Can, To = self:can( EventName )

    if To == "*" then
      To = self.current
    end

    if Can then

      -- From state.
      local From = self.current

      -- An event whose sub-process is still running is rejected, so a sub-process never runs twice at the same time.
      for _, sub in pairs( self:_gosub( From, EventName ) ) do
        if sub.fsm:_IsSubProcessRunning() then
          self:T( "*** FSM ***    Cancel *** " .. From .. " --> " .. EventName .. " *** sub-process is still running in state " .. tostring( sub.fsm.current ) )
          return false
        end
      end

      -- Parameters. The count keeps nil values in the middle and at the end of the event arguments.
      local Params = { n = 3 + select( "#", ... ), From, EventName, To, ... }

      if self["onleave" .. From] or
         self["OnLeave" .. From] or
         self["onbefore" .. EventName] or
         self["OnBefore" .. EventName] or
         self["onafter" .. EventName] or
         self["OnAfter" .. EventName] or
         self["onenter" .. To] or
         self["OnEnter" .. To] then

        if self:_call_handler( "onbefore", EventName, Params, EventName ) == false then
          self:T( "*** FSM ***    Cancel" .. " *** " .. self.current .. " --> " .. EventName .. " --> " .. To .. " *** onbefore" .. EventName )
          return false
        else
          if self:_call_handler( "OnBefore", EventName, Params, EventName ) == false then
            self:T( "*** FSM ***    Cancel" .. " *** " .. self.current .. " --> " .. EventName .. " --> " .. To .. " *** OnBefore" .. EventName )
            return false
          else
            if self:_call_handler( "onleave", From, Params, EventName ) == false then
              self:T( "*** FSM ***    Cancel" .. " *** " .. self.current .. " --> " .. EventName .. " --> " .. To .. " *** onleave" .. From )
              return false
            else
              if self:_call_handler( "OnLeave", From, Params, EventName ) == false then
                self:T( "*** FSM ***    Cancel" .. " *** " .. self.current .. " --> " .. EventName .. " --> " .. To .. " *** OnLeave" .. From )
                return false
              end
            end
          end
        end

      else

        -- Each transition passes here, so the text is only built for an active trace.
        if self:IsTrace( 1 ) then

          local ClassName = self:GetClassName()

          if ClassName == "FSM" then
            self:T( "*** FSM ***    Transit *** " .. self.current .. " --> " .. EventName .. " --> " .. To )
          end

          if ClassName == "FSM_CONTROLLABLE" then
            self:T( "*** FSM ***    Transit *** " .. self.current .. " --> " .. EventName .. " --> " .. To .. " *** TaskUnit: " .. tostring( self.Controllable and self.Controllable.ControllableName ) .. " *** " )
          end
        end
      end

      -- New current state.
      self.current = To
      if To ~= From then
        self._StateEpoch = self._StateEpoch + 1
      end

      -- An accepted Stop releases the pending events before the after and enter handlers run, so these handlers can schedule new events.
      if EventName == "Stop" and self._ClearSchedulesOnStop then
        self:_ClearSchedules()
      end

      -- An accepted start as sub-process binds this FSM to the waiting parent and releases the pending events of an earlier run.
      -- This happens before the after and enter handlers run, so these handlers can schedule new events.
      local SubStart = self._SubStartPending
      if SubStart and EventName == SubStart.StartEvent then
        self._SubStartPending = nil
        self:_ClearSchedules()
        self._RunID = self._RunID + 1
        self.fsmparent = SubStart.Parent
        self.fsmparentfrom = SubStart.From
        self.fsmparentepoch = SubStart.Epoch
        self.ReturnEvents = SubStart.ReturnEvents
      end

      local execute = true

      local subtable = self:_gosub( From, EventName )

      for _, sub in pairs( subtable ) do

        -- if sub.nextevent then
        --  self:F2( "nextevent = " .. sub.nextevent )
        --  self[sub.nextevent]( self )
        -- end

        self:T( "*** FSM ***    Sub *** " .. sub.StartEvent )

        -- The binding to this parent is applied only if the sub-process accepts its start event.
        sub.fsm._SubStartPending = { StartEvent = sub.StartEvent, Parent = self, From = From, Epoch = self._StateEpoch, ReturnEvents = sub.ReturnEvents }
        sub.fsm[sub.StartEvent]( sub.fsm )
        sub.fsm._SubStartPending = nil

        execute = false
      end

      local fsmparent, Event, ParentFrom, ParentEpoch, RunID = self:_isendstate( To )

      if fsmparent and Event then

        self:T( "*** FSM ***    End *** " .. Event )

        self:_call_handler( "onenter", To, Params, EventName )
        self:_call_handler( "OnEnter", To, Params, EventName )
        self:_call_handler( "onafter", EventName, Params, EventName )
        self:_call_handler( "OnAfter", EventName, Params, EventName )
        self:_call_handler( "onstate", "change", Params, EventName )

        -- The handlers above may have changed the parent, so check the same waiting phase again right before the return.
        -- A new run started by these handlers has its own return.
        if self._RunID == RunID and self:_IsParentWaiting( fsmparent, ParentFrom, ParentEpoch ) then
          fsmparent.current = To
          fsmparent._StateEpoch = fsmparent._StateEpoch + 1
          fsmparent[Event]( fsmparent )
        else
          self:T( "*** FSM ***    No return *** parent changed its state during the end state handlers" )
        end

        execute = false
      end

      if execute then

        self:_call_handler( "onafter", EventName, Params, EventName )
        self:_call_handler( "OnAfter", EventName, Params, EventName )

        self:_call_handler( "onenter", To, Params, EventName )
        self:_call_handler( "OnEnter", To, Params, EventName )

        self:_call_handler( "onstate", "change", Params, EventName )

      end
    else
      self:T( "*** FSM *** NO Transition *** " .. self.current .. " --> " .. EventName .. " -->  ? " )
    end

    return nil
  end

  --- Delayed transition.
  -- @param #FSM self
  -- @param #string EventName Event name.
  -- @return #function Function.
  function FSM:_delayed_transition( EventName )

    return function( self, DelaySeconds, ... )

      -- Debug.
      self:T3( "Delayed Event: " .. EventName )

      -- Event arguments with their count, so nil values in the middle and at the end are kept.
      local Args = { n = select( "#", ... ), ... }

      local CallID = 0
      if DelaySeconds ~= nil then

        if DelaySeconds < 0 then -- Only call the event ONCE!

          DelaySeconds = math.abs( DelaySeconds )

          -- A lock whose schedule was removed, for example by CallScheduler:Clear(), no longer blocks the event.
          local PendingID = self._EventSchedules[EventName]
          if PendingID and not self.CallScheduler:HasSchedule( PendingID ) then
            self._EventSchedules[EventName] = nil
          end

          if not self._EventSchedules[EventName] then

            -- Release the lock when this schedule fires, also when the transition is not possible or has no handler.
            -- A positive delay of the same event must not release it.
            local function DelayedHandler( Fsm, Event, EventArgs )
              if Fsm._EventSchedules[EventName] == CallID then
                Fsm._EventSchedules[EventName] = nil
              end
              return Fsm:_delayed_handler( Event, EventArgs )
            end

            -- Call _handler.
            CallID = self.CallScheduler:Schedule( self, DelayedHandler, { EventName, Args }, DelaySeconds or 1, nil, nil, nil, 4, true )

            -- Set call ID.
            self._EventSchedules[EventName] = CallID

            -- Debug output. Delayed events are frequent, so the text is only formatted for an active trace.
            if self:IsTrace( 2 ) then
              self:T2(string.format("NEGATIVE Event %s delayed by %.3f sec SCHEDULED with CallID=%s", EventName, DelaySeconds, tostring(CallID)))
            end
          else
            if self:IsTrace( 2 ) then
              self:T2(string.format("NEGATIVE Event %s delayed by %.3f sec CANCELLED as we already have such an event in the queue.", EventName, DelaySeconds))
            end
            -- reschedule
          end
        else

          CallID = self.CallScheduler:Schedule( self, self._delayed_handler, { EventName, Args }, DelaySeconds or 1, nil, nil, nil, 4, true )
          
          if self:IsTrace( 2 ) then
            self:T2(string.format("Event %s delayed by %.3f sec SCHEDULED with CallID=%s", EventName, DelaySeconds, tostring(CallID)))
          end
        end
      else
        error( "FSM: An asynchronous event trigger requires a DelaySeconds parameter!!! This can be positive or negative! Sorry, but will not process this." )
      end

      -- Debug.
      --self:T3( { CallID = CallID } )
    end

  end

  --- Handle a delayed event with its packed arguments.
  -- @param #FSM self
  -- @param #string EventName Event name.
  -- @param #table Args Event arguments with their count in field n.
  -- @return #boolean False if the transition was cancelled, otherwise nil.
  function FSM:_delayed_handler( EventName, Args )
    return self._handler( self, EventName, unpack( Args, 1, Args.n ) )
  end

  --- Create transition.
  -- @param #FSM self
  -- @param #string EventName Event name.
  -- @return #function Function.
  function FSM:_create_transition( EventName )
    return function( self, ... )
      return self._handler( self, EventName, ... )
    end
  end
  
  --- Clear scheduled FSM event.
  -- @param #FSM self
  -- @param #string EventName Event name.
  function FSM:_ClearFSMEvent( EventName )
    if self._EventSchedules[EventName] then
      self.CallScheduler:Remove( self._EventSchedules[EventName] )
      self._EventSchedules[EventName]=nil
    end  
  end  

  --- Remove all pending delayed events and their locks.
  -- @param #FSM self
  function FSM:_ClearSchedules()
    self.CallScheduler:Clear()
    self._EventSchedules = {}
  end

  --- Go sub.
  -- @param #FSM self
  -- @param #string ParentFrom Parent from state.
  -- @param #string ParentEvent Parent event name.
  -- @return #table Subs.
  function FSM:_gosub( ParentFrom, ParentEvent )
    local fsmtable = {}
    if self.subs[ParentFrom] and self.subs[ParentFrom][ParentEvent] then
      --self:T3( { ParentFrom, ParentEvent, self.subs[ParentFrom], self.subs[ParentFrom][ParentEvent] } )
      return self.subs[ParentFrom][ParentEvent]
    else
      return {}
    end
  end

  --- Is end state.
  -- @param #FSM self
  -- @param #string Current Current state name.
  -- @return #table FSM parent.
  -- @return #string Event name.
  -- @return #string Parent state that started the sub-process.
  -- @return #number State change count of the parent when the sub-process was started.
  -- @return #number Run ID of the sub-process.
  function FSM:_isendstate( Current )
    local FSMParent = self.fsmparent

    if FSMParent and self.endstates[Current] then
      -- self:T( { state = Current, endstates = self.endstates, endstate = self.endstates[Current] } )
      local Event = self.ReturnEvents[Current]
      -- self:T( { Event } )

      -- Return only while the parent still waits for this sub-process, e.g. not after the parent was stopped or restarted.
      if Event and not self:_IsParentWaiting( FSMParent, self.fsmparentfrom, self.fsmparentepoch ) then
        self:T( "*** FSM ***    No return *** parent left state " .. tostring( self.fsmparentfrom ) .. " and is in state " .. tostring( FSMParent.current ) )
        return nil
      end

      if Event then
        return FSMParent, Event, self.fsmparentfrom, self.fsmparentepoch, self._RunID
      end
    end

    return nil
  end

  --- Check if a parent FSM still waits for a sub-process.
  -- The parent waits while it is still in the state that started the sub-process and has taken no transition out of that state since then.
  -- @param #FSM self
  -- @param #FSM FSMParent The parent FSM.
  -- @param #string ParentFrom Parent state that started the sub-process.
  -- @param #number ParentEpoch State change count of the parent when the sub-process was started.
  -- @return #boolean If true, the parent still waits.
  function FSM:_IsParentWaiting( FSMParent, ParentFrom, ParentEpoch )
    return FSMParent ~= nil and FSMParent.current == ParentFrom and FSMParent._StateEpoch == ParentEpoch
  end

  --- Check if this FSM runs as a sub-process, i.e. it is neither in its start state nor in an end state.
  -- @param #FSM self
  -- @return #boolean If true, the sub-process is still running.
  function FSM:_IsSubProcessRunning()
    return self.current ~= self._StartState and not self.endstates[self.current]
  end

  --- Add to map.
  -- @param #FSM self
  -- @param #table Map Map.
  -- @param #table Event Event table.
  function FSM:_add_to_map( Map, Event )
    self:F3( { Map, Event } )

    if type( Event.From ) == 'string' then
      Map[Event.From] = Event.To
    else
      for _, From in ipairs( Event.From ) do
        Map[From] = Event.To
      end
    end
    
    --self:T3( {  Map, Event } )
  end

  --- Get current state.
  -- @param #FSM self
  -- @return #string Current FSM state.
  function FSM:GetState()
    return self.current
  end

  --- Get current state.
  -- @param #FSM self
  -- @return #string Current FSM state.
  function FSM:GetCurrentState()
    return self.current
  end

  --- Check if FSM is in state.
  -- @param #FSM self
  -- @param #string State State name.
  -- @return #boolean If true, FSM is in this state.
  function FSM:Is( State )
    return self.current == State
  end

  --- Check if FSM is in state. Lower case variant of @{#FSM.Is}().
  -- @param #FSM self
  -- @param #string state State name.
  -- @return #boolean If true, FSM is in this state.
  function FSM:is(state)
    return self.current == state
  end

  --- Check whether a transition rule exists for an event in the current state.
  -- The rule check happens before handlers run or sub-process availability is checked.
  -- @param #FSM self
  -- @param #string e Event name.
  -- @return #boolean If true, FSM can do the event. False if the event is not possible from the current state or not defined.
  -- @return #string Target state from the rule, "*" for a transition that stays in the current state, or nil if no rule applies.
  function FSM:can( e )

    local Event = self.Events[e]

    -- self:F3( { self.current, Event } )

    -- An event without transition rules returns false instead of raising an error.
    local To = Event and ( Event.map[self.current] or Event.map["*"] )

    return To ~= nil, To
  end

  --- Check whether the current state has no transition rule for an event.
  -- @param #FSM self
  -- @param #string e Event name.
  -- @return #boolean True if no rule applies. See @{#FSM.can}() for the rule check.
  function FSM:cannot( e )
    return not self:can( e )
  end

end

do -- FSM_CONTROLLABLE
  
  ---
  -- @type FSM_CONTROLLABLE
  -- @field Wrapper.Controllable#CONTROLLABLE Controllable
  -- @extends Core.Fsm#FSM

  --- Models Finite State Machines for @{Wrapper.Controllable}s, which are @{Wrapper.Group}s, @{Wrapper.Unit}s, @{Wrapper.Client}s.
  --
  -- After self, transition handlers receive Controllable, From, Event, To and the event arguments.
  -- Controllable is nil until an object has been assigned.
  --
  -- The FSM_CONTROLLABLE has a Stop event from any state to the state "Stopped".
  -- When a Stop event is accepted, all pending delayed events of the FSM are released before the OnAfterStop and OnEnterStopped handlers run.
  --
  -- ===
  --
  -- @field #FSM_CONTROLLABLE
  FSM_CONTROLLABLE = {
    ClassName = "FSM_CONTROLLABLE",
  }

  --- Creates a new FSM_CONTROLLABLE object.
  -- @param #FSM_CONTROLLABLE self
  -- @param Wrapper.Controllable#CONTROLLABLE Controllable (Optional) The CONTROLLABLE object that the FSM_CONTROLLABLE governs.
  -- @return #FSM_CONTROLLABLE
  function FSM_CONTROLLABLE:New( Controllable )

    -- Inherits from BASE
    local self = BASE:Inherit( self, FSM:New() ) -- Core.Fsm#FSM_CONTROLLABLE

    if Controllable then
      self:SetControllable( Controllable )
    end

    self:AddTransition( "*", "Stop", "Stopped" )

    -- An accepted Stop releases the pending delayed events, also when OnAfterStop is overridden.
    self._ClearSchedulesOnStop = true

    --- OnBefore Transition Handler for Event Stop.
    -- @function [parent=#FSM_CONTROLLABLE] OnBeforeStop
    -- @param #FSM_CONTROLLABLE self
    -- @param Wrapper.Controllable#CONTROLLABLE Controllable The Controllable Object managed by the FSM.
    -- @param #string From The From State string.
    -- @param #string Event The Event string.
    -- @param #string To The To State string.
    -- @return #boolean Return false to cancel Transition.

    --- Synchronous Event Trigger for Event Stop.
    -- @function [parent=#FSM_CONTROLLABLE] Stop
    -- @param #FSM_CONTROLLABLE self
    -- @param ... Optional arguments passed to the transition handlers.
    -- @return #boolean False if the transition is cancelled, otherwise nil.

    --- Asynchronous Event Trigger for Event Stop.
    -- @function [parent=#FSM_CONTROLLABLE] __Stop
    -- @param #FSM_CONTROLLABLE self
    -- @param #number Delay The delay in seconds. A negative delay allows one pending delayed Stop from a negative-delay call.
    -- @param ... Optional arguments passed to the transition handlers.

    --- OnLeave Transition Handler for State Stopped.
    -- @function [parent=#FSM_CONTROLLABLE] OnLeaveStopped
    -- @param #FSM_CONTROLLABLE self
    -- @param Wrapper.Controllable#CONTROLLABLE Controllable The Controllable Object managed by the FSM.
    -- @param #string From The From State string.
    -- @param #string Event The Event string.
    -- @param #string To The To State string.
    -- @return #boolean Return false to cancel Transition.

    --- OnEnter Transition Handler for State Stopped.
    -- @function [parent=#FSM_CONTROLLABLE] OnEnterStopped
    -- @param #FSM_CONTROLLABLE self
    -- @param Wrapper.Controllable#CONTROLLABLE Controllable The Controllable Object managed by the FSM.
    -- @param #string From The From State string.
    -- @param #string Event The Event string.
    -- @param #string To The To State string.

    return self
  end

  --- OnAfter Transition Handler for Event Stop.
  -- The pending delayed events are already released when the Stop transition is accepted, before this handler runs.
  -- The method is kept so that overriding handlers can still call it.
  -- @function [parent=#FSM_CONTROLLABLE] OnAfterStop
  -- @param #FSM_CONTROLLABLE self
  -- @param Wrapper.Controllable#CONTROLLABLE Controllable The Controllable Object managed by the FSM.
  -- @param #string From The From State string.
  -- @param #string Event The Event string.
  -- @param #string To The To State string.
  function FSM_CONTROLLABLE:OnAfterStop( Controllable, From, Event, To )
  end

  --- Sets the CONTROLLABLE object that the FSM_CONTROLLABLE governs.
  -- @param #FSM_CONTROLLABLE self
  -- @param Wrapper.Controllable#CONTROLLABLE FSMControllable The controllable.
  -- @return #FSM_CONTROLLABLE self
  function FSM_CONTROLLABLE:SetControllable( FSMControllable )
    -- self:F( FSMControllable:GetName() )
    self.Controllable = FSMControllable
    return self
  end

  --- Gets the CONTROLLABLE object that the FSM_CONTROLLABLE governs.
  -- @param #FSM_CONTROLLABLE self
  -- @return Wrapper.Controllable#CONTROLLABLE The controllable, or nil if none is assigned.
  function FSM_CONTROLLABLE:GetControllable()
    return self.Controllable
  end

  function FSM_CONTROLLABLE:_call_handler( step, trigger, params, EventName )

    local handler = step .. trigger

    local ErrorHandler = function( errmsg )

      env.info( "Error in FSM handler " .. handler .. ": " .. tostring( errmsg ) )
      if BASE.Debug ~= nil then
        env.info( BASE.Debug.traceback() )
      end

      return errmsg
    end

    if self[handler] then
      -- The trace text must not require a controllable. Each handler call passes here, so it is only built for an active trace.
      if self:IsTrace( 1 ) then
        self:T( "*** FSM ***    " .. step .. " *** " .. params[1] .. " --> " .. params[2] .. " --> " .. params[3] .. " *** TaskUnit: " .. tostring( self.Controllable and self.Controllable:GetName() ) )
      end
      local Result, Value = xpcall( function()
        return self[handler]( self, self.Controllable, unpack( params, 1, params.n or #params ) )
      end, ErrorHandler )
      return Value
      -- return self[handler]( self, self.Controllable, unpack( params ) )
    end
  end

end

do -- FSM_SET

  --- FSM_SET class
  -- @type FSM_SET
  -- @field Core.Set#SET_BASE FSMSet The Set object that the FSM_SET governs.
  -- @extends Core.Fsm#FSM

  --- Models a workflow involving a @{Core.Set}.
  -- The FSM tracks one state for the workflow and passes the set to its handlers.
  --
  -- After self, transition handlers receive Set, From, Event, To and the event arguments.
  -- Set is nil until a set has been assigned.
  --
  -- ===
  --
  -- @field #FSM_SET FSM_SET
  FSM_SET = {
    ClassName = "FSM_SET",
  }

  --- Creates a new FSM_SET object.
  -- @param #FSM_SET self
  -- @param Core.Set#SET_BASE FSMSet (Optional) The Set object that the FSM_SET governs.
  -- @return #FSM_SET
  function FSM_SET:New( FSMSet )

    -- Inherits from BASE
    self = BASE:Inherit( self, FSM:New() ) -- Core.Fsm#FSM_SET

    if FSMSet then
      self:Set( FSMSet )
    end

    return self
  end

  --- Sets the SET_BASE object that the FSM_SET governs.
  -- @param #FSM_SET self
  -- @param Core.Set#SET_BASE FSMSet The set.
  -- @return #FSM_SET self
  function FSM_SET:Set( FSMSet )
    self:F( FSMSet )

    -- Stored in its own field, so the Set method is not overwritten.
    self.FSMSet = FSMSet

    return self
  end

  --- Gets the SET_BASE object that the FSM_SET governs.
  -- @param #FSM_SET self
  -- @return Core.Set#SET_BASE The set, or nil if none is assigned.
  function FSM_SET:Get()
    return self.FSMSet
  end

  function FSM_SET:_call_handler( step, trigger, params, EventName )
    local handler = step .. trigger
    if self[handler] then
      if self:IsTrace( 1 ) then
        self:T( "*** FSM ***    " .. step .. " *** " .. params[1] .. " --> " .. params[2] .. " --> " .. params[3] )
      end
      return self[handler]( self, self.FSMSet, unpack( params, 1, params.n or #params ) )
    end
  end

end -- FSM_SET

