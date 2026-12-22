
with Ada.Text_IO; use Ada.Text_IO;

with Setup;

procedure Basic_LLM_API is
begin
   Put_Line ("Basic_LLM_API starting.");
   Setup.Setup_Environment;
   Put_Line ("Basic_LLM_API Environment set.");
   
end Basic_LLM_API;