
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;
with AI_Client;

procedure Ada_AI_Client is
  Agent : constant AI_Client.Client :=
    AI_Client.Create (Model => "llama3.2");
  Prompt : constant String :=
    "Write a 2-line Ada snippet that prints ""Hello, Agent!""" &
    " using Ada.Text_IO.";
  Sys_Prompt : constant String :=
    "You are a concise Ada 2012 programming assistant.";
begin
  Put_Line
    (Agent.Chat (User_Prompt => Prompt, System_Prompt => Sys_Prompt));

exception
  when anError : AI_Client.AI_Error =>
    Put_Line (Ada.Text_IO.Standard_Error,
      "AI Error: " & (Exception_Information (anError)));

end Ada_AI_Client;
