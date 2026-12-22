
with Ada.Text_IO; use Ada.Text_IO;

with Basic_Openai_Call;
with Setup;

procedure Basic_LLM_API is
begin
   Put_Line ("Basic_LLM_API starting.");
   Setup.Setup_Environment;
   Put_Line ("Basic_LLM_API Environment set.");
   Basic_Openai_Call.Chat_Completion;

end Basic_LLM_API;