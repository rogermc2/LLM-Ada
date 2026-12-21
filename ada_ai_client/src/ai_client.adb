--  with Ada.Characters.Handling;
--  with Ada.Strings.Fixed;
with Interfaces.C;
with Interfaces.C.Strings;
with System;
with JSON.Parsers;
with JSON.Types;

package body AI_Client is
   use Interfaces.C;

   package AI_JSON is new JSON.Types (Long_Integer, Long_Float);
   package AI_Parsers is new JSON.Parsers (AI_JSON);

   --  libcurl C types and constants
   subtype CURL_Handle is System.Address;
   subtype CURL_Slist  is System.Address;
   subtype CURLcode    is int;
   subtype CURLoption  is int;
   subtype CURLINFO    is int;

   CURLE_OK               : constant CURLcode   := 0;
   CURLOPT_URL            : constant CURLoption := 10002;
   CURLOPT_HTTPHEADER     : constant CURLoption := 10023;
   CURLOPT_POSTFIELDS     : constant CURLoption := 10015;
   CURLOPT_POSTFIELDSIZE  : constant CURLoption := 60;
   CURLOPT_WRITEFUNCTION  : constant CURLoption := 20011;
   CURLOPT_WRITEDATA      : constant CURLoption := 10001;
   CURLINFO_RESPONSE_CODE : constant CURLINFO   := 2097154;

   function curl_easy_init return CURL_Handle
     with Import => True, Convention => C,
     External_Name => "curl_easy_init";

   procedure curl_easy_cleanup (Curl : CURL_Handle)
     with Import => True, Convention => C,
      External_Name => "curl_easy_cleanup";

   function curl_easy_perform (Curl : CURL_Handle) return CURLcode
     with Import => True, Convention => C,
      External_Name => "curl_easy_perform";

   function curl_slist_append
     (List : CURL_Slist; Val : Strings.chars_ptr) return CURL_Slist
     with Import => True, Convention => C,
      External_Name => "curl_slist_append";

   procedure curl_slist_free_all (List : CURL_Slist)
     with Import => True, Convention => C,
     External_Name => "curl_slist_free_all";

   function curl_easy_setopt_ptr
     (Curl : CURL_Handle; Option : CURLoption; Param : System.Address)
      return CURLcode with Import => True, Convention => C,
      External_Name => "ada_curl_setopt_ptr";

   function curl_easy_setopt_str
     (Curl : CURL_Handle; Option : CURLoption; Param : Strings.chars_ptr)
      return CURLcode
         with Import => True, Convention => C,
         External_Name => "ada_curl_setopt_str";

   function curl_easy_setopt_long
     (Curl : CURL_Handle; Option : CURLoption; Param : long) return CURLcode
     with Import => True, Convention => C,
      External_Name => "ada_curl_setopt_long";

   function curl_easy_getinfo_long
     (Curl : CURL_Handle; Info : CURLINFO; Param : out long) return CURLcode
     with Import => True, Convention => C,
       External_Name => "ada_curl_getinfo_long";

   type String_Access is access all Unbounded_String;

   function Write_Callback
     (Ptr      : System.Address;
      Size     : size_t;
      Nmemb    : size_t;
      Userdata : String_Access) return size_t
     with Convention => C;

   function Write_Callback
     (Ptr      : System.Address;
      Size     : size_t;
      Nmemb    : size_t;
      Userdata : String_Access) return size_t
   is
      Total_Bytes : constant size_t := Size * Nmemb;
      subtype Chunk_Array is char_array (1 .. Total_Bytes);
      Chunk : Chunk_Array;
      for Chunk'Address use Ptr;
      pragma Import (Ada, Chunk);
   begin
      if Total_Bytes > 0 then
         Append (Userdata.all, To_Ada (Chunk, Trim_Nul => False));
      end if;
      return Total_Bytes;
   end Write_Callback;

   function Create
     (Endpoint : String := "http://localhost:11434/v1/chat/completions";
      Model    : String := "llama3.2";
      API_Key  : String := "ollama") return Client is
   begin
      return (Endpoint => To_Unbounded_String (Endpoint),
              Model    => To_Unbounded_String (Model),
              API_Key  => To_Unbounded_String (API_Key));
   end Create;

   function Escape_JSON (Text : String) return String is
      Hex_Digits : constant String := "0123456789abcdef";
      Result     : Unbounded_String;
      Code       : Natural;
   begin
      for Ch of Text loop
         case Ch is
            when '"' =>
               Append (Result, "\""");
            when '\' =>
               Append (Result, "\\");
            when ASCII.BS =>
               Append (Result, "\b");
            when ASCII.FF =>
               Append (Result, "\f");
            when ASCII.LF =>
               Append (Result, "\n");
            when ASCII.CR =>
               Append (Result, "\r");
            when ASCII.HT =>
               Append (Result, "\t");
            when others =>
               Code := Character'Pos (Ch);
               if Code < 32 then
                  Append
                    (Result,
                     "\u00" &
                     Hex_Digits ((Code / 16) + 1) &
                     Hex_Digits ((Code mod 16) + 1));
               else
                  Append (Result, Ch);
               end if;
         end case;
      end loop;
      return To_String (Result);
   end Escape_JSON;

   function Post_JSON
     (Self         : Client;
      JSON_Payload : String) return String
   is
      Curl          : CURL_Handle := System.Null_Address;
      Headers       : CURL_Slist  := System.Null_Address;
      Res           : CURLcode;
      HTTP_Status   : long := 0;
      Response_Body : aliased Unbounded_String;

      URL_Ptr     : Strings.chars_ptr :=
         Strings.New_String (To_String (Self.Endpoint));
      Payload_Ptr : Strings.chars_ptr := Strings.New_String (JSON_Payload);
      Hdr_CT      : Strings.chars_ptr :=
         Strings.New_String ("Content-Type: application/json");
      Hdr_Auth    : Strings.chars_ptr :=
        Strings.New_String ("Authorization: Bearer " &
         To_String (Self.API_Key));

      procedure Cleanup is
      begin
         if System."/=" (Headers, System.Null_Address) then
            curl_slist_free_all (Headers);
         end if;
         if System."/=" (Curl, System.Null_Address) then
            curl_easy_cleanup (Curl);
         end if;
         Strings.Free (URL_Ptr);
         Strings.Free (Payload_Ptr);
         Strings.Free (Hdr_CT);
         Strings.Free (Hdr_Auth);
      end Cleanup;

      procedure Check_Opt (Code : CURLcode; Option_Name : String) is
      begin
         if Code /= CURLE_OK then
            Cleanup;
            raise AI_Error with
               "curl_easy_setopt (" & Option_Name & ") failed with code:" &
               CURLcode'Image (Code);
         end if;
      end Check_Opt;

   begin
      Curl := curl_easy_init;
      if System."=" (Curl, System.Null_Address) then
         Cleanup;
         raise AI_Error with "Failed to initialize libcurl";
      end if;

      Headers := curl_slist_append (Headers, Hdr_CT);
      Headers := curl_slist_append (Headers, Hdr_Auth);

      Check_Opt (curl_easy_setopt_str
         (Curl, CURLOPT_URL, URL_Ptr), "CURLOPT_URL");
      Check_Opt (curl_easy_setopt_ptr
         (Curl, CURLOPT_HTTPHEADER, Headers), "CURLOPT_HTTPHEADER");
      Check_Opt (curl_easy_setopt_str
         (Curl, CURLOPT_POSTFIELDS, Payload_Ptr), "CURLOPT_POSTFIELDS");
      Check_Opt (curl_easy_setopt_long
         (Curl, CURLOPT_POSTFIELDSIZE, long (JSON_Payload'Length)),
        "CURLOPT_POSTFIELDSIZE");
      Check_Opt (curl_easy_setopt_ptr
         (Curl, CURLOPT_WRITEFUNCTION, Write_Callback'Address),
          "CURLOPT_WRITEFUNCTION");
      Check_Opt (curl_easy_setopt_ptr
         (Curl, CURLOPT_WRITEDATA, Response_Body'Address),
          "CURLOPT_WRITEDATA");

      Res := curl_easy_perform (Curl);
      if Res /= CURLE_OK then
         Cleanup;
         raise AI_Error with "curl_easy_perform failed with code:" &
            CURLcode'Image (Res);
      end if;

      Check_Opt (curl_easy_getinfo_long
      (Curl, CURLINFO_RESPONSE_CODE, HTTP_Status), "CURLINFO_RESPONSE_CODE");
      Cleanup;

      if HTTP_Status < 200 or else HTTP_Status >= 300 then
         raise AI_Error with
           "HTTP Error" & long'Image (HTTP_Status) &
           ": " & To_String (Response_Body);
      end if;

      return To_String (Response_Body);

   exception
      when AI_Error =>
         raise;
      when others =>
         Cleanup;
         raise;

   end Post_JSON;

   function Chat
     (Self          : Client;
      User_Prompt   : String;
      System_Prompt : String := "") return String
   is
      Payload : Unbounded_String;
   begin
      Append (Payload, "{""model"":""" &
         Escape_JSON (To_String (Self.Model)) & """,");
      Append (Payload, """messages"":[");

      if System_Prompt'Length > 0 then
         Append
           (Payload,
            "{""role"":""system"",""content"":""" &
            Escape_JSON (System_Prompt) & """},");
      end if;

      Append
        (Payload,
         "{""role"":""user"",""content"":""" &
          Escape_JSON (User_Prompt) & """}]}");

      declare
         Raw_Body : constant String := Self.Post_JSON (To_String (Payload));
         Parser   : AI_Parsers.Parser := AI_Parsers.Create (Raw_Body);
         Root     : constant AI_JSON.JSON_Value := Parser.Parse;
         Choices  : constant AI_JSON.JSON_Value := Root.Get ("choices");
         First    : constant AI_JSON.JSON_Value := Choices (1);
         Message  : constant AI_JSON.JSON_Value := First.Get ("message");
      begin
         return Message.Get ("content").Value;
      end;

   end Chat;

end AI_Client;
