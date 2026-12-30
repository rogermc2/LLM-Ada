with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package LLM_Light.Async is

   type Chat_Message is record
      Role    : Unbounded_String;
      Content : Unbounded_String;
   end record;

   type Chat_Message_Array is array (Positive range <>) of Chat_Message;

   type Choice is record
      Index   : Natural := 0;
      Message : Chat_Message;
   end record;

   type Choice_Array is array (Positive range <>) of Choice;

   type Model_Response (Choice_Count : Natural) is record
      Model   : Unbounded_String;
      Choices : Choice_Array (1 .. Choice_Count);
   end record;

   type Completion_Future is private;
   -- type Completion_Future is limited private;

   function Make_Message
     (Role    : String;
      Content : String) return Chat_Message;

   function Acompletion
     (Model       : String;
      Messages    : Chat_Message_Array;
      Endpoint    : String  := "https://openai.com";
      Max_Retries : Natural := 2) return Completion_Future;

   function Is_Done (Item : Completion_Future) return Boolean;
   function Await (Item : in out Completion_Future) return Model_Response;
   procedure Free (Item : in out Completion_Future);
   function Read_Reply (Job : in out Completion_Future)
      return Unbounded_String;

private

   type Shared_State;
   type Shared_State_Access is access Shared_State;
   type Worker_Task;
   type Worker_Access is access Worker_Task;

   type Completion_Future is record
      State  : Shared_State_Access := null;
      Worker : Worker_Access       := null;
   end record;

end LLM_Light.Async;
