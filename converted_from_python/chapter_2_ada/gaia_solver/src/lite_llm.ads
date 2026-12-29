with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Containers.Vectors;

package Lite_LLM is

   type Message is record
      Role    : Unbounded_String;
      Content : Unbounded_String;
   end record;

   package Message_Vectors is new Ada.Containers.Vectors (Positive, Message);
   subtype Message_List is Message_Vectors.Vector;

   --  Synchronous completion (await-style)
   function Completion
     (Model    : String;
      Messages : Message_List) return Unbounded_String;

   --  Streaming completion: Emit is called for every delta chunk
   procedure Stream_Completion
     (Model    : String;
      Messages : Message_List;
      Emit     : access procedure (Text : String));

   --  Non-blocking request handle (acompletion / is_done / await / free)
   type Request is private;
   type Request_Access is access Request;

   function Acompletion
     (Model    : String;
      Messages : Message_List) return Request_Access;

   function Is_Done (Req : Request_Access) return Boolean;
   function Await (Req : Request_Access) return Unbounded_String;
   procedure Free (Req : in out Request_Access);

private

   type Request is record
      Result : Unbounded_String;
   end record;

end Lite_LLM;
