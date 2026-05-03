with Stratos.Tracks; use Stratos.Tracks;
with Stratos.Types;  use Stratos.Types;

package Stratos.Conflict is

   type Severity is (Advisory, Caution, Warning);

   type Pair_Conflict is record
      A, B          : Track_Id;
      T_CPA_S       : Float;     --  seconds until closest approach
      Min_Sep_M     : Float;     --  predicted min horizontal separation
      Vertical_Ft   : Float;     --  predicted min vertical separation
      Level         : Severity;
   end record;

   type Pair_Conflict_Array is
     array (Positive range <>) of Pair_Conflict;

   --  Evaluate all live track pairs and return those for which a
   --  conflict is predicted within the configured look-ahead window.
   function Evaluate (Tracks : Track_Array) return Pair_Conflict_Array;

   --  Closest-point-of-approach in horizontal plane. Returns the time
   --  to CPA (seconds, 0 if already past) and the minimum predicted
   --  separation (metres).
   procedure CPA
     (X1, Y1, Vx1, Vy1 : Float;
      X2, Y2, Vx2, Vy2 : Float;
      T_CPA, Min_Sep   : out Float);

end Stratos.Conflict;
