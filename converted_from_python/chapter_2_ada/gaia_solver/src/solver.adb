
--  From Build_AI_Agent_From_Scratch
--  Listing 2.13 Core problem-solving function

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Hashed_Maps;
with Ada.Strings.Unbounded.Hash;

with Gaia_Types; use Gaia_Types;

package Gaia_Solver is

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
   function Get_Provider (Model : Unbounded_String) return Unbounded_String;

   function Acompletion
     (Model        : Unbounded_String;
      System_Msg   : Unbounded_String;
      User_Msg     : Unbounded_String;
      Num_Retries  : Natural := 2) return Completion_Response;

   function Parse_Gaia_Output (Json : Unbounded_String) return Gaia_Output;

   function Solve_Problem
     (Model    : Unbounded_String;
      Question : Unbounded_String) return Gaia_Output;

end Gaia_Solver;

package body Gaia_Solver is

   protected body Provider_Semaphore is

      entry Acquire when Available > 0 is
      begin
         Available := Available - 1;
      end Acquire;

      procedure Release is
      begin
         Available := Available + 1;
      end Release;

   end Provider_Semaphore;

   function Solve_Problem
     (Model    : Unbounded_String;
      Question : Unbounded_String) return Gaia_Output
   is
      Provider : constant Unbounded_String := Get_Provider (Model);
      Sem      : constant Provider_Semaphore_Access :=
                   Semaphore_Maps.Element (Provider_Semaphores, Provider);
      Result   : Gaia_Output;
   begin
      Sem.Acquire;
      begin
         declare
            Response : constant Completion_Response :=
              Acompletion
                (Model       => Model,
                 System_Msg  => To_Unbounded_String (Gaia_Prompt),
                 User_Msg    => Question,
                 Num_Retries => 2);
         begin
            if To_String (Response.Finish_Reason) = "refusal"
              or else not Response.Has_Content
            then
               Result :=
                 (Is_Solvable       => False,
                  Unsolvable_Reason =>
                    To_Unbounded_String
                      ("Model refused to answer (finish_reason: "
                       & To_String (Response.Finish_Reason) & ")"),
                  Final_Answer      => Null_Unbounded_String);
            else
               Result := Parse_Gaia_Output (Response.Content);
            end if;
         end;
      exception
         when others =>
            Sem.Release;
            raise;
      end;
      Sem.Release;
      return Result;

   end Solve_Problem;

end Solver;
