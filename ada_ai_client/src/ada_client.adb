
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;
with AI_Client;

procedure Ada_Client is
   Agent : constant AI_Client.Client :=
    AI_Client.Create (Model => "llama3.2");
   Prompt : constant String :=
    "Write a 2-line Ada snippet that prints ""Hello, Agent!""" &
    " using Ada.Text_IO.";
   Sys_Prompt : constant String :=
    "You are a concise Ada 2012 programming assistant.";
begin
   --  Send a single user prompt (with optional system instruction)
   --  and print the reply
   New_Line;
   Put_Line ("Agent's reply to chat message:");
   Put_Line (Agent.Chat (Prompt, Sys_Prompt));

exception
   when anError : AI_Client.AI_Error =>
   Put_Line (Standard_Error,
      "AI Error: " & (Exception_Information (anError)));

end Ada_Client;
