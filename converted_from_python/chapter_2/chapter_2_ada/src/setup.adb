with Ada.Text_IO; use Ada.Text_IO;
with Ada.Directories; use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body Setup is

   function Is_Project_Root (Dir : String) return Boolean;

   --  Equivalent of: next(p for p in
   --  (Path.cwd(), *Path.cwd().parents) if ...)
   function Find_Project_Root return String is
      Current : Unbounded_String := To_Unbounded_String (Current_Directory);
   begin
      loop
         declare
            Dir : constant String :=
               To_String (Current);
         begin
            if Is_Project_Root (Dir) then
               return Dir;
            end if;

            declare
               Parent : constant String := Containing_Directory (Dir);
            begin
               if Parent = Dir then
                  Put_Line ("Project root not found");
                  raise Ada.Directories.Name_Error;
               end if;
               Current := To_Unbounded_String (Parent);
            end;
         end;
      end loop;
   end Find_Project_Root;

   --  Is_Project_Root is the equivalent of:
   --  (p / "pyproject.toml").is_file() and (p / "scratch_agents").is_dir()
   function Is_Project_Root (Dir : String) return Boolean is
      Toml   : constant String := Compose (Dir, "pyproject.toml");
      Agents : constant String := Compose (Dir, "scratch_agents");
   begin
      return Exists (Toml)
      and then Kind (Toml) = Ordinary_File
      and then Exists (Agents)
      and then Kind (Agents) = Directory;

   end Is_Project_Root;

   --  Equivalent of: load_dotenv(PROJECT_ROOT / ".env")
   --  Simple KEY=VALUE parser. Existing variables are not overridden
   --  (matching python-dotenv's default behavior).
   procedure Load_Dotenv (Path : String) is
      use Ada.Strings.Fixed;
      File : File_Type;
   begin
      Put_Line ("Load_Dotenv entered.");
      if not Exists (Path) then
         Put_Line ("Load_Dotenv path " & Path &
            " doesn't exist.");
         return;
      end if;

      Open (File, In_File, Path);
      while not End_Of_File (File) loop
         declare
            Line   : constant String :=
               Trim (Get_Line (File), Ada.Strings.Both);
            Eq_Pos : Natural;
         begin
            if Line'Length > 0 and then Line (Line'First) /= '#' then
               Eq_Pos := Index (Line, "=");
               if Eq_Pos > 0 then
                  declare
                     Key : constant String :=
                        Trim (Line (Line'First .. Eq_Pos - 1),
                        Ada.Strings.Both);
                     Raw : constant String :=
                     Trim (Line (Eq_Pos + 1 .. Line'Last),
                        Ada.Strings.Both);
                     Val : constant String :=
                     (if Raw'Length >= 2
                        and then
                           (Raw (Raw'First) = '"' or else
                           Raw (Raw'First) = ''')
                        and then Raw (Raw'Last) = Raw (Raw'First)
                        then Raw (Raw'First + 1 .. Raw'Last - 1)
                        else Raw);
                  begin
                     if Key'Length > 0
                     and then not Ada.Environment_Variables.Exists (Key)
                     then
                        Ada.Environment_Variables.Set (Key, Val);
                     end if;
                  end;
               end if;
            end if;
         end;
      end loop;
      Close (File);

      Put_Line ("Load_Dotenv done.");
      Flush;

   end Load_Dotenv;

   procedure Setup_Environment is
      PROJECT_ROOT : constant String := Find_Project_Root;

      --  Note: Python's sys.path manipulation has no direct Ada equivalent.
      --  Ada resolves units at compile time, so ensure the project's source
      --  directories are included through the GNAT project file or -I flags.

      --  Note: %load_ext autoreload / %autoreload 2 are IPython/Jupyter magics
      --  with no Ada equivalent; they are omitted
      --  (Ada code is compiled, not reloaded).
   begin
      Put_Line ("Project root: " & PROJECT_ROOT);
      Load_Dotenv (Compose (PROJECT_ROOT, ".env"));
      Put_Line (".env loaded.");

   end Setup_Environment;

end Setup;