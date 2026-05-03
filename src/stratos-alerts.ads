with Stratos.Conflict;
with Stratos.Types; use Stratos.Types;

package Stratos.Alerts is

   type Alert_Kind is (Conflict_Pair, Emergency_Squawk, Restricted_Volume);

   type Alert is record
      Kind     : Alert_Kind;
      A, B     : Track_Id;        --  B = No_Track for single-track
      Squawk   : Squawk_Code := 0;
      Severity : Stratos.Conflict.Severity;
      Message  : String (1 .. 96) := (others => ' ');
      Msg_Len  : Natural := 0;
   end record;

   type Alert_Handler is access procedure (A : Alert);

   --  Register a handler. Multiple handlers may be installed; they are
   --  called in registration order.
   procedure Register (H : Alert_Handler);

   --  Submit a conflict pair. The manager performs deduplication so
   --  the same A/B pair is not re-emitted while the conflict persists.
   procedure Submit (C : Stratos.Conflict.Pair_Conflict);

   --  Emit an emergency-squawk alert.
   procedure Notify_Emergency (T : Track_Id; S : Squawk_Code);

   --  Clear deduplication state for any pair whose CPA has passed.
   --  Should be called after each Submit cycle.
   procedure Sweep;

end Stratos.Alerts;
