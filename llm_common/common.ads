
with Ada.Streams; use Ada.Streams;

package Common is

protected type Semaphore (Initial : Natural) is
      entry Acquire;
      procedure Release;
   private
      Count : Natural := Initial;
   end Semaphore;

function Get_Provider (Model : String) return String;
function To_String (Data : Stream_Element_Array) return String;

end Common;