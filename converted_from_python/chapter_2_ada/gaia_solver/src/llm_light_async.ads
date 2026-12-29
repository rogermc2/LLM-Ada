
with Ada.Containers.Vectors;
with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package LLM_Light_Async is

   type Message_Role is (System, User, Assistant, Function_Role);

   --  Matches {"role": ..., "content": ...} in messages and in
   --  response.choices[i].message.
   type Chat_Message is record
      Role    : Message_Role := User;
      Content : Unbounded_String;
      Name    : Unbounded_String;
   end record;

   package Message_Vectors is new
      Ada.Containers.Vectors (Positive, Chat_Message);

   --  Matches an element of response.choices.
   --  Note: Ada vectors here are 1-indexed, so Python's choices[0]
   --  corresponds to Response.Choices.Element (1) (or First_Element).
   type Choice is record
      Index         : Natural := 0;
      Message       : Chat_Message;
      Finish_Reason : Unbounded_String;
   end record;

   package Choice_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Choice);

   --  Matches the ModelResponse object returned by await acompletion(...).
   type Model_Response is record
      Id      : Unbounded_String;
      Model   : Unbounded_String;
      Created : Long_Long_Integer := 0;
      Choices : Choice_Vectors.Vector;
   end record;

   --  Convenience constructor for [{"role": "user", "content": Prompt}].
   function User_Message (Content : String) return Chat_Message;

   type Completion_Future is tagged limited private;
   type Completion_Future_Access is access all Completion_Future;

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
      Num_Retries       : Natural  := 0)
      return Completion_Future_Access;

   function Is_Done (Self : Completion_Future) return Boolean;

   function Await
     (Self : in out Completion_Future) return Model_Response;

   function Next_Chunk
     (Self  : in out Completion_Future;
      Chunk : out Unbounded_String) return Boolean;

   procedure Free (Future : in out Completion_Future_Access);

private

   protected type Result_Box is
      procedure Set_Result (Value : Model_Response);
      procedure Set_Error  (Occur : Ada.Exceptions.Exception_Occurrence);
      function  Done return Boolean;
      entry     Wait
        (Value   : out Model_Response;
         Has_Err : out Boolean;
         Err_Id  : out Ada.Exceptions.Exception_Id;
         Err_Msg : out Unbounded_String);
   private
      Finished : Boolean := False;
      Failed   : Boolean := False;
      Response : Model_Response;
      Saved_Id : Ada.Exceptions.Exception_Id := Ada.Exceptions.Null_Id;
      Message  : Unbounded_String;
   end Result_Box;

   type Completion_Future is tagged limited record
      State     : Result_Box;
      Streaming : Boolean := False;
   end record;

end LLM_Light_Async;
