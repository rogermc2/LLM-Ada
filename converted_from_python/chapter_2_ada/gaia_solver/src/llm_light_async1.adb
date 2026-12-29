with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Ada.Unchecked_Deallocation;
with GNAT.OS_Lib;
with GNATCOLL.JSON;

package body LLM_Light_Async is

   use GNATCOLL.JSON;

   Default_Endpoint : constant String :=
     "https://openai.com";

   type Request_Config is record
      Target            : Completion_Future_Access;
      Model             : Unbounded_String;
      Messages          : Message_Vectors.Vector;
      API_Key           : Unbounded_String;
      API_Base          : Unbounded_String;
      Temperature       : Float    := -1.0;
      Top_P             : Float    := -1.0;
      N                 : Positive := 1;
      Stream            : Boolean  := False;
      Stop              : Unbounded_String;
      Max_Tokens        : Natural  := 0;
      Presence_Penalty  : Float    := 0.0;
      Frequency_Penalty : Float    := 0.0;
      Timeout           : Float    := -1.0;
      Num_Retries       : Natural  := 0;
   end record;

   type Request_Config_Access is access all Request_Config;

   procedure Free_Config is new Ada.Unchecked_Deallocation
     (Object => Request_Config,
      Name   => Request_Config_Access);

   procedure Free_Future is new Ada.Unchecked_Deallocation
     (Object => Completion_Future,
      Name   => Completion_Future_Access);

   function Role_To_String (Role : Message_Role) return String is
   begin
      case Role is
         when System        => return "system";
         when User          => return "user";
         when Assistant     => return "assistant";
         when Function_Role => return "function";
      end case;
   end Role_To_String;

   function String_To_Role (Name : String) return Message_Role is
   begin
      if Name = "system" then
         return System;
      elsif Name = "assistant" then
         return Assistant;
      elsif Name = "function" then
         return Function_Role;
      else
         return User;
      end if;
   end String_To_Role;

   function User_Message (Content : String) return Chat_Message is
   begin
      return
        (Role    => User,
         Content => To_Unbounded_String (Content),
         Name    => Null_Unbounded_String);
   end User_Message;

   function Resolve_API_Key (Explicit_Key : String) return String is
   begin
      if Explicit_Key /= "" then
         return Explicit_Key;
      elsif Ada.Environment_Variables.Exists ("OPENAI_API_KEY") then
         return Ada.Environment_Variables.Value ("OPENAI_API_KEY");
      else
         return "";
      end if;
   end Resolve_API_Key;

   function Resolve_Endpoint (API_Base : String) return String is
   begin
      if API_Base = "" then
         return Default_Endpoint;
      elsif API_Base (API_Base'Last) = '/' then
         return API_Base & "chat/completions";
      else
         return API_Base & "/chat/completions";
      end if;
   end Resolve_Endpoint;

   function Build_Payload (Cfg : Request_Config) return String is
      Root     : constant JSON_Value := Create_Object;
      Msg_Arr  : JSON_Array := Empty_Array;
      Item_Obj : JSON_Value;
   begin
      Root.Set_Field ("model", To_String (Cfg.Model));

      for M of Cfg.Messages loop
         Item_Obj := Create_Object;
         Item_Obj.Set_Field ("role", Role_To_String (M.Role));
         Item_Obj.Set_Field ("content", To_String (M.Content));
         if Length (M.Name) > 0 then
            Item_Obj.Set_Field ("name", To_String (M.Name));
         end if;
         Append (Msg_Arr, Item_Obj);
      end loop;
      Root.Set_Field ("messages", Msg_Arr);

      if Cfg.Temperature >= 0.0 then
         Root.Set_Field ("temperature", Cfg.Temperature);
      end if;

      if Cfg.Top_P >= 0.0 then
         Root.Set_Field ("top_p", Cfg.Top_P);
      end if;

      if Cfg.N /= 1 then
         Root.Set_Field ("n", Cfg.N);
      end if;

      if Cfg.Stream then
         Root.Set_Field ("stream", True);
      end if;

      if Length (Cfg.Stop) > 0 then
         Root.Set_Field ("stop", To_String (Cfg.Stop));
      end if;

      if Cfg.Max_Tokens > 0 then
         Root.Set_Field ("max_tokens", Cfg.Max_Tokens);
      end if;

      if Cfg.Presence_Penalty /= 0.0 then
         Root.Set_Field ("presence_penalty", Cfg.Presence_Penalty);
      end if;

      if Cfg.Frequency_Penalty /= 0.0 then
         Root.Set_Field ("frequency_penalty", Cfg.Frequency_Penalty);
      end if;

      return Root.Write;
   end Build_Payload;

   function Read_File (Path : String) return String is
      File   : Ada.Text_IO.File_Type;
      Buffer : Unbounded_String;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         Append (Buffer, Ada.Text_IO.Get_Line (File));
         if not Ada.Text_IO.End_Of_File (File) then
            Append (Buffer, ASCII.LF);
         end if;
      end loop;
      Ada.Text_IO.Close (File);
      return To_String (Buffer);
   exception
      when others =>
         if Ada.Text_IO.Is_Open (File) then
            Ada.Text_IO.Close (File);
         end if;
         raise;
   end Read_File;

   procedure Write_File (Path : String; Content : String) is
      File : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Create (File, Ada.Text_IO.Out_File, Path);
      Ada.Text_IO.Put (File, Content);
      Ada.Text_IO.Close (File);
   end Write_File;

   procedure Delete_If_Exists (Path : String) is
   begin
      if Ada.Directories.Exists (Path) then
         Ada.Directories.Delete_File (Path);
      end if;
   end Delete_If_Exists;

   function Parse_Response (Raw_JSON : String) return Model_Response is
      Root     : constant JSON_Value := Read (Raw_JSON);
      Result   : Model_Response;
      Choices  : JSON_Array;
      Entry_V  : JSON_Value;
      Msg_V    : JSON_Value;
      Parsed_C : Choice;
   begin
      if Root.Has_Field ("error") then
         declare
            Err_V : constant JSON_Value := Root.Get ("error");
         begin
            if Err_V.Kind = JSON_Object_Type
              and then Err_V.Has_Field ("message")
            then
               raise Program_Error with String'(Err_V.Get ("message"));
            else
               raise Program_Error with "API returned an error payload";
            end if;
         end;
      end if;

      if Root.Has_Field ("id") then
         Result.Id := To_Unbounded_String (String'(Root.Get ("id")));
      end if;

      if Root.Has_Field ("model") then
         Result.Model := To_Unbounded_String (String'(Root.Get ("model")));
      end if;

      if Root.Has_Field ("created") then
         Result.Created := Root.Get ("created");
      end if;

      if Root.Has_Field ("choices") then
         Choices := Root.Get ("choices");
         for I in 1 .. Length (Choices) loop
            Entry_V  := Get (Choices, I);
            Parsed_C := (others => <>);

            if Entry_V.Has_Field ("index") then
               Parsed_C.Index := Entry_V.Get ("index");
            end if;

            if Entry_V.Has_Field ("finish_reason")
              and then Entry_V.Get ("finish_reason").Kind = JSON_String_Type
            then
               Parsed_C.Finish_Reason :=
                 To_Unbounded_String
                   (String'(Entry_V.Get ("finish_reason")));
            end if;

            if Entry_V.Has_Field ("message") then
               Msg_V := Entry_V.Get ("message");
               if Msg_V.Has_Field ("role") then
                  Parsed_C.Message.Role :=
                    String_To_Role (String'(Msg_V.Get ("role")));
               end if;
               if Msg_V.Has_Field ("content")
                 and then Msg_V.Get ("content").Kind = JSON_String_Type
               then
                  Parsed_C.Message.Content :=
                    To_Unbounded_String (String'(Msg_V.Get ("content")));
               end if;
               if Msg_V.Has_Field ("name")
                 and then Msg_V.Get ("name").Kind = JSON_String_Type
               then
                  Parsed_C.Message.Name :=
                    To_Unbounded_String (String'(Msg_V.Get ("name")));
               end if;
            end if;

            Result.Choices.Append (Parsed_C);
         end loop;
      end if;

      return Result;
   end Parse_Response;

   function Execute_HTTP (Cfg : Request_Config) return String is
      Curl_Path : GNAT.OS_Lib.String_Access :=
        GNAT.OS_Lib.Locate_Exec_On_Path ("curl");
      Req_FD    : GNAT.OS_Lib.File_Descriptor;
      Resp_FD   : GNAT.OS_Lib.File_Descriptor;
      Req_Name  : GNAT.OS_Lib.Temp_File_Name;
      Resp_Name : GNAT.OS_Lib.Temp_File_Name;
      Key       : constant String := Resolve_API_Key (To_String (Cfg.API_Key));
      Endpoint  : constant String :=
        Resolve_Endpoint (To_String (Cfg.API_Base));
      Auth_Hdr  : constant String := "Authorization: Bearer " & Key;
      Data_Arg  : String_Access;
      Args      : GNAT.OS_Lib.Argument_List (1 .. 14);
      Last_Arg  : Natural := 0;
      Success   : Boolean := False;

      procedure Push (Item : String) is
      begin
         Last_Arg := Last_Arg + 1;
         Args (Last_Arg) := new String'(Item);
      end Push;

      procedure Cleanup is
      begin
         for I in 1 .. Last_Arg loop
            GNAT.OS_Lib.Free (Args (I));
         end loop;
         GNAT.OS_Lib.Free (Curl_Path);
         Delete_If_Exists (Req_Name);
         Delete_If_Exists (Resp_Name);
      end Cleanup;
   begin
      if Curl_Path = null then
         raise Program_Error with "curl executable not found on PATH";
      end if;

      GNAT.OS_Lib.Create_Temp_File (Req_FD, Req_Name);
      GNAT.OS_Lib.Close (Req_FD);
      GNAT.OS_Lib.Create_Temp_File (Resp_FD, Resp_Name);
      GNAT.OS_Lib.Close (Resp_FD);

      Write_File (Req_Name, Build_Payload (Cfg));

      Push ("-sS");
      Push ("--fail-with-body");
      Push ("-X");
      Push ("POST");
      Push ("-H");
      Push ("Content-Type: application/json");
      if Key /= "" then
         Push ("-H");
         Push (Auth_Hdr);
      end if;
      if Cfg.Timeout > 0.0 then
         Push ("--max-time");
         Push (Ada.Strings.Fixed.Trim
                 (Integer'Image (Integer'Max (1, Integer (Cfg.Timeout))),
                  Ada.Strings.Both));
      end if;
      Push ("--data-binary");
      Push ("@" & Req_Name);
      Push ("-o");
      Push (Resp_Name);

      for Attempt in 0 .. Cfg.Num_Retries loop
         declare
            Full_Args : GNAT.OS_Lib.Argument_List (1 .. Last_Arg + 1);
         begin
            Full_Args (1 .. Last_Arg) := Args (1 .. Last_Arg);
            Full_Args (Last_Arg + 1)  := new String'(Endpoint);
            GNAT.OS_Lib.Spawn (Curl_Path.all, Full_Args, Success);
            GNAT.OS_Lib.Free (Full_Args (Last_Arg + 1));
         end;

         exit when Success;
         if Attempt < Cfg.Num_Retries then
            delay Duration (2 ** Attempt) * 0.25;
         end if;
      end loop;

      declare
         Body_Text : constant String :=
           (if Ada.Directories.Exists (Resp_Name)
            then Read_File (Resp_Name)
            else "");
      begin
         Cleanup;
         if not Success then
            if Body_Text /= "" then
               raise Program_Error with Body_Text;
            else
               raise Program_Error with "HTTP request failed";
            end if;
         end if;
         return Body_Text;
      end;
   exception
      when others =>
         Cleanup;
         raise;
   end Execute_HTTP;

   protected body Result_Box is

      procedure Set_Result (Value : Model_Response) is
      begin
         Response := Value;
         Failed   := False;
         Finished := True;
      end Set_Result;

      procedure Set_Error (Occur : Ada.Exceptions.Exception_Occurrence) is
      begin
         Saved_Id := Ada.Exceptions.Exception_Identity (Occur);
         Message  :=
           To_Unbounded_String (Ada.Exceptions.Exception_Message (Occur));
         Failed   := True;
         Finished := True;
      end Set_Error;

      function Done return Boolean is
      begin
         return Finished;
      end Done;

      entry Wait
        (Value   : out Model_Response;
         Has_Err : out Boolean;
         Err_Id  : out Ada.Exceptions.Exception_Id;
         Err_Msg : out Unbounded_String) when Finished
      is
      begin
         Value   := Response;
         Has_Err := Failed;
         Err_Id  := Saved_Id;
         Err_Msg := Message;
      end Wait;

   end Result_Box;

   task type Worker_Task is
      entry Start (Cfg : Request_Config_Access);
   end Worker_Task;

   type Worker_Access is access Worker_Task;

   task body Worker_Task is
      Local_Cfg : Request_Config_Access;
   begin
      accept Start (Cfg : Request_Config_Access) do
         Local_Cfg := Cfg;
      end Start;

      begin
         declare
            Raw  : constant String         := Execute_HTTP (Local_Cfg.all);
            Resp : constant Model_Response := Parse_Response (Raw);
         begin
            Local_Cfg.Target.State.Set_Result (Resp);
         end;
      exception
         when E : others =>
            Local_Cfg.Target.State.Set_Error (E);
      end;

      Free_Config (Local_Cfg);
   end Worker_Task;

   function Acompletion
     (Model             : String;
      Messages          : Message_Vectors.Vector;
      API_Key           : String   := "";
      API_Base          : String   := "";
      Temperature       : Float    := -1.0;
      Top_P             : Float    := -1.0;
      N                 : Positive := 1;
      Stream            : Boolean  := False;
      Stop              : String   := "";
      Max_Tokens        : Natural  := 0;
      Presence_Penalty  : Float    := 0.0;
      Frequency_Penalty : Float    := 0.0;
      Timeout           : Float    := -1.0;
      Num_Retries       : Natural  := 0) return Completion_Future_Access
   is
      Future : constant Completion_Future_Access := new Completion_Future;
      Cfg    : constant Request_Config_Access    := new Request_Config;
      Worker : constant Worker_Access            := new Worker_Task;
   begin
      Future.Streaming := Stream;

      Cfg.all :=
        (Target            => Future,
         Model             => To_Unbounded_String (Model),
         Messages          => Messages,
         API_Key           => To_Unbounded_String (API_Key),
         API_Base          => To_Unbounded_String (API_Base),
         Temperature       => Temperature,
         Top_P             => Top_P,
         N                 => N,
         Stream            => Stream,
         Stop              => To_Unbounded_String (Stop),
         Max_Tokens        => Max_Tokens,
         Presence_Penalty  => Presence_Penalty,
         Frequency_Penalty => Frequency_Penalty,
         Timeout           => Timeout,
         Num_Retries       => Num_Retries);

      Worker.Start (Cfg);
      return Future;
   end Acompletion;

   function Is_Done (Self : Completion_Future) return Boolean is
   begin
      return Self.State.Done;
   end Is_Done;

   function Await (Self : in out Completion_Future) return Model_Response is
      Result  : Model_Response;
      Has_Err : Boolean;
      Err_Id  : Ada.Exceptions.Exception_Id;
      Err_Msg : Unbounded_String;
   begin
      Self.State.Wait (Result, Has_Err, Err_Id, Err_Msg);
      if Has_Err then
         Ada.Exceptions.Raise_Exception (Err_Id, To_String (Err_Msg));
      end if;
      return Result;
   end Await;

   function Next_Chunk
     (Self  : in out Completion_Future;
      Chunk : out Unbounded_String) return Boolean
   is
      pragma Unreferenced (Self);
   begin
      Chunk := Null_Unbounded_String;
      return False;
   end Next_Chunk;

   procedure Free (Future : in out Completion_Future_Access) is
   begin
      Free_Future (Future);
   end Free;

end LLM_Light_Async;
