with Ada.Text_IO;
with Ada.Calendar;          use Ada.Calendar;
with Ada.Calendar.Formatting;

package body Stratos.Logging is

   Threshold : Level := Info;

   procedure Set_Threshold (L : Level) is
   begin
      Threshold := L;
   end Set_Threshold;

   procedure Emit (L : Level; Msg : String) is
      Tag : constant String :=
        (case L is
            when Debug => "DBG",
            when Info  => "INF",
            when Warn  => "WRN",
            when Error => "ERR");
   begin
      --  Suppress entries below the configured threshold.
      if L <= Threshold then
         return;
      end if;
      Ada.Text_IO.Put_Line
        (Ada.Calendar.Formatting.Image (Clock) & " [" & Tag & "] " & Msg);
   end Emit;

   procedure Debug (Msg : String) is
   begin Emit (Debug, Msg); end Debug;

   procedure Info  (Msg : String) is
   begin Emit (Info,  Msg); end Info;

   procedure Warn  (Msg : String) is
   begin Emit (Warn,  Msg); end Warn;

   procedure Error (Msg : String) is
   begin Emit (Error, Msg); end Error;

end Stratos.Logging;
