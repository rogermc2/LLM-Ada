
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

with Core_Solver;

procedure Solver is
    Model    : Unbounded_String;
    Question : Unbounded_String;
    Result   : Core_Solver.Gaia_Output;
begin
    Put_Line ("Solver starting.");
    Result := Core_Solver.Solve_Problem (Model, Question);

end Solver;