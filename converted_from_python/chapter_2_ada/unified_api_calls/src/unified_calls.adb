
with Ada.Strings.Unbounded;  use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

procedure Unified_Calls is

   type Message is record
      Role    : Unbounded_String;
      Content : Unbounded_String;
   end record;

   type Message_Array is array (Positive range <>) of Message;

   --  Stub for the LiteLLM-style completion call.
   --  Replace the body with a real HTTP/API client implementation.
   function Completion
     (Model    : String;
      Messages : Message_Array) return String is
   begin
      Put_Line ("Calling model: " & Model);
      if Messages'Length > 0 then
         Put_Line ("Number of messages: " & Integer'Image (Messages'Length));
         Put_Line ("Message 1: " & To_String (Messages (1).Role) & " says " &
          To_String (Messages (1).Content));
         New_Line;
      end if;

      return "";

   end Completion;

   Response : Unbounded_String;

begin
   Response := To_Unbounded_String
     (Completion (Model    => "gpt-5-mini",
         Messages => (1 => (Role => To_Unbounded_String ("user"),
           Content => To_Unbounded_String ("Hello!")))));
   if To_String (Response) /= "" then
      Put_Line ("gpt-5-mini Response: " & To_String (Response));
   end if;

   Response := To_Unbounded_String
     (Completion (Model    => "claude-sonnet-4-5",
         Messages => (1 => (Role    => To_Unbounded_String ("user"),
                            Content => To_Unbounded_String ("Hello!")))));
   if To_String (Response) /= "" then
      Put_Line ("claude-sonnet-4-5 Response: " & To_String (Response));
   end if;

end Unified_Calls;