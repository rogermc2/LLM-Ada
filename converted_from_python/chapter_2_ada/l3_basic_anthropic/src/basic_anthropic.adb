
with Ada.Text_IO; use Ada.Text_IO;

with Basic_Anthropic_Call;
with Setup;

procedure Basic_Anthropic is
begin
  Put_Line ("Basic_Anthropic starting.");
  Setup.Setup_Environment;
  Put_Line ("Basic_Anthropic Environment set.");
  Basic_Anthropic_Call.Chat_Completion;

end Basic_Anthropic;
