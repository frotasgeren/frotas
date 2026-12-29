program Frotas;

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Interfaces, Forms, uMain;

begin
  RequireDerivedFormResource := False;
  Application.Initialize;
  RunFrotas;
end.
