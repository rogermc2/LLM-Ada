
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Experiment is

   --  dict[str, str]
   package String_Dicts is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => String,
      Hash            => Ada.Strings.Hash, Equivalent_Keys => "=");
   subtype Dict is String_Dicts.Map;
   function "=" (L, R : Dict) return Boolean;

   --  list[dict]
   package Dict_Vectors is new Ada.Containers.Vectors(Positive, Dict);

   --  list[str]
   package Model_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => String);

   --  dict[str, list]
   package Results_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Dict_Vectors.Vector,
      Hash            => Ada.Strings.Hash, Equivalent_Keys => "=");
   function "=" (L, R : Results_Maps.Map) return Boolean;

--  Mirrors the Python dict returned by evaluate_gaia_single
type Result_Record is record
  Model  : Unbounded_String;
  Answer : Unbounded_String;
end record;

package Result_Vectors is new Ada.Containers.Vectors
  (Index_Type => Natural, Element_Type => Result_Record);

  package Result_Maps is new Ada.Containers.Hashed_Maps
    (Key_Type        => Unbounded_String,
    Element_Type    => Result_Vectors.Vector,
    Hash            => Ada.Strings.Unbounded.Hash,
    Equivalent_Keys => "=");

   procedure Run_Experiment
     (Problems : Dict_Vectors.Vector;
      Models   : Model_Vectors.Vector;
      Results  : out Results_Maps.Map);

end Experiment;