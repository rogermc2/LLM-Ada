
with Ada.Environment_Variables;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

with GNAT.OS_Lib;

--  with AWS.Client;
--  with AWS.Headers;
--  with AWS.Messages;
--  with AWS.Response;
with GNATCOLL.JSON; use GNATCOLL.JSON;

--  with Common; use Common;

package body Basic_Openai_Call is
   --  Build_Body builds the JSON request body equivalent to the Python
   --  "model" and "messages" arguments.
   function Build_Body return String is
      System_Message : constant String :=
      "{""role"": ""system"", ""content"": ""You are a helpful assistant.""}";
      User_Message : constant String :=
      "{""role"": ""user"", ""content"": ""What is the capital of France?""}";
      Messages : constant String :=
       "[" & System_Message & "," & User_Message & "]";
   begin
      return
         "{""model"": "" & Model & "", ""messages"":"  & Messages & "}";
   end Build_Body;

   --  Extract_Content extracts response.choices[0].message.content from
   --  the raw JSON text.
   function Extract_Content (Resp : String) return String is
      use Ada.Strings.Fixed;
      Msg_Pos  : Natural;
      Cont_Pos : Natural;
      Colon    : Natural;
      Quote    : Natural;
      I        : Natural;
      E        : Character;
      Result   : Unbounded_String := Null_Unbounded_String;
   begin
      Msg_Pos := Index (Resp, """message""");
      if Msg_Pos = 0 then
         raise Program_Error with
            "Basic_Openai_Call.Extract_Content: No message field in response: "
            & Resp;
      end if;

      Cont_Pos := Index (Resp, """content""", Msg_Pos);
      if Cont_Pos = 0 then
         raise Program_Error with
         "Basic_Openai_Call.Extract_Content: " &
            "No content field in response: " & Resp;
      end if;

      Colon := Index (Resp, ":", Cont_Pos + 9);
      Quote := Index (Resp, """", Colon + 1);
      if Quote = 0 then
         raise Program_Error with
            "Basic_Openai_Call.Extract_Content:" &
               " Malformed content field in response";
      end if;

      I := Quote + 1;
      while I <= Resp'Last loop
         exit when Resp (I) = '"';
         if Resp (I) = '\' then
            I := I + 1;
            E := Resp (I);
            case E is
               when 'n' => Append (Result, ASCII.LF);
               when 't' => Append (Result, ASCII.HT);
               when 'r' => Append (Result, ASCII.CR);
               when 'b' | 'f' => null;
               when 'u' =>
                  declare
                     Code : constant Natural :=
                       Natural'Value ("16#" & Resp (I + 1 .. I + 4) & "#");
                  begin
                     if Code < 128 then
                        Append (Result, Character'Val (Code));
                     else
                        Append (Result, '?');
                     end if;
                     I := I + 4;
                  end;
               when others => Append (Result, E);
            end case;
         else
            Append (Result, Resp (I));
         end if;
         I := I + 1;
      end loop;

      return To_String (Result);

   end Extract_Content;

   procedure Openai_Call (Model : String) is
      Routine_Name  : constant String := "Basic_Openai_Call.Openai_Call: ";
      Request_File  : constant String :=
         "openai_request.json";
      Response_File : constant String :=
         "openai_response.json";
      Key_Name      : constant String := "OPENAI_API";
      Body_Txt      : constant String := Build_Body;
      Key           : Unbounded_String;
      Arg_1         : aliased String := "-sS";
      Arg_2         : aliased String :=
      "https://api.openai.com/v1/chat/completions";
      Arg_3         : aliased String := "-H";
      Arg_4         : aliased String :=
      "Content-Type: application/json";
      Arg_5         : aliased String := "-H";
      Arg_6         : aliased String :=
      "Authorization: Bearer " & To_String (Key);
      Arg_7         : aliased String := "-d";
      Arg_8         : aliased String := "@" & Request_File;
      Arg_List      : GNAT.OS_Lib.Argument_List (1 .. 8) :=
         [1 => Arg_1'Unchecked_Access,
         2 => Arg_2'Unchecked_Access,
         3 => Arg_3'Unchecked_Access,
         4 => Arg_4'Unchecked_Access,
         5 => Arg_5'Unchecked_Access,
         6 => Arg_6'Unchecked_Access,
         7 => Arg_7'Unchecked_Access,
         8 => Arg_8'Unchecked_Access];
      Req_File     : Ada.Text_IO.File_Type;
      OK           : Boolean;
      Result_Code  : Integer;
   begin
      --  Equivalent of OpenAI(): the API key is read from the environment.
      if not Ada.Environment_Variables.Exists (Key_Name) then
         raise Program_Error with Routine_Name &
            "Environment variable " & Key_Name & " not found";
      else
         Key :=
         To_Unbounded_String (Ada.Environment_Variables.Value (Key_Name));
         Put_Line (Routine_Name &
            "using OpenAI API key from environment variable " &
            Key_Name & "  " & To_String (Key));
         --  Write the request body to a file so curl can send it without
         --  shell quoting issues.
         Ada.Text_IO.Create (Req_File, Ada.Text_IO.Out_File, Request_File);
         Ada.Text_IO.Put (Req_File, Body_Txt);
         Ada.Text_IO.Close (Req_File);

         --  client.chat.completions.create(...): performed by curl
         --  against the OpenAI endpoint.);
         GNAT.OS_Lib.Spawn (Program_Name => "curl",
               Args         => Arg_List,
               Output_File  => Response_File,
               Success      => OK,
               Return_Code  => Result_Code,
               Err_To_Out   => True);

         for A of Arg_List loop
            GNAT.OS_Lib.Free (A);
         end loop;

         if not OK or else Result_Code /= 0 then
            raise Program_Error with Routine_Name &
               "HTTP request failed (curl return code" &
               Integer'Image (Result_Code) & ")";
         end if;

         declare
            Resp : constant Read_Result := Read_File (Response_File);
         begin
            if not Resp.Success then
               raise Program_Error with Routine_Name &
                  "Invalid JSON response: " &
                  Format_Parsing_Error (Resp.Error);
            end if;

            if Kind (Resp.Value) = JSON_Object_Type and then
            Has_Field (Resp.Value, "error")
            then
               raise Program_Error with Routine_Name &
                  "API returned an error: " & Write (Resp.Value);
            end if;

            if Has_Field (Resp.Value, "choices") and then
               Kind (Get (Resp.Value, "choices")) = JSON_Array_Type
            then
               --  print(response.choices[0].message.content)
               declare
                  Choices : constant JSON_Array := Get (Resp.Value, "choices");
                  First   : constant JSON_Value := Get (Choices, 1);
                  Message : constant JSON_Value := Get (First, "message");
                  Content : constant String     := Get (Message, "content");
               begin
                  Ada.Text_IO.Put_Line (Content);
               end;
            end if;
         end;
      end if;

   exception
      when anError : others =>
         Put_Line (Routine_Name & "error: " &
            (Exception_Information (anError)));
      raise;

   end Openai_Call;

   --  function Read_File (Name : String) return String is
   --    File   : Ada.Text_IO.File_Type;
   --    Result : Unbounded_String := Null_Unbounded_String;
   --   begin
   --    Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Name);
   --    while not Ada.Text_IO.End_Of_File (File) loop
   --       Append (Result, Ada.Text_IO.Get_Line (File));
   --       Append (Result, ASCII.LF);
   --    end loop;
   --    Ada.Text_IO.Close (File);
   --    return To_String (Result);

   --  end Read_File;

end Basic_Openai_Call;