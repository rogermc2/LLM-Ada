
with Ada.Text_IO; use Ada.Text_IO;

with Basic_Openai_Call;
with Setup;

procedure Basic_Call is
   Model : constant String := "gpt-5-mini";
begin
   Put_Line ("Basic_Call starting.");
   Setup.Setup_Environment;
   Put_Line ("Basic_Call Environment set.");
   Basic_Openai_Call.Openai_Call (Model);

end Basic_Call;
