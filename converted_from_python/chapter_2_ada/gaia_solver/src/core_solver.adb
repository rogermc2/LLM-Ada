--  From Build_AI_Agent_From_Scratch
--  Listing 2.13 Core problem-solving function

with GAIA_Support; use GAIA_Support;

package body Core_Solver is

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
         Endpoint : Unbounded_String;
         API_Key  : Unbounded_String;
         Model    : Unbounded_String;
         Prompt   : Unbounded_String;
            Config : constant Request_Config := (Endpoint, API_Key, Model, Prompt);
            Response : constant Completion_Response :=
              Acompletion (Config);
            --   Acompletion (Model => Model,
            --   System_Msg => To_Unbounded_String (Gaia_Prompt),
            --   User_Msg   => Question, Num_Retries => 2);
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

end Core_Solver;
