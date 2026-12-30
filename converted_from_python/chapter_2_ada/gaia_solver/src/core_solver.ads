
--  From Build_AI_Agent_From_Scratch
--  Listing 2.13 Core problem-solving function

with Ada.Containers.Hashed_Maps;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.Unbounded.Hash;

with LLM_Light; use LLM_Light;

package Core_Solver is

   --  Structured output (GaiaOutput)
   type Gaia_Output is record
      Is_Solvable       : Boolean := False;
      Unsolvable_Reason : Unbounded_String;
      Final_Answer      : Unbounded_String;
   end record;

   --  Minimal stand-in for an LLM completion response
   type Completion_Response is record
      Finish_Reason : Unbounded_String;
      Content       : Unbounded_String;
      Has_Content   : Boolean := False;   --  False when content is None
   end record;

   --  Concurrency limiter (replaces asyncio.Semaphore)
   protected type Provider_Semaphore (Max : Positive) is
      entry Acquire;
      procedure Release;
   private
      Available : Natural := Max;
   end Provider_Semaphore;

   type Provider_Semaphore_Access is access all Provider_Semaphore;

   package Semaphore_Maps is new Ada.Containers.Hashed_Maps
     (Key_Type        => Unbounded_String,
      Element_Type    => Provider_Semaphore_Access,
      Hash            => Ada.Strings.Unbounded.Hash,
      Equivalent_Keys => "=");

   Provider_Semaphores : Semaphore_Maps.Map;

   Gaia_Prompt : constant String := "...";  --  supply the system prompt here

   --  External helpers assumed to exist elsewhere
   --  function Get_Provider (Model : Unbounded_String)
   --  return Unbounded_String;
   --  function Acompletion (Model, System_Msg, User_Msg : Unbounded_String;
   --    Num_Retries  : Natural := 2) return Completion_Response;
   function Get_Response
      (theModel : Unbounded_String; Prompt : String) return String;
   function Parse_Gaia_Output (Json : Unbounded_String) return Gaia_Output;
   function Solve_Problem
     (theModel : Unbounded_String;
      Question : Unbounded_String) return Gaia_Output;

end Core_Solver;
