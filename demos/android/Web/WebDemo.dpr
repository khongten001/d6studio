{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                }
{                                                          }
{**********************************************************}

program WebDemo;

uses
  Forms,
  WebMain in 'WebMain.pas' {WebForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TWebForm, WebForm);
  Application.Run;
end.