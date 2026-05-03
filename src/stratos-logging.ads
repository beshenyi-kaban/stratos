package Stratos.Logging is

   --  Severity ordering: Debug is the most verbose, Error the most
   --  selective. Set_Threshold (Warn) suppresses Debug and Info.
   type Level is (Debug, Info, Warn, Error);

   procedure Set_Threshold (L : Level);

   procedure Debug (Msg : String);
   procedure Info  (Msg : String);
   procedure Warn  (Msg : String);
   procedure Error (Msg : String);

end Stratos.Logging;
