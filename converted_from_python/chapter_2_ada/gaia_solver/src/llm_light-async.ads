
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package LLM_Light.Async is

   type Completion_Future is tagged limited private;

   function Acompletion
     (Model       : String;
      Messages    : Message_Vectors.Vector;
      Endpoint    : String  := "http://localhost:11434/v1/chat/completions";
      API_Key     : String  := "";
      Temperature : Float   := 0.7;
      Max_Tokens  : Integer := 0) return Completion_Future;
   function Is_Done (Future : Completion_Future) return Boolean;
   function Await (Future : Completion_Future) return String;

private

   protected type Result_Box is
      procedure Set_Reply (Text : String);
      procedure Set_Error (Msg : String);
      function Ready return Boolean;
      entry Get
        (Text   : out Unbounded_String;
         Err    : out Unbounded_String;
         Failed : out Boolean);
   private
      Done      : Boolean          := False;
      Has_Error : Boolean          := False;
      Reply     : Unbounded_String := Null_Unbounded_String;
      Error_Msg : Unbounded_String := Null_Unbounded_String;
   end Result_Box;

   type Result_Box_Access is access all Result_Box;

   task type Worker is
      entry Launch
        (Box         : Result_Box_Access;
         Model       : Unbounded_String;
         Messages    : Message_Vectors.Vector;
         Endpoint    : Unbounded_String;
         API_Key     : Unbounded_String;
         Temperature : Float;
         Max_Tokens  : Integer);
   end Worker;

   type Worker_Access is access Worker;

   type Completion_Future is tagged limited record
      Box    : Result_Box_Access := new Result_Box;
      Runner : Worker_Access     := null;
   end record;

end LLM_Light.Async;

end LLM_Light.Async;