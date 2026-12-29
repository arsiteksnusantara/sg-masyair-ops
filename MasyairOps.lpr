program MasyairOps;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF HASAMIGA}
  athreads,
  {$ENDIF}
  Interfaces, Forms, uMainForm, uFrameTopBar, uFrameMaktabCard, uFrameActionBar,
  uFrameNotifyStack, uFormEventDialog, uFormDebrief, uTopoLayout, uTopoHitTest,
  uTopoRenderer, uSimEngine, uMetricsCalculator, uEventDirector, uMasyairConst,
  uMasyairTypes, uSnapshotJSON, uRepoSQLite, uConfigLoader, uSchemaSQLite,
  uLocaleManager, uThemePalette, bass, uAudioManager, uFrameInspector,
  uFrameDispatchLog, uFormScenarioSelect, uFrameQualityChart, uLogbookStore,
  uFormLogbook;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title:='Masyair Ops';
  Application.Scaled:=True;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.

