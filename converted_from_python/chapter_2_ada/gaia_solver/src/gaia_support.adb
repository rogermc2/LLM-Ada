
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants; use Ada.Strings.Maps.Constants;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

package body GAIA_Support is

   --  import asyncio -> Ada tasks: Each Ada task runs concurrently on its
   --  own thread of control so you run multiple LLM calls in parallel by
   --  spawning tasks (or a worker task pool) instead of awaiting coroutines
   --  on an event loop.
   --  litellm.acompletion(...) -> OpenAI-compatible JSON request:
   --  Because LiteLLM, Ollama, OpenAI and most gateways share the same
   --  /v1/chat/completions JSON schema (model, messages and choices[0].
   --  message.content), one thin Ada wrapper works across providers just by
   --   switching the URL, API key, and model string.

--  procedure Async_LLM_Demo is

   -- Replace this body with your libcurl POST (CURLOPT_URL,
   -- CURLOPT_HTTPHEADER for Authorization + Content-Type,
   -- CURLOPT_POSTFIELDS, and CURLOPT_WRITEFUNCTION).
   function Http_Post_JSON (URL : String; API_Key : String; Body : String)
   return String is
      pragma Unreferenced (URL, API_Key, Body);
   begin
      return "{""choices"":[{""message"":{""content"":""stub reply""}}]}";
   end Http_Post_JSON;

   -- function ACompletion (Cfg : Request_Config) return String is
   --    Payload  : constant JSON_Value := Create_Object;
   --    Messages : JSON_Array := Empty_Array;
   --    Msg      : constant JSON_Value := Create_Object;
   function ACompletion (Payload : JSON_Value; Messages : JSON_Array;
         Msg : JSON_Value) return String is
   begin
      Set_Field (Msg, "role", "user");
      Set_Field (Msg, "content", To_String (Cfg.Prompt));
      Append (Messages, Msg);

      Set_Field (Payload, "model", To_String (Cfg.Model));
      Set_Field (Payload, "messages", Messages);

      declare
         Raw      : constant String :=
           Http_Post_JSON
             (URL     => To_String (Cfg.Endpoint),
              API_Key => To_String (Cfg.API_Key),
              Body    => Write (Payload));
         Parsed   : constant JSON_Value := Read (Raw);
         Choices  : constant JSON_Array := Get (Parsed, "choices");
         First    : constant JSON_Value := Get (Choices, 1);
         Reply    : constant JSON_Value := Get (First, "message");
      begin
         return Get (Reply, "content");
      end;

   end ACompletion;

   task type Completion_Task is
      entry Start (Cfg : Request_Config);
      entry Await (Text : out Unbounded_String);
   end Completion_Task;

   task body Completion_Task is
      Local_Cfg : Request_Config;
      Result    : Unbounded_String;
   begin
      accept Start (Cfg : Request_Config) do
         Local_Cfg := Cfg;
      end Start;

      Result := To_Unbounded_String (ACompletion (Local_Cfg));

      accept Await (Text : out Unbounded_String) do
         Text := Result;
      end Await;
   end Completion_Task;

--    T1, T2 : Completion_Task;
--    R1, R2 : Unbounded_String;
-- begin
--    T1.Start
--      ((Endpoint => To_Unbounded_String ("http://localhost:4000/v1/chat/completions"),
--        API_Key  => To_Unbounded_String ("sk-local"),
--        Model    => To_Unbounded_String ("gpt-4o-mini"),
--        Prompt   => To_Unbounded_String ("Explain Ada rendezvous in one sentence.")));

--    T2.Start
--      ((Endpoint => To_Unbounded_String ("http://localhost:11434/v1/chat/completions"),
--        API_Key  => To_Unbounded_String (""),
--        Model    => To_Unbounded_String ("llama3.2"),
--        Prompt   => To_Unbounded_String ("Explain Ada tasks in one sentence.")));

--    T1.Await (R1);
--    T2.Await (R2);

--    Put_Line ("Model 1: " & To_String (R1));
--    Put_Line ("Model 2: " & To_String (R2));
-- end Async_LLM_Demo;

   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record is
      Result : Result_Record;
   begin
      return Result;

   end Evaluate_Gaia_Single;

   function Get_Provider (Model : Unbounded_String) return Unbounded_String is
      Pos : constant Natural :=
         Index (Source => To_String (Model), Set => Letter_Set);
   begin
      if Unbounded_Slice (Model, Pos, Pos + 9) = "anthropic/" then
         return To_Unbounded_String ("anthropic");
      else
         return To_Unbounded_String ("openai");
      end if;

   end Get_Provider;

end GAIA_Support;