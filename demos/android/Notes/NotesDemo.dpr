{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                }
{                                                          }
{**********************************************************}

program NotesDemo;

uses
  Forms,
  NotesMain in 'NotesMain.pas' {NotesForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TNotesForm, NotesForm);
  Application.Run;
end.