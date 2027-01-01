
--  with Ada.Environment_Variables;
with Ada.Exceptions; use Ada.Exceptions;
--  with Ada.Strings.Fixed;
--  with Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

--  with GNAT.OS_Lib;

--  with AWS.Client;
--  with AWS.Headers;
--  with AWS.Messages;
--  with AWS.Response;
--  with GNATCOLL.JSON; use GNATCOLL.JSON;

with Common; use Common;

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

   procedure Openai_Call (Model : String) is
      Request_File  : constant String :=
         "openai_request.json";
      Response_File : constant String :=
         "openai_response.json";
   begin
      null;

   exception
      when anError : others =>
         Put_Line ("Openai_Call error: " & (Exception_Information (anError)));
      raise;

   end Openai_Call;

end Basic_Openai_Call;