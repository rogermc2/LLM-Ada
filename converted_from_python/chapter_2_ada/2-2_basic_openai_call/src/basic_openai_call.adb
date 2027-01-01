
with Ada.Environment_Variables;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

--  with GNAT.OS_Lib;

--  with AWS.Client;
--  with AWS.Headers;
--  with AWS.Messages;
--  with AWS.Response;
with GNATCOLL.JSON; use GNATCOLL.JSON;

--  with Common; use Common;

package body Basic_Openai_Call is

   type Argument_List is array (Positive range <>) of access String;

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
         raise Program_Error with "No message field in response: " & Resp;
      end if;

      Cont_Pos := Index (Resp, """content""", Msg_Pos);
      if Cont_Pos = 0 then
         raise Program_Error with "No content field in response: " & Resp;
      end if;

      Colon := Index (Resp, ":", Cont_Pos + 9);
      Quote := Index (Resp, """", Colon + 1);
      if Quote = 0 then
         raise Program_Error with "Malformed content field in response";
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
      Request_File  : constant String :=
         "openai_request.json";
      Response_File : constant String :=
         "openai_response.json";
      Key_Name : constant String := "OPENAI_API_KEY";
      Body_Txt : constant String := Build_Body;
      Key      : Unbounded_String;
      Arg_1    : aliased String := "-sS";
      Arg_2 : aliased String := "https://api.openai.com/v1/chat/completions";
      Arg_3    : aliased String := "-H";
      Arg_4    : aliased String := "Content-Type: application/json";
      Arg_5    : aliased String := "-H";
      Arg_6    : aliased String := "Authorization: Bearer " & To_String (Key);
      Arg_7    : aliased String := "-d";
      Arg_8    : aliased String := "@" & Request_File;
      Args : Argument_List (1 .. 8) :=
         [1 => Arg_1'Unchecked_Access,
         2 => Arg_2'Unchecked_Access,
         3 => Arg_3'Unchecked_Access,
         4 => Arg_4'Unchecked_Access,
         5 => Arg_5'Unchecked_Access,
         6 => Arg_6'Unchecked_Access,
         7 => Arg_7'Unchecked_Access,
         8 => Arg_8'Unchecked_Access];
      Req_File : Ada.Text_IO.File_Type;
      Ok       : Boolean;
      Rc       : Integer;
   begin
      --  Equivalent of OpenAI(): the API key is read from the environment.
      if not Ada.Environment_Variables.Exists (Key_Name) then
         raise Program_Error with
            "OPENAI_API_KEY environment variable is not set";
      end if;
      Key := To_Unbounded_String (Ada.Environment_Variables.Value (Key_Name));

      --  Write the request body to a file so curl can send it without
      --  shell quoting issues.
      Ada.Text_IO.Create (Req_File, Ada.Text_IO.Out_File, Request_File);
      Ada.Text_IO.Put (Req_File, Body_Txt);
      Ada.Text_IO.Close (Req_File);

      --  client.chat.completions.create(...): performed by curl
      --  against the OpenAI endpoint.);

      Spawn (Program_Name => "curl",
            Args         => Args,
            Output_File_Name => Response_File,
            Success      => Ok,
            Return_Code  => Rc,
            Err_To_Out   => True);

      for A of Args loop
         Free (A);
      end loop;

      if not Ok or else Rc /= 0 then
         raise Program_Error with "HTTP request failed (curl return code"
          & Integer'Image (Rc) & ")";
      end if;

   declare
      Resp : constant Read_Result := Read_File (Response_File);
      --  Resp : constant String := Read_File (Response_File);
   begin
      if Ada.Strings.Fixed.Index (Resp, """error""") > 0 then
         raise Program_Error with "API returned an error: " & Resp;
      end if;

      --  print(response.choices[0].message.content)
      Ada.Text_IO.Put_Line (Extract_Content (Resp));
   end;
   exception
      when anError : others =>
         Put_Line ("Openai_Call error: " & (Exception_Information (anError)));
      raise;

   end Openai_Call;

   function Read_File (Name : String) return String is
      File   : Ada.Text_IO.File_Type;
      Result : Unbounded_String := Null_Unbounded_String;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Name);
      while not Ada.Text_IO.End_Of_File (File) loop
         Append (Result, Ada.Text_IO.Get_Line (File));
         Append (Result, ASCII.LF);
      end loop;
      Ada.Text_IO.Close (File);
      return To_String (Result);

   end Read_File;

end Basic_Openai_Call;