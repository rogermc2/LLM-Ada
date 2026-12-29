--  From Build_AI_Agent_From_Scratch
--  Listing 2.13 Core problem-solving function

with GAIA_Support; use GAIA_Support;
with LLM_Light.Async; use LLM_Light.Async;

package body Core_Solver is

   function Get_Response (theModel : Unbounded_String; Prompt : String)
      return String is
      Choice_Count : constant Natural := 2;
      Msgs         : Chat_Message_Array (1 .. 2);
      Future       : Completion_Future;
      Resp         : Model_Response (Choice_Count);
   begin
      Msgs (1) := Make_Message (Role => "user", Content => Prompt);
      Future := Acompletion (Model => To_String (theModel), Messages => Msgs);
      --  Future := Acompletion (Model => "gpt-5-mini", Messages => Msgs);
      Resp   := Await (Future.all);
      Free (Future);

      return To_String (Resp.Choices.First_Element.Message.Content);

   exception
      when others =>
         if Future /= null then
            Free (Future);
         end if;
         raise;

   end Get_Response;

   function Parse_Gaia_Output (Json : Unbounded_String) return Gaia_Output is
      Result : Gaia_Output;
   begin
      return Result;

   end Parse_Gaia_Output;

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
     (theModel : Unbounded_String;
      Question : Unbounded_String) return Gaia_Output
   is
      Model_String : constant String := To_String (theModel);
      Provider     : constant Unbounded_String := Get_Provider (theModel);
      Sem          : constant Provider_Semaphore_Access :=
                        Semaphore_Maps.Element (Provider_Semaphores, Provider);
      Message_1    : constant Chat_Message :=
       (User, To_Unbounded_String (Gaia_Prompt),
        To_Unbounded_String ("System_Msg"));
      --  Message_2    : constant LLM_Light_Async.Chat_Message :=
      --  (User, Question, To_Unbounded_String ("User_Msg"));
      theMessages  : Message_Vectors.Vector;
      Result       : Gaia_Output;
   begin
      theMessages.Append (Message_1);
      theMessages.Append (User_Message (To_String (Question)));
      Sem.Acquire;
      begin
         declare
            Response : Completion_Future_Access;
            --  System_Msg => To_Unbounded_String (Gaia_Prompt),
            --  User_Msg   => Question, Num_Retries => 2);
         begin
            Response := Acompletion (Model => Model_String,
               Messages => theMessages, Num_Retries => 2);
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
