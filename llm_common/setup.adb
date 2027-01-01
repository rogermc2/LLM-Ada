
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Directories; use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

package body Setup is

   function Is_Project_Root (Dir : String) return Boolean;

   --  Equivalent of: next(p for p in
   --  (Path.cwd(), *Path.cwd().parents) if ...)
   function Find_Project_Root return String is
      Current : Unbounded_String := To_Unbounded_String (Current_Directory);
      Found   : Boolean := Is_Project_Root (Current_Directory);
   begin
      while not Found loop
         declare
            Dir : constant String := To_String (Current);
         begin
            Found := Is_Project_Root (Dir);
            if not Found then
               declare
                  Parent : constant String :=      Containing_Directory (Dir);
               begin
                  if Parent = Dir then
                     Put_Line ("Project root not found");
                     raise Ada.Directories.Name_Error;
                  end if;
                  Current := To_Unbounded_String (Parent);
               end;
            end if;
         end;
      end loop;

      return To_String (Current);

   exception
      when anError : others =>
         Put_Line ("Find_Project_Root error: " &
         (Exception_Information (anError)));
      return To_String (Current);

   end Find_Project_Root;

   --  Is_Project_Root is the equivalent of:
   --  (p / "pyproject.toml").is_file() and (p / "scratch_agents").is_dir()
   function Is_Project_Root (Dir : String) return Boolean is
      Toml   : constant String := Compose (Dir, "alire.toml");
      Agents : constant String := Compose (Dir, "scratch_agents");
      Found : Boolean := Exists (Toml);
   begin
      --  Exists returns True if external file represented by Name exists
      --  and False otherwise.
      Found := Found and then Kind (Toml) = Ordinary_File;
      if Found then
         Found := Exists (Agents);
         Found := Found and then Kind (Agents) = Directory;
      end if;

      return Found;

   end Is_Project_Root;

   --  Equivalent of: load_dotenv(PROJECT_ROOT / ".env")
   --  Simple KEY=VALUE parser. Existing variables are not overridden
   --  (matching python-dotenv's default behavior).
   procedure Load_Dotenv (Path : String) is
      use Ada.Strings.Fixed;
      File : File_Type;
   begin
      if Exists (Path) then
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
                        if Key'Length > 0 and then
                         not Ada.Environment_Variables.Exists (Key)
                        then
                           Ada.Environment_Variables.Set (Key, Val);
                        end if;
                     end;
                  end if;
               end if;
            end;
         end loop;
         Close (File);
      else
         Put_Line ("Load_Dotenv path " & Path &
            " doesn't exist.");
      end if;
      Put_Line ("Load_Dotenv path " & Path);

   exception
      when anError : others =>
      Put_Line ("Load_Dotenv error: " &
      (Exception_Information (anError)));
      raise;

   end Load_Dotenv;

   procedure Setup_Environment is
      PROJECT_ROOT : constant String := Find_Project_Root;
   begin
<<<<<<< Updated upstream
      Load_Dotenv (Compose (PROJECT_ROOT, ".env"));
||||||| Stash base
      Load_Dotenv ("/System/Volumes/Data/llm_projects/ai-agent-from-scratch/Ada/llm_common/.env");
      --  Load_Dotenv (Compose (PROJECT_ROOT, ".env"));
=======
      Load_Dotenv (Compose (PROJECT_ROOT, ".env"));

   exception
      when anError : others =>
      Put_Line ("Setup_Environment error: " &
      (Exception_Information (anError)));
      raise;
>>>>>>> Stashed changes

   end Setup_Environment;

end Setup;